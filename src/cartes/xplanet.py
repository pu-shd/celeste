"""Source-built planet renderer and image libraries, confined to the build executor."""

from __future__ import annotations

import json
import re
from pathlib import Path
from typing import Any

from cartes.errors import IntegrityError
from cartes.executor import Executor
from cartes.jpeg_exports import guest_script as jpeg_export_script
from cartes.locks import UpstreamLock
from cartes.native_images import PROBES, guest_script
from cartes.runner import Runner

NAMES = ("libjpeg.9.dylib", "libpng16.16.dylib", "xplanet")


def source_inputs(lock: UpstreamLock) -> bool:
    names = {item.name for item in lock.archives} & {"xplanet", "jpeg", "libpng", "autoconf-aux"}
    if not names:
        return False
    if names != {"xplanet", "jpeg", "libpng", "autoconf-aux"}:
        raise IntegrityError("all planet renderer source inputs are required")
    expected = {
        "xplanet": ("svn-r224", "svn-snapshot"),
        "jpeg": ("9f", "archive"),
        "libpng": ("1.6.59", "archive"),
        "autoconf-aux": ("2.72", "archive"),
    }
    for item in lock.archives:
        if item.name in expected and (
            (item.version, item.format) != expected[item.name]
            or item.extract_to != "skychart/native-sources/" + item.name
        ):
            raise IntegrityError("unexpected planet renderer source pin")
    if any("xplanet-mac" in item.path for item in lock.vendored):
        raise IntegrityError("source and prebuilt xplanet cannot coexist")
    return True


def check_metadata(
    name: str, architecture: str, version: str, identity: str, libraries: list[str]
) -> None:
    minimum = re.findall(r"(?m)^\s*minos\s+(\S+)\s*$", version)
    if (
        name not in NAMES
        or architecture.strip() != "arm64"
        or minimum not in (["11.0"], ["11.0.0"])
    ):
        raise IntegrityError("native renderer must be arm64 with macOS11 minimum")
    if name.endswith(".dylib") and identity != "@rpath/" + name:
        raise IntegrityError("native image library identity is not relocatable")
    allowed = {"@rpath/libjpeg.9.dylib", "@rpath/libpng16.16.dylib"}
    if not libraries or any(
        not (s.startswith(("/usr/lib/", "/System/Library/")) or s in allowed) for s in libraries
    ):
        raise IntegrityError("unexpected native renderer dependency")
    if "/usr/lib/libSystem.B.dylib" not in libraries:
        raise IntegrityError("missing system runtime dependency")
    if name == "libpng16.16.dylib" and "/usr/lib/libz.1.dylib" not in libraries:
        raise IntegrityError("PNG must link the macOS system zlib")
    if name == "xplanet" and not allowed.issubset(libraries):
        raise IntegrityError("renderer must link both source-built image libraries")


