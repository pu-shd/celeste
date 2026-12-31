// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program TimeData;

{ Update > Delta T falls back to IERS, IANA and USNO when www.ap-i.net can't
  supply its files, and checks every file before it replaces the one in use:
  the loaders skip what they can't read, so a truncated list or a security
  check page would otherwise load as if it were complete. These checks hold
  cu_time_data to the bundled files, which the reviewed Python pipeline
  (tools/data_pipeline/earth_orientation.py) produced:
  - Delta T derived from the bundled finals.data and leap-seconds.list is
    byte for byte the bundled deltat.txt;
  - the leap-second list's SHA-1 line and expiry are enforced;
  - full finals files (USNO, IERS, and www.ap-i.net's 187 columns) give the
    same rapid records as the selected 78 columns.
  Arguments: the project root and an owned scratch directory. }

{$mode objfpc}{$H+}

uses
  Classes, SysUtils, DateUtils, cu_time_data;

var
  Root, Scratch, Data: string;
  Passed: Integer = 0;

procedure Check(Condition: Boolean; const Name: string);
begin
  if not Condition then
  begin
    WriteLn('FAIL: ', Name);
    Halt(1);
  end;
  Inc(Passed);
end;

function FileText(const FileName: string): string;
var
  Stream: TStringStream;
begin
  Stream := TStringStream.Create('');
  try
    Stream.LoadFromFile(FileName);
    Result := Stream.DataString;
  finally
    Stream.Free;
  end;
end;

procedure SaveText(const FileName, Text: string);
var
  Stream: TStringStream;
begin
  Stream := TStringStream.Create(Text);
  try
    Stream.SaveToFile(FileName);
  finally
    Stream.Free;
  end;
end;

type
  TCheck = procedure(const FileName: string);

var
  CheckDay: TDateTime;
  CheckYear: Integer;

procedure LeapCheck(const FileName: string);
begin
  CheckLeapSeconds(FileName, CheckDay);
end;

procedure FinalsCheck(const FileName: string);
begin
  CheckFinals(FileName, CheckDay);
end;

procedure DeltaTCheck(const FileName: string);
begin
  CheckDeltaT(FileName, CheckYear);
end;

function Refused(Test: TCheck; const FileName: string): Boolean;
begin
  Result := False;
  try
    Test(FileName);
  except
    on E: EConvertError do
      Result := True;
  end;
end;

procedure CheckLeap;
var
  Leap: string;
  Lines: TStringList;
  I: Integer;
begin
  Leap := Data + '/leap-seconds.list';
  Check(CheckLeapSeconds(Leap, EncodeDate(2026, 12, 31)) = EncodeDate(2027, 6, 28),
    'the bundled list checks and expires on 2027-06-28');
  CheckDay := EncodeDate(2027, 6, 28);
  Check(Refused(@LeapCheck, Leap), 'an expired list is refused');
  CheckDay := EncodeDate(2026, 12, 31);
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(Leap);
    I := Lines.Count - 1;
    while (I > 0) and not ((Lines[I] <> '') and (Lines[I][1] in ['0'..'9'])) do
      Dec(I);
    Lines[I] := StringReplace(Lines[I], ' 37 ', ' 38 ', []);
    Lines.SaveToFile(Scratch + '/altered.list');
    Lines.LoadFromFile(Leap);
    while (Lines.Count > 0) and (Copy(Lines[Lines.Count - 1], 1, 2) <> '#h') do
      Lines.Delete(Lines.Count - 1);
    Lines.Delete(Lines.Count - 1);
    Lines.SaveToFile(Scratch + '/no-hash.list');
  finally
    Lines.Free;
  end;
  Check(Refused(@LeapCheck, Scratch + '/altered.list'), 'a changed entry fails the SHA-1 line');
  Check(Refused(@LeapCheck, Scratch + '/no-hash.list'), 'a list without its SHA-1 line is refused');
  SaveText(Scratch + '/page.list', '<html><title>Security check</title></html>');
  Check(Refused(@LeapCheck, Scratch + '/page.list'), 'a security check page is refused');
end;

procedure CheckFinalsFiles;
var
  Finals, Full, Line: string;
  Lines, Wide: TStringList;
  I: Integer;
begin
  Finals := Data + '/finals.data';
  CheckDay := EncodeDate(2026, 12, 31);
  Check(not Refused(@FinalsCheck, Finals), 'the bundled rapid records check');
  CheckDay := EncodeDate(2028, 6, 1);
  Check(Refused(@FinalsCheck, Finals), 'records that end before today are refused');
  CheckDay := EncodeDate(2026, 12, 31);

  // A full finals file, as USNO and IERS publish it and www.ap-i.net keeps:
  // 187 columns, the rapid solution in the first 78, future days empty.
  Lines := TStringList.Create;
  Wide := TStringList.Create;
  try
    Lines.LoadFromFile(Finals);
    Wide.LineBreak := #10;
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I] + '  1.8335 0.0201  I   -10.437     .507     -.917     .165   .182400';
      Wide.Add(Line + StringOfChar(' ', 187 - Length(Line)));
    end;
    Wide.Add('28 218 61819.00' + StringOfChar(' ', 172));
    Wide.Add('28 219 61820.00' + StringOfChar(' ', 172));
    Full := Scratch + '/finals.full';
    Wide.SaveToFile(Full);
    Check(not Refused(@FinalsCheck, Full), 'a full finals file checks as it is');
    Check(SelectRapidSolution(Full, Scratch + '/finals.selected') = Lines.Count,
      'every rapid record is selected');
    Check(FileText(Scratch + '/finals.selected') = FileText(Finals),
      'the selected columns are the bundled rapid records');

    Lines.Delete(500);
    Lines.SaveToFile(Scratch + '/gap.data');
  finally
    Lines.Free;
    Wide.Free;
  end;
  Check(Refused(@FinalsCheck, Scratch + '/gap.data'), 'a missing day is refused');
  SaveText(Scratch + '/page.data', '<html><title>Security check</title></html>');
  Check(Refused(@FinalsCheck, Scratch + '/page.data'), 'a security check page is refused');
  try
    SelectRapidSolution(Scratch + '/page.data', Scratch + '/never.data');
    Check(False, 'nothing is selected from a page');
  except
    on E: EConvertError do
      Check(not FileExists(Scratch + '/never.data'), 'nothing is selected from a page');
  end;
