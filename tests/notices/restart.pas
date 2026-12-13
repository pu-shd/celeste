// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program RestartVectors;

{ Celeste starts itself again after a change that needs a restart, such as
  turning off "Adjust the window size to the screen DPI". It used to hand its
  own path to the shell unquoted, so a path with a space in it (for example
  ".../Celeste Test.app/Contents/MacOS/celeste") was split by the shell and
  Celeste quit without opening again.

  This copies a small recorder program into a folder whose name has spaces,
  a quote and shell syntax in it, restarts it through RestartProcess, the
  call the main form uses, and checks that it ran as that exact path and that
  no shell command in the name was executed.

  Usage: restart <scratch folder> <restart-child executable> }

{$mode objfpc}{$H+}

uses Interfaces, Classes, SysUtils, BaseUnix, cu_restart;

var
  Checks: Integer = 0;

procedure Check(Condition: Boolean; const Description: string);
begin
  if not Condition then
  begin
    WriteLn(StdErr, 'FAILED: ', Description);
    Halt(1);
  end;
  Inc(Checks);
end;

procedure CopyFile(const Source, Target: string);
var
  Input, Output: TFileStream;
begin
  Input := TFileStream.Create(Source, fmOpenRead);
  try
    Output := TFileStream.Create(Target, fmCreate);
    try
      Output.CopyFrom(Input, 0);
    finally
      Output.Free;
    end;
  finally
    Input.Free;
  end;
end;

var
  Root, Folder, Child, Record_, SideEffect: string;
  Pid, Status, Waited: LongInt;
  Text: TStringList;
begin
  Root := IncludeTrailingPathDelimiter(ParamStr(1));
  // A shell would run the touch in the current folder, so start from Root.
  SideEffect := Root + 'must-not-exist';
  Folder := Root + 'Celeste Test.app' + PathDelim +
    'it''s $(touch must-not-exist) ; here' + PathDelim;
  Check(ForceDirectories(Folder), 'test folder with spaces created');
  Child := Folder + 'celeste';
  CopyFile(ParamStr(2), Child);
  Check(fpChmod(Child, &755) = 0, 'stand-in executable made runnable');
  Record_ := Folder + 'restarted.txt';
  DeleteFile(Record_);

  Check(SetCurrentDir(Root), 'test started from its scratch folder');
  Pid := RestartProcess(Child);
  if Pid > 0 then
    fpWaitPid(Pid, @Status, 0);
  Waited := 0;
  while (not FileExists(Record_)) and (Waited < 50) do
  begin
    Sleep(100);
    Inc(Waited);
  end;
  Check(FileExists(Record_), 'the restarted program ran from a path with spaces');

  Text := TStringList.Create;
  try
    Text.LoadFromFile(Record_);
    Check((Text.Count = 1) and (Text[0] = Child),
      'the restarted program got its path as one argument');
  finally
    Text.Free;
  end;
  Check(not FileExists(SideEffect), 'no shell command in the path was run');

  // A path that cannot be run leaves the caller running and starts nothing.
  Pid := RestartProcess(Folder + 'missing');
  if Pid > 0 then
  begin
    Check(fpWaitPid(Pid, @Status, 0) = Pid, 'failed restart child reaped');
    Check(wifexited(Status) and (wexitstatus(Status) = 127),
      'a restart that cannot run exits its child at once');
  end;

  WriteLn('PASS: ', Checks, ' restart checks');
end.
