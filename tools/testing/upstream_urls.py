# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Generate isolated native vectors from the actual upstream URL construction block."""

from __future__ import annotations

import json
import re
from pathlib import Path


def pascal(text: str) -> str:
    return "'" + text.replace("'", "''") + "'"


def generate(root: Path) -> str:
    constants = (root / "skychart/u_constant.pas").read_text()
    search = (root / "skychart/pu_search.pas").read_text()
    matches = [
        m.group(0)
        for m in re.finditer(r"sesame_maxurl\s*=.*?sesame_url:.*?\);", constants, re.DOTALL)
    ]
    tle = [
        m.group(0)
        for m in re.finditer(r"^\s*URL_CELESTRAK1\s*=\s*'[^']+';", constants, re.MULTILINE)
    ]
    if len(matches) != 1 or len(tle) != 1:
        raise ValueError("URL constant boundary is missing or ambiguous")
    section = search.split("function Tf_search.SearchOnline: boolean;", 1)[1]
    before, after = "vo_sesame:=slash(VODir)+'vo_sesame.xml';", "HTTPRequest:=THTTPthread.Create;"
    if section.count(before) != 1 or section.count(after) != 1:
        raise ValueError("URL construction boundary is missing or ambiguous")
    body = section.split(before, 1)[1].split(after, 1)[0]
    cases = json.loads((root / "tests/upstream-urls/cases.json").read_text())["cases"]
    checks = [
        "Check(ActualURL("
        + str(c["mirror"])
        + ","
        + str(c["catalogue"])
        + ","
        + pascal(c["name"])
        + ")="
        + pascal(c["expected"])
        + ","
        + pascal(
            "mirror="
            + str(c["mirror"])
            + " catalogue="
            + str(c["catalogue"])
            + " name="
            + c["name"]
        )
        + ");"
        for c in cases
    ]
    checks.append(
        "Check(URL_CELESTRAK1="
        + pascal("https://celestrak.org/NORAD/elements/gp.php?GROUP=visual&FORMAT=tle")
        + ",'Celestrak visual TLE endpoint');"
    )
    return (
        """// Generated test fragments: SkyChart, Patrick Chevalley, GPL-2.0-or-later.
program upstream_urls;
{$mode objfpc}{$H+}
uses SysUtils, synacode;
const
"""
        + matches[0]
        + "\n"
        + tle[0]
        + """
var Checks, Failures: Integer;
function ActualURL(SesameUrlNum, SesameCatNum: Integer; num: string): string;
var url, cat, n: string;
begin
  Result := '';
  if (SesameUrlNum<0) or (SesameUrlNum>=sesame_maxurl) then Exit;
"""
        + body
        + """
  Result := url;
end;
procedure Check(Condition: Boolean; Name: string);
begin
  Inc(Checks);
  if not Condition then begin Inc(Failures); Writeln('FAIL: ',Name); end;
end;
begin
  Checks:=0; Failures:=0;
"""
        + "\n".join(checks)
        + """
  Writeln('upstream URL vectors: checks=',Checks,' failures=',Failures);
  if Failures<>0 then Halt(1);
  Writeln('PASS: actual Sesame and Celestrak URL construction');
end.
"""
    )


if __name__ == "__main__":
    import sys

    Path(sys.argv[1]).write_text(generate(Path.cwd()))
