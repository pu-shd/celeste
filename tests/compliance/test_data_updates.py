# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""Update's data items show one progress window and a message on macOS.

Upstream's Update > Asteroid, Comet, Great Red Spot and Satellite items open
Solar System or the Calendar, press their download buttons and close them,
and DeltaT shows a download dialog per file. QA found the windows came and
went without saying what happened, and the Great Red Spot said nothing at
the end. On macOS each item now runs in cu_update_progress's window
(UpdateProgress.swift) on the threaded downloader, then a native alert says
what was updated, or the diagnostic alert says what failed. Other systems
keep upstream's path.
"""

from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SKYCHART = ROOT / "skychart"

HANDLERS = {
    "MenuUpdDeltaTClick": "UpdateDeltaTNative",
    "MenuUpdGrsClick": "UpdateGrsNative",
    "MenuUpdCometClick": "UpdateCometsNative",
    "MenuUpdAsteroidClick": "UpdateAsteroidsNative",
    "MenuUpdSatelliteClick": "UpdateSatellitesNative",
}


def source(name: str) -> str:
    return (SKYCHART / name).read_text(encoding="utf-8", errors="replace")


def body(text: str, header: str) -> str:
    start = text.index(header)
    return text[start : text.index("\nend;\n", start)]


def test_each_item_takes_the_native_path_first_on_macos() -> None:
    main = source("pu_main.pas")
    for handler, native in HANDLERS.items():
        code = body(main, f"procedure Tf_main.{handler}(Sender: TObject);")
        cocoa = code[code.index("{$ifdef LCLCocoa}") : code.index("{$endif}")]
        assert f"{native};" in cocoa and "exit;" in cocoa, handler
        # The upstream path stays after it, for other systems.
        assert code.index("{$endif}") < len(code) - 20, handler


def test_native_updates_borrow_no_window() -> None:
    main = source("pu_main.pas")
    for native in HANDLERS.values():
        code = body(main, f"procedure Tf_main.{native};")
        assert "if DataUpdateRunning then" in code, native
        assert "TUpdateProgress.Create(" in code, native
        assert "Progress.Done(" in code, native
        for shown in ("ConfigSolsys.Show", "f_calendar.Show", "QuickDownload(", "ShowMessage("):
            assert shown not in code, (native, shown)
    prepare = body(main, "procedure Tf_main.PrepareSolsysForUpdate;")
    assert "Page.Init;" in prepare and "ConfigSolsys.Show" not in prepare
    # Comets: the old ones stay until the new elements are downloaded.
    comets = body(main, "procedure Tf_main.UpdateCometsNative;")
    assert comets.index("DownloadElements(cfgm.CometUrlList") < comets.index("DelComAllClick")


def test_progress_window_downloads_on_the_thread() -> None:
    unit = source("cu_update_progress.pas")
    assert "THTTPBigDownload.Create(True)" in unit
    # A stopped download can report after its update was freed (an access
    # violation once Update All freed its window): the wait lets go first.
    assert "if Owner = nil then" in body(unit, "procedure TDownloadWait.Progress;")
    once = body(unit, "function TUpdateProgress.DownloadOnce(")
    assert once.index("Wait.Owner := nil;") < once.index("Result := Wait.Ok")
    assert "CheckSynchronize(20);" in unit
    assert "Wait.Thread.Abort;" in unit
    # A failed download leaves the old file: it lands beside it first.
    assert "Part := FileName + '.part';" in unit and "RenameFile(Part, FileName)" in unit
    assert "ShowNativeSetup(Form, Holder, 'updateprogress', Title, Form);" in unit
    assert "ShowAlert(akInformation, Message, Info, ['OK']);" in unit
    assert "ShowDiagnosticError(Format(rsCouldntUpdate" in unit
    # A server turning requests away (503) is not a connection problem.
    fail = body(unit, "procedure TUpdateProgress.Fail(")
    assert fail.index("Pos('Unavailable', FLastError) > 0") < fail.index("rsServerLimited")
    fail = body(unit, "procedure TUpdateProgress.Fail(")
    assert fail.index("if FStopped then") < fail.index("ShowDiagnosticError(")


def test_layout_is_registered_and_built() -> None:
    swift = source("macos/UpdateProgress.swift")
    assert 'model.text("Step")' in swift and 'model.text("Detail")' in swift
    assert 'identifier: "update.stop"' in swift and 'model.press("Stop")' in swift
    assert 'case "updateprogress":' in source("macos/NativeSetup.swift")
    assert "macos/UpdateProgress.swift" in source("Makefile.in")
    for script in ("swift-settings.sh", "about-credit.sh"):
        assert "UpdateProgress.swift" in (ROOT / "scripts" / script).read_text(), script


def test_alerts_are_native_on_macos() -> None:
    ui = source("cu_diagnostics_ui.pas")
    # The implementation, after the interface's declaration.
    start = ui.rindex("function ShowAlert(")
    alert = ui[start : ui.index("\nend;\n", ui.index("{$endif}", start))]
    cocoa = alert[alert.index("{$ifdef LCLCocoa}") : alert.index("{$else}")]
    assert "NSAlert.alloc.init" in cocoa and "runModal" in cocoa
    assert "QuestionDlg(" in alert[alert.index("{$else}") :]
    show = ui[ui.rindex("procedure ShowDiagnosticError(") :]
    show = show[: show.index("\nend;\n")]
    assert "ShowAlert(akError, Summary, Body, ['OK', 'Copy Report'])" in show
    assert "QuestionDlg" not in show


def test_native_suite_runs_the_vectors() -> None:
    script = (ROOT / "scripts" / "about-credit.sh").read_text()
    assert "tests/notices/data-updates.pas" in script
    assert 'grep -Ex "PASS: [0-9]+ data update checks"' in script


def test_one_request_per_file_on_macos() -> None:
    """ap-i.net's host answers 503 to bursts of requests.

    Upstream asks for each file's size with a HEAD request before the GET,
    two requests a file. On macOS the GET's Content-Length gives the size.
    """
    unit = source("cu_httpdownload.pas")
    execute = body(unit, "procedure THTTPBigDownload.Execute;")
    cocoa = execute[execute.index("{$ifdef LCLCocoa}") : execute.index("{$else}")]
    assert "FFileSize := 0;" in cocoa and "HTTP_FileSize" not in cocoa
    other = execute[execute.index("{$else}") : execute.index("{$endif}", execute.index("{$else}"))]
    assert "FFileSize := HTTP_FileSize(http, Furl);" in other
    monitor = body(unit, "procedure THTTPBigDownload.SockMonitor(")
    assert "FFileSize := http.DownloadSize;" in monitor


def test_busy_server_retries_wait_long() -> None:
    """Quick retries only add to a burst the server is turning away."""
    unit = source("cu_update_progress.pas")
    download = body(unit, "function TUpdateProgress.Download(")
    assert "Waits: array[1..2] of Integer = (15, 45);" in download
    assert "Detail(Format(rsServerBusy, [Left]));" in download
    assert "if FStopped then" in download


def test_security_check_is_recognised_and_not_retried() -> None:
    """ap-i.net's host answers with a captcha page ("Security check").

    The downloader saved the page as the file's body and Celeste waited
    15 s and 45 s to ask again, which can't pass a check made for a person.
    The page must be recognised, not retried, and not loaded as data.
    """
    unit = source("cu_update_progress.pas")
    once = body(unit, "function TUpdateProgress.DownloadOnce(")
    assert "IsSecurityCheckPage(Part)" in once
    assert "FSecurityCheck := True;" in once
    download = body(unit, "function TUpdateProgress.Download(")
    assert "if FSecurityCheck then" in download
    assert download.index("if FSecurityCheck then") < download.index("Waits[Try_]")


def test_security_check_offers_the_browser_and_a_file() -> None:
    """The user can fetch the file in a browser and Celeste loads it."""
    unit = source("cu_update_progress.pas")
    manual = body(unit, "function TUpdateProgress.GetByHand(")
    assert "rsOpenInBrowser" in manual and "rsChooseFile" in manual
    assert "OpenURL(Url)" in manual
    assert "TOpenDialog" in manual
    assert "IsSecurityCheckPage(Dialog.FileName)" in manual
    assert "CopyFile(" in manual
    assert "rsSecurityCheck" in unit and "rsSecurityCheckSteps" in unit
    download = body(unit, "function TUpdateProgress.Download(")
    assert "GetByHand(Url, FileName)" in download
    assert "Optional" in download


def test_optional_files_skip_the_manual_path() -> None:
    """Light curves and the satellite magnitudes are extras, not prompts."""
    main = source("pu_main.pas")
    ext = body(main, "procedure Tf_main.UpdateAstExtNative(")
    assert ext.count("cfgm, True)") == 3
    sats = body(main, "procedure Tf_main.UpdateSatellitesNative;")
    assert "Progress.Download(url, fn, cfgm, pos('qsmag', url) > 0)" in sats
    assert "IsZipFile(fn)" in sats


def test_a_browser_unpacked_gzip_still_loads() -> None:
    """Browsers may unpack a .gz file; it is then used as it is."""
    unit = source("cu_update_progress.pas")
    listing = body(unit, "function TUpdateProgress.DownloadList(")
    assert "IsGzipFile(Part)" in listing


def test_comet_and_asteroid_updates_fall_back_to_jpl() -> None:
    """One unreachable host must not stop the comet or asteroid update.

    The asteroid default (mpc5000.dat on www.ap-i.net) has answered with a
    browser security check and with TLS errors, and the comet default is one
    host too. Both updates now try their configured sources first, then the
    NASA/JPL Small-Body Database, converted by cu_sbdb to the same formats.
    The configured sources keep priority, and a failure alert appears only
    when JPL fails as well.
    """
    main = source("pu_main.pas")
    for header, comets in (
        ("procedure Tf_main.UpdateCometsNative;", "True"),
        ("procedure Tf_main.UpdateAsteroidsNative;", "False"),
    ):
        handler = body(main, header)
        assert "Progress.DownloadList(" not in handler
        assert f"cfgm, {comets}) then" in handler
        assert "Progress.UsedJpl" in handler and "rsJplFallbackNote" in handler

    unit = source("cu_update_progress.pas")
    elements = body(unit, "function TUpdateProgress.DownloadElements(")
    primary = elements.index("DownloadList(List, FileName, Data, Main, True)")
    assert primary < elements.index("SbdbCometURL") < elements.index("ConvertSbdbComets")
    assert "if Result or FStopped then" in elements
    assert "Fail('Before NASA/JPL: ' + Primary);" in elements
    listing = body(unit, "function TUpdateProgress.DownloadList(")
    assert "Download(Urls[Index], Part, Main, Fallback)" in listing
    assert listing.count("if not Fallback then") == 2

    sbdb = source("cu_sbdb.pas")
    for url in ("SbdbCometURL", "SbdbAsteroidURL"):
        assert f"{url} = 'https://ssd-api.jpl.nasa.gov/sbdb_query.api?" in sbdb
    assert "sort=H&limit=5001" in sbdb and "SbdbAsteroidLimit = 5000;" in sbdb
    assert "if Pdes = '134340' then" in sbdb
    script = (ROOT / "scripts/about-credit.sh").read_text()
    assert "tests/notices/sbdb-elements.pas" in script


def test_time_data_updates_fall_back_to_iers_iana_and_usno() -> None:
    """One unreachable host must not stop the Delta T update.

    Update > Delta T fetched leap-seconds.list, finals.data and deltat.txt
    from www.ap-i.net alone, which has answered with a browser security check
    and TLS errors. Each file now has checked secondary sources, and Delta T,
    which no other host publishes, is derived from the other two files.
    """
    main = source("pu_main.pas")
    handler = body(main, "procedure Tf_main.UpdateDeltaTNative;")
    assert "Progress.Download(Urls[i]" not in handler
    assert "Progress.DownloadTimeFile(i, Urls[i]" in handler
    assert "Progress.UsedFallback" in handler and "rsTimeFallbackNote" in handler

    unit = source("cu_update_progress.pas")
    files = body(unit, "function TUpdateProgress.DownloadTimeFile(")
    assert files.index("Sources.Add(Url);") < files.index("LeapSecondFallbacks")
    assert "Download(Sources[Index], Raw, Main, True)" in files
    for check in ("CheckLeapSeconds(", "CheckFinals(", "SelectRapidSolution(", "CheckDeltaT("):
        assert check in files
    assert files.index("if Kind = 2 then") < files.index("DeriveDeltaT(")
    assert "if FStopped then" in files

    data = source("cu_time_data.pas")
    for url in (
        "https://hpiers.obspm.fr/iers/bul/bulc/ntp/leap-seconds.list",
        "https://data.iana.org/time-zones/tzdb/leap-seconds.list",
        "https://maia.usno.navy.mil/ser7/finals.daily.extended",
        "https://datacenter.iers.org/data/latestVersion/finals.all.iau2000.txt",
    ):
        assert f"'{url}'" in data
    script = (ROOT / "scripts/about-credit.sh").read_text()
    assert "tests/notices/time-data.pas" in script


def test_spacecraft_come_from_horizons_tables_written_as_spk() -> None:
    """Update > Spacecraft must feed the existing SPICE body layer.

    Horizons makes SPK files for small bodies only; for spacecraft it gives
    state tables. Celeste writes them as SPK files in the private spk folder
    and adds them to the SPK list, so CALCEPH draws them like other bodies.
    The menu item is macOS-only, so other systems keep upstream's menus.
    """
    main = source("pu_main.pas")
    assert "MenuUpdSpacecraft.OnClick := MenuUpdSpacecraftClick;" in main
    handler = body(main, "procedure Tf_main.UpdateSpacecraftNative(Only: TStrings);")
    order = [
        "Bodies := TrackedBodies(SPKdir);",
        "CloseCalcephBody;",
        "Progress.DownloadSpacecraft(SPKdir, cfgm, Chosen, Written)",
        "def_cfgsc.SPKlist.Add(Written[i]);",
        "ReloadSpkBodies;",
    ]
    positions = [handler.index(step) for step in order]
    assert positions == sorted(positions)
    assert "sc.cfgsc.Assign(" not in handler
    reload = body(main, "procedure Tf_main.ReloadSpkBodies;")
    assert reload.index("InitCalcephBody(def_cfgsc);") < reload.index("RefreshAllChild(False);")

    unit = source("cu_update_progress.pas")
    craft = body(unit, "function TUpdateProgress.DownloadSpacecraft(")
    assert "HorizonsVectorsURL(HorizonsCommand(Craft.Body), Start, Stop, Craft.Step)" in craft
    assert "WriteSpkHermite(Fresh, Craft.Body.Id, SpkSunCenter, Craft.Body.Name," in craft
    assert "HorizonsCoverageLimit(" in craft and "if FStopped then" in craft

    horizons = source("cu_horizons.pas")
    assert "HorizonsAPI = 'https://ssd.jpl.nasa.gov/api/horizons.api';" in horizons
    assert "SpkHermiteType = 13;" in horizons
    curated = source("cu_spacecraft.pas")
    assert "(Id: -170; Name: 'JWST'; Step: '6h';" in curated
    assert "(Id: -96; Name: 'Parker Solar Probe'; Step: '1h';" in curated
    script = (ROOT / "scripts/ephemeris-vectors.sh").read_text()
    assert "tests/ephemeris/horizons_spk.pas" in script


def test_spacecraft_are_a_layer_with_a_toggle_symbol_and_details() -> None:
    """Spacecraft must be their own layer, not asteroids by another name.

    The SPK body layer drew every body with the asteroid symbol and could not
    be hidden. Spacecraft (negative NAIF ids) get their own symbol, hide with
    Chart > Show objects > Show spacecraft (kept per chart, default on) and
    say in their details what they are doing and how old their positions
    are. Hidden ones are neither drawn nor found at their place. All of it is
    macOS-only, so other systems keep upstream's layer as it was.
    """
    constant = source("u_constant.pas")
    field = constant.index("ShowSpacecraft: boolean;")
    assert constant.rindex("{$ifdef LCLCocoa}", 0, field) > constant.rindex("{$endif}", 0, field)
    assert "ShowSpacecraft := Source.ShowSpacecraft;" in constant
    assert "ShowSpacecraft := True;" in body(constant, "constructor Tconf_skychart.Create;")

    chart = body(source("cu_skychart.pas"), "function Tskychart.DrawBodies: boolean;")
    hidden = "(cfgsc.ShowSpacecraft or (StrToIntDef(cfgsc.BodiesName[j, i, 1], 0) >= 0))"
    assert hidden in chart
    assert chart.index("Fplot.PlotSpacecraft(xx, yy)") < chart.index(
        "Fplot.PlotAsteroid(xx, yy, cfgsc.AstSymbol, 8);"
    )
    assert "procedure TSplot.PlotSpacecraft(x, y: single);" in source("cu_plot.pas")

    planet = body(source("cu_planet.pas"), "function TPlanet.FindBody(")
    assert "(not cfgsc.ShowSpacecraft) and" in planet
    assert "'Mission:' + tracked.Mission" in planet
    assert "'Data:' + TrackedBodyNote(SPKdir, nom)" in planet

    main = source("pu_main.pas")
    assert "SubShowObjects.Insert(MenuShowComets.MenuIndex + 1, MenuShowSpacecraft);" in main
    assert "ReadBool(section, 'ShowSpacecraft', csc.ShowSpacecraft)" in main
    assert "WriteBool(section, 'ShowSpacecraft', csc.ShowSpacecraft)" in main
    assert "MenuShowSpacecraft.Checked := sc.cfgsc.ShowSpacecraft;" in main
    # A spacecraft found by name is shown, as Find shows a hidden comet.
    assert main.count("sc.cfgsc.ShowSpacecraft := True;") == 2


def test_any_horizons_body_can_be_added_and_removed() -> None:
    """Update > Add from JPL Horizons adds any spacecraft, asteroid or comet.

    The search goes to the Horizons lookup API; only spacecraft, asteroids
    and comets are offered, asked for by number, record or designation with
    every value percent-encoded. Added bodies are kept in the SPK folder and
    downloaded with the curated ones; removing one deletes its file. A comet
    name's '/' is a division slash in the file name and a '/' in its label.
    """
    main = source("pu_main.pas")
    assert "MenuHorizonsBodies.OnClick := MenuHorizonsBodiesClick;" in main
    click = body(main, "procedure Tf_main.MenuHorizonsBodiesClick(Sender: TObject);")
    assert "ShowHorizonsBodies(SPKdir, cfgm, HorizonsBodiesAdded, HorizonsBodiesRemoved);" in click
    assert "UpdateSpacecraftNative(Names);" in body(
        main, "procedure Tf_main.HorizonsBodiesAdded(Names: TStrings);"
    )
    removed = body(main, "procedure Tf_main.HorizonsBodiesRemoved(Files: TStrings);")
    order = ["CloseCalcephBody;", "DeleteFile(slash(SPKdir) + Files[i]);", "ReloadSpkBodies;"]
    positions = [removed.index(step) for step in order]
    assert positions == sorted(positions)

    horizons = source("cu_horizons.pas")
    assert "HorizonsLookupAPI = 'https://ssd.jpl.nasa.gov/api/horizons_lookup.api';" in horizons
    assert "'DES=' + Body.Designation + ';CAP;NOFRAG;'" in horizons
    assert "Quoted(Encoded(Command))" in horizons

    calceph = source("cu_calceph.pas")
    assert "csc.SPKNames[j-1]:=BodyLabel(ExtractFileNameOnly(eph_files[i]));" in calceph
    assert "AddedBodiesFile = 'horizons-bodies.txt';" in source("cu_spacecraft.pas")
    ui = source("cu_horizons_ui.pas")
    assert "FetchText(Url, Main, Reply, Error, Cancel)" in ui
    assert "CanClose := not Searching and not Busy;" in ui


def test_data_menu_groups_refreshes_then_objects_then_status() -> None:
    """On macOS, Update is the Data menu, grouped by what its items do.

    QA found "Update" mixed refreshes with adding and installing objects,
    read as software updates (which are in the Celeste menu), named items
    with bare nouns such as "Comet elements", and kept the solar system
    refreshes apart. The menu keeps its upstream items, renamed and
    reordered under {$ifdef LCLCocoa}, so other systems keep Update.
    """
    main = source("pu_main.pas")
    lang = main[main.index("SubUpdate.Caption := rsUpdate1;") :]
    cocoa = lang[lang.index("{$ifdef LCLCocoa}") : lang.index("{$endif}")]
    for caption in (
        "SubUpdate.Caption := 'Data';",
        "MenuUpdComet.Caption := 'Update Comets';",
        "MenuUpdAsteroid.Caption := 'Update Asteroids';",
        "MenuUpdSatellite.Caption := 'Update Artificial Satellites';",
        "MenuUpdDeltaT.Caption := 'Update Delta T';",
        "MenuUpdGrs.Caption := 'Update Jupiter GRS Longitude';",
        "MenuUpdCatalog.Caption := rsManageObjectCatalog + Ellipsis;",
    ):
        assert caption in cocoa, caption
    arrange = body(main, "procedure Tf_main.ArrangeDataMenu;")
    order = (
        "Order := [MenuUpdateAll, Separator, MenuUpdComet, MenuUpdAsteroid, MenuUpdSatellite,\n"
        "    MenuUpdSpacecraft, Separator, MenuUpdDeltaT, MenuUpdGrs, Separator, "
        "MenuHorizonsBodies,\n"
        "    MenuUpdCatalog, Separator, MenuDataStatus, MenuUpdSoft];"
    )
    assert order in arrange
    assert "MenuUpdateAll.ShortCut := Menus.ShortCut(VK_U, [ssMeta, ssShift]);" in main
    assert "MenuDataStatus.Caption := 'Data Status' + Ellipsis;" in main
    assert "MenuUpdSpacecraft.Caption := 'Update Spacecraft';" in main
    # Before Window and Help, as in other Mac apps.
    assert main.index("ArrangeDataMenu;\n") < main.index(
        "SubUpdate.MenuIndex := SubWindow.MenuIndex;"
    )


def test_update_all_runs_each_refresh_in_one_window() -> None:
    """Data > Update All runs every refresh in one window, then one alert.

    Six items, six windows and six alerts was a chore. Update All shares
    one progress window, names the update running in its Part line, keeps
    each update's message for one summary, and skips the rest after Stop.
    A failure is listed, not shown in its own alert halfway through.
    """
    main = source("pu_main.pas")
    handler = body(main, "procedure Tf_main.MenuUpdateAllClick(Sender: TObject);")
    steps = [
        "BeginUpdateAll(Count);",
        "UpdateCometsNative;",
        "UpdateAsteroidsNative;",
        "UpdateSatellitesNative;",
        "UpdateSpacecraftNative;",
        "UpdateDeltaTNative;",
        "UpdateGrsNative;",
        "EndUpdateAll;",
    ]
    positions = [handler.index(step) for step in steps]
    assert positions == sorted(positions)
    assert handler.count("if not UpdateAllStopped then") == 4
    assert "finally\n    EndUpdateAll;" in handler

    unit = source("cu_update_progress.pas")
    create = body(unit, "constructor TUpdateProgress.Create(")
    assert create.index("if Batch then") < create.index("FForm := BatchForm;")
    destroy = body(unit, "destructor TUpdateProgress.Destroy;")
    assert "if FForm <> BatchForm then" in destroy
    done = body(unit, "procedure TUpdateProgress.Done(")
    assert done.index("BatchDone.Add(Message);") < done.index("ShowAlert(")
    fail = body(unit, "procedure TUpdateProgress.Fail(")
    assert fail.index("BatchFailed.Add(") < fail.index("ShowDiagnosticError(")
    assert "BatchStopped := True;" in body(unit, "procedure TUpdateProgress.StopClick(")
    swift = source("macos/UpdateProgress.swift")
    assert 'model.text("Part")' in swift


def test_data_status_lists_each_source_with_its_age_and_span() -> None:
    """Data > Data Status says when each kind of data was updated and where from.

    The files don't say where they came from and some are copied from the
    bundle, so each update records its source in data-sources.ini; the
    span comes from the files. Update and Update All close the window,
    because a modal window blocks the progress window's Stop, and it shows
    again with the new dates.
    """
    main = source("pu_main.pas")
    status = body(main, "function Tf_main.DataStatusRows: TDataRows;")
    names = [
        "Row('Comets'",
        "Row('Asteroids'",
        "Row('Artificial Satellites'",
        "Row('Spacecraft'",
        "Row('Leap Seconds'",
        "Row('Earth Orientation'",
        "Row('Delta T'",
        "Row('Jupiter GRS Longitude'",
    ]
    positions = [status.index(name) for name in names]
    assert positions == sorted(positions)
    click = body(main, "procedure Tf_main.MenuDataStatusClick(Sender: TObject);")
    assert "ShowDataStatus(DataStatusRows, UpdateDataRow, MenuUpdateAllClick);" in click
    rows = body(main, "procedure Tf_main.UpdateDataRow(Row: integer);")
    for line in (
        "0: UpdateCometsNative;",
        "1: UpdateAsteroidsNative;",
        "2: UpdateSatellitesNative;",
        "3: UpdateSpacecraftNative;",
        "4, 5, 6: UpdateDeltaTNative;",
        "7: UpdateGrsNative;",
    ):
        assert line in rows, line
    assert "DataStatusDir := privatedir;" in main

    unit = source("cu_update_progress.pas")
    done = body(unit, "procedure TUpdateProgress.Done(")
    assert "RecordDataSource(FWhat, FSourceUrl, Now)" in done
    times = body(unit, "function TUpdateProgress.DownloadTimeFile(")
    assert "RecordDataSource(ExtractFileName(FileName), Sources[Index], Now);" in times
    download = body(unit, "function TUpdateProgress.Download(")
    assert "if Result and not Optional then\n      FSourceUrl := Url;" in download

    ui = source("cu_data_status_ui.pas")
    assert "UpdateRow(SelectedRow);" in body(ui, "procedure TStatusWindow.UpdateClick(")
    # Read again whenever an update ends, however it was started.
    assert "OnDataUpdated := @DataStatusChanged;" in ui
    assert "OnDataUpdated();" in body(unit, "destructor TUpdateProgress.Destroy;")
    assert "DataSourcesFile = 'data-sources.ini';" in source("cu_data_status.pas")


def test_data_status_and_horizons_are_ordinary_windows_without_done() -> None:
    """Data Status and Add from JPL Horizons close like other Mac windows.

    QA asked what Done did beyond closing: nothing. As modal dialogs they
    also kept the progress window's Stop from working, so Data Status had
    to close and reopen around an update, and Horizons downloaded what was
    added only when the window closed. Now they are ordinary windows,
    closed with Command-W or the close button: Data Status stays open and
    refreshes, and Add and Remove act at once.
    """
    for name in ("cu_data_status_ui.pas", "cu_horizons_ui.pas"):
        ui = source(name)
        assert "ShowModal" not in ui, name
        assert "'Done'" not in ui and "DoneButton" not in ui, name
        assert "bsDialog" not in ui, name
    # Hidden, a window stayed on screen once an alert had run while it was
    # open, so both are freed when closed, and not closed mid-update.
    for name, form in (
        ("cu_data_status_ui.pas", "TStatusWindow"),
        ("cu_horizons_ui.pas", "TBodiesWindow"),
    ):
        closed = body(source(name), f"procedure {form}.Closed(")
        assert "CloseAction := caFree;" in closed and "Window := nil;" in closed, name
    assert "CanClose := not Busy;" in source("cu_data_status_ui.pas")
    horizons = source("cu_horizons_ui.pas")
    assert "CanClose := not Searching and not Busy;" in horizons
    add = body(horizons, "procedure TBodiesWindow.AddClick(")
    assert add.index("SaveAddedBodies(Dir, Chosen);") < add.index("OnAdded(Names);")
    remove = body(horizons, "procedure TBodiesWindow.RemoveClick(")
    assert "DataUpdateRunning" in remove
    assert remove.index("SaveAddedBodies(Dir, Chosen);") < remove.index("OnRemoved(Files);")


def test_data_status_sorts_by_the_clicked_column() -> None:
    """Clicking a Data Status header sorts by that column, as in Finder.

    Dates sort as dates (not "3 days ago" as text) and states in their own
    order, from the rows' data. The list leaves the direction to OnCompare,
    so a second click must reverse it there. Each item keeps its row's
    index, so Update, Open Source and Show in Finder act on the row shown.
    """
    ui = source("cu_data_status_ui.pas")
    compare = body(ui, "procedure TStatusWindow.Compare(")
    assert "2: Order := CompareValue(Rows[A].Updated, Rows[B].Updated);" in compare
    assert "1: Order := Ord(Rows[A].State) - Ord(Rows[B].State);" in compare
    assert compare.index("Order := A - B;") < compare.index("sdDescending")
    assert "Item.Data := Pointer(PtrInt(I));" in ui
    assert "List.Selected.Index" not in ui
    for setting in (
        "W.List.SortType := stNone;",
        "W.List.AutoSortIndicator := True;",
        "W.List.OnCompare := @W.Compare;",
    ):
        assert setting in ui, setting


def test_stop_aborts_only_a_download_still_running() -> None:
    """Stop must not abort a download whose thread has already finished.

    The wait loop delivers the thread's last callback in CheckSynchronize,
    after which the thread frees its THTTPSend and itself. A Stop clicked in
    the same pass used to call Abort on them anyway: Update All stopped
    during the NASA/JPL comet fallback raised an access violation in
    THTTPSend.Abort (seen in the VM e2e after data.update_all_stop).
    """
    loop = body(
        source("cu_update_progress.pas"),
        "function TUpdateProgress.DownloadOnce(",
    )
    abort = loop.index("Wait.Thread.Abort")
    guard = loop.rindex("if ", 0, abort)
    assert "not Wait.Finished" in loop[guard:abort]