def build_xplanet(
    runner: Runner,
    ex: Executor,
    tree: Path,
    prefix: Path,
    evidence: Path,
    env: dict[str, str],
    log: Path,
) -> Path:
    native_env = {
        **env,
        "CC": "/usr/bin/clang",
        "CXX": "/usr/bin/clang++",
        "CFLAGS": "-arch arm64 -mmacosx-version-min=11.0",
        "CXXFLAGS": "-std=c++11 -arch arm64 -mmacosx-version-min=11.0",
    }
    if env.get("MACOSX_DEPLOYMENT_TARGET") != "11.0":
        raise IntegrityError("native renderer requires the macOS11 deployment target")
    jpeg = tree / "native-sources/jpeg/jpeg-9f"
    png = tree / "native-sources/libpng/libpng-1.6.59"
    planet = tree / "native-sources/xplanet/xplanet-r224"
    libdir = prefix / "lib"

    def run_in(directory: Path, argv: list[str], overrides: dict[str, str] | None = None) -> str:
        return runner.run(
            ex.command(
                ["/bin/sh", "-c", 'cd "$1" && shift && exec "$@"', "sh", str(directory), *argv],
                {**native_env, **(overrides or {})},
            ),
            stdout_path=log,
        ).stdout

    runner.run(ex.command(["/bin/mkdir", "-p", str(libdir), str(evidence)]))
    runner.run(ex.command(["/usr/bin/python3", "-c", jpeg_export_script(), str(jpeg)]))
    for source in (jpeg, png):
        run_in(
            source,
            [
                "/bin/sh",
                "./configure",
                "--disable-shared",
                "--enable-static",
                "--prefix=" + str(prefix),
            ],
        )
        run_in(source, ["/usr/bin/make", "-j4"])
        run_in(source, ["/usr/bin/make", "check"])
    for source, archive, name, extra in [
        (jpeg, "libjpeg.a", NAMES[0], []),
        (png, "libpng16.a", NAMES[1], ["-lz"]),
    ]:
        run_in(
            source,
            [
                "/usr/bin/clang",
                "-arch",
                "arm64",
                "-mmacosx-version-min=11.0",
                "-dynamiclib",
                "-Wl,-install_name,@rpath/" + name,
                "-Wl,-map," + str(source / (name + ".map")),
                "-Wl,-all_load",
                str(source / ".libs" / archive),
                "-o",
                str(libdir / name),
                *extra,
            ],
        )
    for alias, target in [
        ("libjpeg.dylib", NAMES[0]),
        ("libpng.dylib", NAMES[1]),
        ("libpng16.dylib", NAMES[1]),
    ]:
        runner.run(ex.command(["/bin/ln", "-sf", target, str(libdir / alias)]))
    # r224's 2003 config scripts predate AArch64. Keep the original snapshot,
    # but use the separately hash-pinned GNU release's unmodified build helpers.
    auxiliary = tree / "native-sources/autoconf-aux/autoconf-2.72/build-aux"
    for name in ("config.guess", "config.sub"):
        runner.run(ex.command(["/bin/cp", str(auxiliary / name), str(planet / name)]))
    # The reconstructed SVN export intentionally normalizes modes to 0644.
    # Automake invokes install-sh directly when bootstrapping dependency files.
    runner.run(
        ex.command(
            [
                "/bin/chmod",
                "0755",
                *(
                    str(planet / name)
                    for name in ("install-sh", "missing", "depcomp", "config.guess", "config.sub")
                ),
            ]
        )
    )
    planet_env = {
        "CPPFLAGS": f"-I{jpeg} -I{png}",
        "LDFLAGS": f"-L{libdir} -Wl,-rpath,@executable_path -Wl,-map,{planet}/src/xplanet.map",
    }
    run_in(
        planet,
        [
            "/bin/sh",
            "./configure",
            "--with-x=no",
            "--with-aqua=no",
            "--with-xscreensaver=no",
            "--with-freetype=no",
            "--with-pango=no",
            "--with-gif=no",
            "--with-tiff=no",
            "--with-cspice=no",
            "--prefix=" + str(prefix),
        ],
        planet_env,
    )
    run_in(planet, ["/usr/bin/make", "-C", "src", "-j4"], planet_env)
    runner.run(ex.command(["/bin/cp", str(planet / "src/xplanet"), str(libdir / "xplanet")]))
    for name in NAMES:
        path = libdir / name

        def out(argv: list[str]) -> str:
            return runner.run(ex.command(argv)).stdout

        architecture = out(["/usr/bin/lipo", "-archs", str(path)])
        version = out(["/usr/bin/vtool", "-show-build", str(path)])
        identity = ""
        if name.endswith(".dylib"):
            ids = out(["/usr/bin/otool", "-D", str(path)]).splitlines()
            if len(ids) != 2:
                raise IntegrityError("unparsed native image library identity")
            identity = ids[1].strip()
        rows = out(["/usr/bin/otool", "-L", str(path)]).splitlines()
        if not rows or rows[0].strip() != str(path) + ":":
            raise IntegrityError("unparsed native renderer dependencies")
        linked: list[str] = []
        for row in rows[1:]:
            match = re.fullmatch(
                r"\s*(\S+) \(compatibility version [0-9.]+, current version [0-9.]+\)", row
            )
            if not match:
                raise IntegrityError("unparsed native renderer dependency row")
            linked.append(match[1])
        if identity and (not linked or linked.pop(0) != identity):
            raise IntegrityError("native image library self identity is missing")
        check_metadata(name, architecture, version, identity, linked)
        map_path = (jpeg if name == NAMES[0] else png) / (name + ".map")
        if name == "xplanet":
            map_path = planet / "src/xplanet.map"
        runner.run(ex.command(["/bin/test", "-s", str(map_path)]))
        with log.open("a") as stream:
            stream.write(
                "NATIVE_LIBRARY "
                + json.dumps(
                    {
                        "name": name,
                        "architecture": "arm64",
                        "minimum_macos": "11.0",
                        "install_name": identity,
                        "dependencies": linked,
                        "link_map": str(map_path),
                    },
                    sort_keys=True,
                )
                + "\n"
            )
    reports: list[dict[str, Any]] = []
    for label, body, extension, texture in PROBES:
        image = evidence / (label + "." + extension)
        bitmap = evidence / (label + "-" + extension + ".bmp")
        config = evidence / (label + ".cfg")
        if not body:
            runner.run(
                ex.command(
                    [
                        "/usr/bin/sips",
                        "--resampleHeightWidth",
                        "128",
                        "128",
                        "--setProperty",
                        "format",
                        "png",
                        str(tree / "tools/data" / texture),
                        "--out",
                        str(image),
                    ]
                ),
                stdout_path=log,
            )
        else:
            runner.run(
                ex.command(
                    [
                        "/usr/bin/python3",
                        "-c",
                        "import sys;from pathlib import Path;"
                        "Path(sys.argv[1]).write_text(sys.argv[2])",
                        str(config),
                        f"[{body}]\nmap={tree / 'tools/data' / texture}\n",
                    ]
                )
            )
            runner.run(
                ex.command(
                    [
                        str(libdir / "xplanet"),
                        "-config",
                        str(config),
                        "-body",
                        body,
                        "-geometry",
                        "128x128",
                        "-latitude",
                        "0",
                        *(
                            ["-localtime", "12"]
                            if label.startswith("texture-")
                            else ["-longitude", "0"]
                        ),
                        "-radius",
                        "45",
                        "-date",
                        "20260101.120000",
                        "-num_times",
                        "1",
                        "-output",
                        str(image),
                    ]
                ),
                stdout_path=log,
                timeout=120,
            )
        runner.run(
            ex.command(["/usr/bin/sips", "-s", "format", "bmp", str(image), "--out", str(bitmap)]),
            stdout_path=log,
        )
        result = runner.run(
            ex.command(["/usr/bin/python3", "-c", guest_script(), str(bitmap), str(image)])
        )
        rows = [
            line.removeprefix("NATIVE_RENDER ")
            for line in result.stdout.splitlines()
            if line.startswith("NATIVE_RENDER ")
        ]
        if len(rows) != 1:
            raise IntegrityError("missing native image probe report")
        report = json.loads(rows[0])
        if (
            report.get("image") != image.name
            or report.get("width") != 128
            or report.get("height") != 128
            or report.get("colours", 0) <= 16
            or not re.fullmatch(r"[0-9a-f]{64}", report.get("sha256", ""))
        ):
            raise IntegrityError("native planet image gate failed")
        reports.append(report)
        with log.open("a") as stream:
            stream.write(result.stdout)
    payload = json.dumps({"result": "pass", "renders": reports}, indent=2) + "\n"
    runner.run(
        ex.command(
            [
                "/usr/bin/python3",
                "-c",
                "import sys;from pathlib import Path;Path(sys.argv[1]).write_text(sys.argv[2])",
                str(evidence / "report.json"),
                payload,
            ]
        )
    )
    return libdir
