"""Build pinned native libraries through the isolated executor only."""

from __future__ import annotations

import json
import re
from pathlib import Path

from cartes.errors import IntegrityError
from cartes.executor import Executor
from cartes.locks import Archive, UpstreamLock
from cartes.runner import Runner


def openssl_source(lock: UpstreamLock) -> Archive | None:
    sources = [item for item in lock.archives if item.name == "openssl"]
    prebuilt = [item for item in lock.vendored if "openssl-mac" in item.path]
    if sources and prebuilt:
        raise IntegrityError("OpenSSL has both source and prebuilt inputs")
    if len(sources) > 1:
        raise IntegrityError("OpenSSL source must be unique")
    if not sources:
        return None
    source = sources[0]
    if not re.fullmatch(r"3\.5\.[0-9]+", source.version):
        raise IntegrityError("OpenSSL source must use the supported 3.5 LTS series")
    if source.format != "archive" or source.extract_to != "skychart/native-sources/openssl":
        raise IntegrityError("unexpected OpenSSL source format or destination")
    return source


def check_dylib_metadata(
    architectures: str, build_version: str, identity: str, libraries: list[str]
) -> None:
    minimum = re.findall(r"^\s*minos\s+(\d+\.\d+(?:\.\d+)?)\s*$", build_version, re.M)
    if architectures.strip() != "arm64":
        raise IntegrityError("native library must contain exactly arm64")
    if len(minimum) != 1 or tuple(int(x) for x in minimum[0].split(".")) not in (
        (11, 0),
        (11, 0, 0),
    ):
        raise IntegrityError("native library must declare macOS 11.0 minimum")
    if not re.fullmatch(r"@rpath/lib(?:crypto|ssl)\.3\.dylib", identity):
        raise IntegrityError("OpenSSL identity must be relocatable under @rpath")
    if not libraries or "/usr/lib/libSystem.B.dylib" not in libraries:
        raise IntegrityError("native dependency inventory is missing or unparsed")
    if any(
        not (
            name.startswith(("/usr/lib/", "/System/Library/")) or name == "@rpath/libcrypto.3.dylib"
        )
        for name in libraries
    ):
        raise IntegrityError("native library has a non-system, non-relocatable dependency")


def build_openssl(
    runner: Runner,
    ex: Executor,
    source: Path,
    prefix: Path,
    env: dict[str, str],
    log: Path,
) -> Path:
    """Compile, self-test and inspect OpenSSL inside the supplied build boundary."""
    if env.get("MACOSX_DEPLOYMENT_TARGET") != "11.0":
        raise IntegrityError("OpenSSL build requires the locked macOS 11.0 target")
    build_env = {
        **env,
        "CC": "/usr/bin/clang",
        "CFLAGS": "-arch arm64 -mmacosx-version-min=11.0",
    }

    def run_in(argv: list[str]) -> None:
        runner.run(
            ex.command(
                ["/bin/sh", "-c", 'cd "$1" && shift && exec "$@"', "sh", str(source), *argv],
                build_env,
            ),
            stdout_path=log,
        )

    run_in(
        [
            "/usr/bin/perl",
            "./Configure",
            "darwin64-arm64-cc",
            "shared",
            f"--prefix={prefix}",
            "--libdir=lib",
            f"--openssldir={prefix}/ssl",
        ]
    )
    # Restrict maps to shared libraries; upstream internal test executables are not
    # shipped and some contain non-text symbol bytes in Apple linker maps.
    # Keep the pinned Darwin target's dynamiclib and configured/user link flags.
    # GNU make expands its automatic target variable separately for every link.
    # A single fixed map path would silently overwrite the earlier library maps.
    run_in(
        [
            "/usr/bin/make",
            "-j4",
            "libdir=@rpath",
            f"LIBRPATH={prefix}/lib",
            "LIB_LDFLAGS=-dynamiclib $(CNF_LDFLAGS) $(LDFLAGS) -Wl,-map,$@.map",
        ]
    )
    run_in(["/usr/bin/make", "test"])
    run_in(["/usr/bin/make", "install_sw"])
    libdir = prefix / "lib"
    names = ("libcrypto.3.dylib", "libssl.3.dylib")
    # Darwin's upstream shared_sonameflag uses $(libdir). Override that only
    # during linking, then install into the real configured prefix. IDs are
    # correct in the original linker output; no post-link signature mutation.
    for name in names:
        path = libdir / name

        def out(argv: list[str]) -> str:
            return runner.run(ex.command(argv)).stdout

        architecture = out(["/usr/bin/lipo", "-archs", str(path)])
        version = out(["/usr/bin/vtool", "-show-build", str(path)])
        identities = out(["/usr/bin/otool", "-D", str(path)]).splitlines()
        linked = out(["/usr/bin/otool", "-L", str(path)]).splitlines()
        if len(identities) != 2 or identities[1].strip() != f"@rpath/{name}":
            raise IntegrityError(f"missing or unexpected dylib identity: {name}")
        if not linked or linked[0].strip() != f"{path}:":
            raise IntegrityError(f"unparsed dylib dependencies: {name}")
        libraries: list[str] = []
        for line in linked[1:]:
            match = re.fullmatch(
                r"\s*(\S+) \(compatibility version [0-9.]+, current version [0-9.]+\)", line
            )
            if not match:
                raise IntegrityError(f"unparsed dependency row: {name}")
            libraries.append(match[1])
        if not libraries or libraries[0] != f"@rpath/{name}":
            raise IntegrityError(f"missing dylib self identity: {name}")
        check_dylib_metadata(architecture, version, identities[1].strip(), libraries[1:])
        runner.run(ex.command(["/bin/test", "-s", str(source / f"{name}.map")]))
        with log.open("a") as stream:
            stream.write(
                "NATIVE_LIBRARY "
                + json.dumps(
                    {
                        "name": name,
                        "architecture": architecture.strip(),
                        "minimum_macos": "11.0",
                        "install_name": identities[1].strip(),
                        "dependencies": libraries[1:],
                        "link_map": str(source / f"{name}.map"),
                    },
                    sort_keys=True,
                )
                + "\n"
            )
    return libdir
