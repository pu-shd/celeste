// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program DiagnosticsVectors;

{ The diagnostics log and report (cu_diagnostics) that Celeste's error alerts
  copy for support. A user could only send a screenshot of a bare
  "Access violation" before, so these checks pin what the report must hold
  (versions, the problem, recent events), what it must leave out (the home
  folder path), and that the log stays small and never raises. }

{$mode objfpc}{$H+}
uses Classes, SysUtils, cu_branding, cu_diagnostics;

var Root, Home, Profile, Report, Detail: string;
    Checks: integer = 0;
    Lines: TStringList;

procedure Require(Value: boolean; const Description: string);
begin
  Inc(Checks);
  if not Value then
  begin
    WriteLn('FAILED: ', Description);
    Halt(1);
  end;
end;

function Bytes(const Path: string): Int64;
var Info: TSearchRec;
begin
  Result := -1;
  if FindFirst(Path, faAnyFile, Info) = 0 then
  begin
    Result := Info.Size;
    FindClose(Info);
  end;
end;

begin
  Require(ParamCount = 1, 'fixture directory supplied');
  Root := IncludeTrailingPathDelimiter(ExpandFileName(ParamStr(1)));
  Require(not DirectoryExists(Root), 'fresh fixture directory');
  Home := Root + 'Users/someone';
  Profile := Home + '/Library/Application Support/Celeste';
  // On Linux the program sits beside its fixture; a clash with its own
  // file once left the folder uncreated and every later check misleading.
  Require(ForceDirectories(Profile), 'fixture profile folder created');

  // Before DiagnosticsInit there is no log, and logging is a no-op.
  LogDiagnostic('Early', 'nothing to write yet');
  Require(DiagnosticsLogPath = '', 'no log before the profile is known');

  DiagnosticsInit(Profile, Home);
  Require(DiagnosticsLogPath = Profile + '/' + DiagnosticsLogName, 'log lives in the profile folder');
  Require(FileExists(DiagnosticsLogPath), 'each launch is logged');
  Require(Pos('Started: ' + ProductName + ' ' + ProductVersion, RecentDiagnostics(5)) > 0,
    'the launch line names the Celeste version');

  Require(RedactPaths(Home + '/Desktop/x') = '~/Desktop/x', 'home folder written as ~');
  Require(RedactPaths(Root + 'Users/someoneelse/x') = Root + 'Users/someoneelse/x',
    'only the home folder itself is shortened');

  LogDiagnostic('Catalog install', 'Unzip failed in ' + Profile + '/catalog' + LineEnding + 'second line');
  Lines := TStringList.Create;
  Lines.Text := RecentDiagnostics(2);
  Require(Lines.Count = 2, 'recent events are counted in lines');
  Require(Pos('Catalog install: Unzip failed in ~/Library/Application Support/Celeste/catalog',
    Lines[0]) > 0, 'logged paths are redacted');
  Require(Lines[1] = '    second line', 'continuation lines are indented');
  Lines.Free;

  try
    raise EAccessViolation.Create('Access violation');
  except
    on E: Exception do Detail := ExceptionDetail(E);
  end;
  Require(Pos('EAccessViolation: Access violation', Detail) = 1, 'detail starts with class and message');
  Require(Pos(LineEnding + 'At $', Detail) > 0, 'detail gives the failing address');

  Report := DiagnosticReport('Celeste couldn''t download “SH 2”.', Detail + LineEnding +
    'Source: https://example.invalid/sh2.zip');
  Require(Pos(ProductName + ' diagnostic report', Report) = 1, 'report title first');
  Require(Pos(ProductName + ' ' + ProductVersion + ' (SkyChart ' + ProductUpstreamVersion + ')',
    Report) > 0, 'report gives product and upstream versions');
  Require(Pos(LineEnding + 'macOS ', Report) > 0, 'report gives the macOS version');
  Require(Pos('Problem: Celeste couldn''t download “SH 2”.', Report) > 0, 'report states the problem');
  Require(Pos('EAccessViolation', Report) > 0, 'report carries the error detail');
  Require(Pos('Recent events:', Report) > 0, 'report carries the recent log');
  Require(Pos(Home, Report) = 0, 'report never contains the home folder path');
  Require(Pos('Problem:', DiagnosticReport('', '')) = 0, 'Help menu report has no problem section');

  DiagnosticsLogLimit := 512;
  while Bytes(DiagnosticsLogPath) <= DiagnosticsLogLimit do
    LogDiagnostic('Filler', StringOfChar('x', 100));
  LogDiagnostic('After limit', 'rotated');
  Require(FileExists(DiagnosticsLogPath + '.1'), 'a full log is moved aside');
  Require(Bytes(DiagnosticsLogPath) < DiagnosticsLogLimit, 'the new log starts small');
  Require(Pos('After limit: rotated', RecentDiagnostics(1)) > 0, 'logging continues after rotation');

  DiagnosticsInit(Root + 'missing/and/unwritable', Home);
  LogDiagnostic('Unwritable', 'must not raise');
  Require(RecentDiagnostics(5) = '', 'an unwritable log is silently skipped');

  WriteLn('PASS: ', Checks, ' diagnostics checks');
end.
