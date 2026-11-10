// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program CompanionLaunchVectors;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, SysUtils, BaseUnix, u_util, cu_branding;
var
  SourceStream, TargetStream: TFileStream;
  Folder, Child, OutputName, LiteralArgument, SideEffect: String;
  ChildPID, Status: LongInt;
  Text: TStringList;
procedure Require(Value: Boolean; const Description: String);
begin
  if not Value then raise Exception.Create(Description);
  WriteLn('PASS: ', Description);
end;
begin
  try
    Application.Initialize;
    Folder := IncludeTrailingPathDelimiter(ParamStr(1)) + 'path with spaces';
    Require(ForceDirectories(Folder), 'owned test directory created');
    Child := IncludeTrailingPathDelimiter(Folder) + MainExecutable + '-launch-probe';
    SourceStream := TFileStream.Create(ParamStr(2), fmOpenRead);
    try
      TargetStream := TFileStream.Create(Child, fmCreate);
      try TargetStream.CopyFrom(SourceStream, 0); finally TargetStream.Free; end;
    finally SourceStream.Free; end;
    Require(fpChmod(Child, &755) = 0, 'test child executable mode set');
    OutputName := IncludeTrailingPathDelimiter(Folder) + 'argv output.txt';
    SideEffect := IncludeTrailingPathDelimiter(Folder) + 'must-not-exist';
    LiteralArgument := 'literal $(touch "' + SideEffect + '") ; text with spaces';
    ChildPID := ExecFork(Child, OutputName, LiteralArgument);
    Require(ChildPID > 0, 'actual argv launcher returned child PID');
    Require(fpWaitPid(ChildPID, @Status, 0) = ChildPID, 'actual child reaped');
    Require(Status = 0, 'actual child exited successfully');
    Require(FileExists(OutputName), 'child recorded its argument');
    Text := TStringList.Create;
    try
      Text.LoadFromFile(OutputName);
      Require((Text.Count = 1) and (Text[0] = LiteralArgument), 'spaces and shell syntax stay literal');
    finally Text.Free; end;
    Require(not FileExists(SideEffect), 'shell command substitution was not executed');
    WriteLn('PASS: companion argv launch vectors');
  except on E: Exception do begin WriteLn(StdErr, 'FAILED: ', E.Message); Halt(1); end; end;
end.
