# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Update > Manage Object Catalog is a SwiftUI window on macOS.

Upstream's Install object catalog window spreads the catalogs over seven
grids whose state shows only as a colored cell, asks Yes/No questions, and
has Open Catalog Setup and Close buttons. On macOS the menu item and window
are named Manage Object Catalog, the window is ManageCatalogs.swift over the
hidden Lazarus window (cu_updcatalog_native), Install and Update start at
once, Remove asks in a native sheet, and neither Open Catalog Setup nor
Close is offered. The hidden NativeCatalogs grid is the contract between the
Pascal bridge and the Swift view, so its columns and states are pinned here.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SKYCHART = ROOT / "skychart"


def source(name: str) -> str:
    return (SKYCHART / name).read_text(encoding="utf-8", errors="replace")


def body(text: str, header: str) -> str:
    start = text.index(header)
    return text[start : text.index("\nend;\n", start)]


def test_menu_and_window_are_named_manage_object_catalog() -> None:
    assert "rsManageObjectCatalog = 'Manage Object Catalog';" in source("cu_native_setup.pas")
    main = source("pu_main.pas")
    rename = re.search(
        r"MenuUpdCatalog\.Caption := rsInstallObjec;.*?\{\$ifdef LCLCocoa\}[^$]*?"
        r"MenuUpdCatalog\.Caption := rsManageObjectCatalog \+ Ellipsis;\s*\{\$endif\}",
        main,
        re.S,
    )
    assert rename, "the menu keeps upstream's name on macOS"
    lang = body(source("pu_updcatalog.pas"), "procedure Tf_updcatalog.SetLang;")
    assert re.search(
        r"Caption:=rsInstallObjec;\s*\{\$ifdef LCLCocoa\}\s*Caption:=rsManageObjectCatalog;", lang
    )
    assert 'title: "Manage Object Catalog…")' in source("macos/SetupCatalog.swift")


def test_window_is_attached_before_first_use() -> None:
    init = body(source("pu_main.pas"), "procedure Tf_main.Init;")
    attach = init.index("ShowUpdCatalogNative(f_updcatalog);")
    assert init.rfind("{$ifdef LCLCocoa}", 0, attach) > init.rfind("{$endif}", 0, attach)
    # The bridge needs the catalog before the first consistency check opens it.
    assert init.index("f_updcatalog.catalog:=catalog;") < attach
    assert attach < init.index("f_updcatalog.ConsistencyCheck;")


def test_layout_is_registered_and_built() -> None:
    setup = source("macos/NativeSetup.swift")
    assert re.search(
        r'case "updcatalog":.*?AnyView\(ManageCatalogs\(model: model\)\), refreshing: true\)',
        setup,
        re.S,
    )
    bridge = source("cu_updcatalog_native.pas")
    assert (
        "ShowNativeSetup(Form, Result.Holder, 'updcatalog', rsManageObjectCatalog, Form)" in bridge
    )
    assert "macos/ManageCatalogs.swift" in source("Makefile.in")
    for script in ("swift-settings.sh", "about-credit.sh"):
        assert "ManageCatalogs.swift" in (ROOT / "scripts" / script).read_text(), script


def test_bridge_columns_match_the_view() -> None:
    bridge = source("cu_updcatalog_native.pas")
    columns = dict(re.findall(r"^  nc(\w+) = (\d+);", bridge, re.M))
    assert columns == {
        "Kind": "0",
        "Name": "1",
        "Description": "2",
        "Size": "3",
        "State": "4",
        "Version": "5",
        "InstalledVersion": "6",
        "Prerequisite": "7",
        "WebPage": "8",
        "RemoveQuestion": "9",
        "RemoveNote": "10",
        "Columns": "11",
    }
    swift = source("macos/ManageCatalogs.swift")
    for field, column in [
        ("kind", 0),
        ("name", 1),
        ("description", 2),
        ("size", 3),
        ("state", 4),
        ("version", 5),
        ("installedVersion", 6),
        ("prerequisite", 7),
        ("webPage", 8),
    ]:
        assert re.search(rf"{field}: .*model\.cell\(grid, {column}, row\)", swift), field
    states = set(re.findall(r"Result := '(\w+)'", body(bridge, "function CatalogState(")))
    assert states == {"install", "installed", "update", "prerequisite"}
    assert "case install, installed, update, prerequisite" in swift


def test_only_remove_asks() -> None:
    action = body(source("pu_updcatalog.pas"), "procedure Tf_updcatalog.NativeAction(")
    remove = action[action.index("if Remove then") : action.index("Uninstall(info);")]
    # The window asked already, in a sheet, so the bridge doesn't ask again.
    assert "QuestionDlg" not in remove
    install = action[action.rindex("FRunning := True;") :]
    assert "QuestionDlg" not in install and "Install(info);" in install
    # A missing prerequisite names the catalog to install first.
    assert "Format(rsInstallFirst, [info.prereq])" in action


def test_remove_asks_in_a_native_sheet() -> None:
    """Remove deletes files, so it asks with an NSAlert sheet on the window.

    QA found the Lazarus question dialog out of place on macOS; the native
    alert marks Remove as destructive and keeps Cancel to back out.
    """
    swift = source("macos/ManageCatalogs.swift")
    confirm = swift[swift.index("private func confirmRemove()") :]
    confirm = confirm[: confirm.index("\n    }\n") + 6]
    for part in (
        "NSAlert()",
        "alert.alertStyle = .warning",
        "alert.messageText = catalog.removeQuestion",
        "alert.informativeText = catalog.removeNote",
        'addButton(withTitle: "Remove")',
        "remove.hasDestructiveAction = true",
        'addButton(withTitle: "Cancel")',
        "beginSheetModal(for: window",
        "if let window = model.host?.window {",
        "response == .alertFirstButtonReturn",
        'model.press("NativeRemove")',
    ):
        assert part in confirm, part
    assert 'run("NativeRemove")' not in swift
    assert swift.count("confirmRemove()") == 4  # button, two menu items, definition
    # The question and note stay translatable: Pascal fills them in.
    bridge = source("cu_updcatalog_native.pas")
    assert "Format(rsRemoveCatalogQ, [Info.catname])" in bridge
    assert "Format(rsAlsoRemoves, [Others])" in bridge
    assert "removeQuestion: model.cell(grid, 9, row)" in swift
    assert "removeNote: model.cell(grid, 10, row)" in swift


def test_window_has_a_fixed_size_wide_enough_for_installed() -> None:
    """QA: the window resized freely and "Installed" wrapped beside Remove…."""
    swift = source("macos/ManageCatalogs.swift")
    assert ".frame(width: 860, height: 540)" in swift
    assert "action\n                .frame(width: 200, alignment: .trailing)" in swift
    installed = swift[swift.index('Label("Installed"') :]
    assert ".fixedSize()" in installed[: installed.index("push(")]
    bridge = source("cu_updcatalog_native.pas")
    # The implementation, after the interface's declaration.
    show = bridge[bridge.rindex("function ShowUpdCatalogNative(") :]
    assert show.index("Form.BorderStyle := bsSingle;") < show.index("ShowNativeSetup(")


def test_no_close_or_catalog_setup_button() -> None:
    swift = source("macos/ManageCatalogs.swift")
    code = "\n".join(line.split("//", 1)[0] for line in swift.splitlines())
    for name in ("ButtonClose", "ButtonSetup", '"Close"', "Open Catalog Setup"):
        assert name not in code, name
    for label in ('Button("Install")', 'Button("Update")', 'Button("Remove…")', '"info.circle"'):
        assert label in swift, label
    assert 'model.press("ButtonAbort")' in swift
