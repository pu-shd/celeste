# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
"""Run the main-window and tray leap-second readers without a GUI."""

from __future__ import annotations

import os
import re
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "tools/data/deltat/leap-seconds.list"
ROWS = re.compile(rb"^([0-9]+)[ \t]+([0-9]+)[ \t]+#.*$", re.MULTILINE)


def implementation(unit: str, start: str, end: str) -> str:
    source = (ROOT / "skychart" / unit).read_text(encoding="latin-1")
    _, body = source.rsplit("\n" + start, 1)
    return start + body.split("\n" + end, 1)[0]


def main() -> None:
    source = SOURCE.read_bytes()
    rows = ROWS.findall(source)
    if len(rows) != 28:
        raise ValueError("expected 28 rows in the IERS leap-second table")
    expected = ", ".join(f"({int(epoch)}, {int(offset)})" for epoch, offset in rows)
    expiry = int(source.split(b"\n#@", 1)[1].splitlines()[0])
    utilities = implementation("u_util.pas", "procedure Splitarg(", "function ExpandTab(")
    app = implementation(
        "pu_main.pas",
        "procedure Tf_main.LoadLeapseconds(",
        "procedure Tf_main.DownloadLeapSeconds;",
    )
    tray = implementation("pu_tray.pas", "procedure Tf_tray.LoadLeapseconds(", "initialization")
    driver = f"""// Contains SkyChart code by Patrick Chevalley, GPL-2.0-or-later.
program leap_seconds;
{{$mode objfpc}}{{$H+}}
uses Classes, SysUtils, DateUtils;
const
  secday = 86400;
  tab = #9;
  expected: array[0..27, 0..1] of Int64 = ({expected});
  expiration = {expiry};
type
  Tf_main = class
    class procedure LoadLeapseconds(CanUpdate: Boolean = True);
    class procedure DownloadLeapSeconds;
  end;
  Tf_tray = class
    class procedure LoadLeapseconds(CanUpdate: Boolean = True);
  end;
var
  appdir, privatedir: string;
  leapseconds: array of array of Double;
  leapsecondexpires: Double;
  numleapseconds: Integer;

function slash(const path: string): string;
begin
  Result := IncludeTrailingPathDelimiter(path);
end;

function FileExistsUTF8(const path: string): Boolean;
begin
  Result := FileExists(path);
end;

function DateTimeToJD(value: TDateTime): Double;
begin
  Result := DateTimeToJulianDate(value);
end;

procedure CopyFile(const source, destination: string);
begin
  raise Exception.Create('Unexpected copy from ' + source + ' to ' + destination);
end;

class procedure Tf_main.DownloadLeapSeconds;
begin
  raise Exception.Create('Unexpected download');
end;

{utilities}
class {app}
class {tray}

procedure Check(const reader: string);
var
  i: Integer;
begin
  if numleapseconds <> Length(expected) then
    raise Exception.CreateFmt('%s loaded %d of 28 records', [reader, numleapseconds]);
  for i := 0 to High(expected) do begin
    if (Abs(leapseconds[i, 0] - (2415020.5 + expected[i, 0] / secday)) > 1e-8) or
       (leapseconds[i, 1] <> expected[i, 1]) then
      raise Exception.CreateFmt('%s read wrong values in record %d', [reader, i + 1]);
  end;
  if Abs(leapsecondexpires - (2415020.5 + expiration / secday)) > 1e-8 then
    raise Exception.Create(reader + ' read the wrong expiration date');
  Writeln('PASS: ', reader, ' read 28 leap-second records and the expiration date');
end;

begin
  privatedir := ParamStr(1);
  Tf_main.LoadLeapseconds(False);
  Check('main window');
  Tf_tray.LoadLeapseconds(False);
  Check('tray');
end.
"""
    with TemporaryDirectory() as scratch:
        work = Path(scratch)
        pascal = work / "leap_seconds.pas"
        pascal.write_text(driver)
        compiler = os.environ.get("NAVCELESTE_FPC", "fpc")
        subprocess.run([compiler, "-FE" + scratch, str(pascal)], check=True)
        for label, data in (
            ("IERS spaces", source),
            ("legacy tabs", ROWS.sub(rb"\1\t\2\t#", source)),
        ):
            print(label, flush=True)
            (work / SOURCE.name).write_bytes(data)
            subprocess.run([str(work / "leap_seconds"), scratch], check=True)


if __name__ == "__main__":
    main()