end;

procedure CheckDeltaTFiles;
var
  Two: TStringList;
  I: Integer;
begin
  // The reviewed pipeline's output, exactly.
  DeriveDeltaT(Data + '/finals.data', Data + '/leap-seconds.list', Scratch + '/deltat.txt');
  Check(FileText(Scratch + '/deltat.txt') = FileText(Data + '/deltat.txt'),
    'derived Delta T is the bundled table byte for byte');
  DeriveDeltaT(Scratch + '/finals.full', Data + '/leap-seconds.list', Scratch + '/deltat-full.txt');
  Check(FileText(Scratch + '/deltat-full.txt') = FileText(Data + '/deltat.txt'),
    'a full finals file derives the same table');

  CheckYear := 2026;
  Check(not Refused(@DeltaTCheck, Data + '/deltat.txt'), 'the bundled table checks');
  // www.ap-i.net's table pads with spaces after the tabs and starts in 1657.
  SaveText(Scratch + '/upstream.txt', '1657.0000'#9' 44.0000'#9' 12.0000'#10 +
    FileText(Data + '/deltat.txt'));
  Check(not Refused(@DeltaTCheck, Scratch + '/upstream.txt'), 'the upstream layout checks');
  CheckYear := 2028;
  Check(Refused(@DeltaTCheck, Data + '/deltat.txt'), 'a table that ends before this year is refused');
  CheckYear := 2026;
  Two := TStringList.Create;
  try
    Two.LoadFromFile(Data + '/deltat.txt');
    for I := 0 to Two.Count - 1 do
      Two[I] := Copy(Two[I], 1, LastDelimiter(#9, Two[I]) - 1);
    Two.SaveToFile(Scratch + '/two.txt');
  finally
    Two.Free;
  end;
  Check(Refused(@DeltaTCheck, Scratch + '/two.txt'), 'lines without three numbers are refused');
  SaveText(Scratch + '/page.txt', '<html><title>Security check</title></html>');
  Check(Refused(@DeltaTCheck, Scratch + '/page.txt'), 'a security check page is refused');
end;

begin
  if ParamCount <> 2 then
  begin
    WriteLn('Usage: time-data <project root> <scratch directory>');
    Halt(2);
  end;
  Root := ExcludeTrailingPathDelimiter(ParamStr(1));
  Scratch := ExcludeTrailingPathDelimiter(ParamStr(2));
  Data := Root + '/tools/data/deltat';
  if not ForceDirectories(Scratch) then
  begin
    WriteLn('FAIL: scratch directory');
    Halt(1);
  end;
  CheckLeap;
  CheckFinalsFiles;
  CheckDeltaTFiles;
  WriteLn('PASS: ', Passed, ' time data checks');
end.
