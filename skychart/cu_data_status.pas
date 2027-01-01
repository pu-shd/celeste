// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_data_status;
{ What Data > Data Status shows about each kind of downloaded data: when it
  was last updated, the span it covers, and where it came from.

  The data files don't say where they came from, and some are copied from
  the bundle or fetched in the background, so each update records its source
  and time in data-sources.ini, keyed by what it updated. A file without a
  record shows its modification time and the configured source. The span
  comes from the files themselves: the leap-second list's expiry, the last
  day of Earth orientation data, the last year of Delta T, a satellite
  file's element date, a spacecraft table's coverage. }
{$mode objfpc}{$H+}
interface
uses
  Classes, SysUtils;

const
  DataSourcesFile = 'data-sources.ini';

type
  { A row of Data Status. Updated is 0 when the data isn't there. }
  TDataState = (dsCurrent, dsDue, dsMissing);
  TDataRow = record
    Name, Covers, Source, Url, Folder: string;
    Updated: TDateTime;
    State: TDataState;
  end;
  TDataRows = array of TDataRow;

var
  { The folder data-sources.ini is kept in; set when the profile opens. }
  DataStatusDir: string = '';
  { Called when an update ends, so an open Data Status reads its rows again. }
  OnDataUpdated: procedure = nil;

{ The host of Url, without user, port or path; Url itself when it has none. }
function HostOf(const Url: string): string;
{ Records that What was updated from Url (a download address, or a note
  such as "derived") at When. Nothing is recorded without DataStatusDir. }
procedure RecordDataSource(const What, Url: string; When: TDateTime);
{ The last record for What. False when there is none. }
function ReadDataSource(const What: string; out Url: string; out When: TDateTime): Boolean;
{ The "#@" expiry of a leap-seconds.list, or 0. }
function LeapSecondsExpiry(const FileName: string): TDateTime;
{ The last day of a USNO finals file, from its MJD column, or 0. }
function FinalsLastDay(const FileName: string): TDateTime;
{ The last year of a Delta T table (decimal year first on each line), or 0. }
function DeltaTLastYear(const FileName: string): Double;
{ The newest file in Dir matching one of Masks (';'-separated), or ''. }
function NewestFile(const Dir, Masks: string): string;
{ "Today", "Yesterday", "3 days ago", then a date; "Never" for 0. }
function AgeText(When, Today: TDateTime): string;
{ The state column's text. }
function StateText(State: TDataState): string;

implementation

uses
  IniFiles, DateUtils, StrUtils;

resourcestring
  rsNever = 'Never';
  rsToday = 'Today';
  rsYesterday = 'Yesterday';
  rsDaysAgo = '%d days ago';
  rsCurrent = 'Current';
  rsDue = 'Update due';
  rsMissing = 'Not downloaded';

function HostOf(const Url: string): string;
var
  S: string;
  P: Integer;
begin
  S := Trim(Url);
  P := Pos('://', S);
  if P = 0 then
    Exit(S);
  Delete(S, 1, P + 2);
  P := Pos('/', S);
  if P > 0 then
    S := Copy(S, 1, P - 1);
  P := RPos('@', S);
  if P > 0 then
    Delete(S, 1, P);
  P := Pos(':', S);
  if P > 0 then
    S := Copy(S, 1, P - 1);
  Result := LowerCase(S);
end;

function SourcesPath: string;
begin
  Result := IncludeTrailingPathDelimiter(DataStatusDir) + DataSourcesFile;
end;

procedure RecordDataSource(const What, Url: string; When: TDateTime);
var
  Ini: TMemIniFile;
begin
  if (DataStatusDir = '') or (What = '') then
    Exit;
  try
    Ini := TMemIniFile.Create(SourcesPath);
    try
      Ini.WriteString(What, 'Source', Url);
      Ini.WriteString(What, 'Updated', DateToISO8601(When, False));
      Ini.UpdateFile;
    finally
      Ini.Free;
    end;
  except
    // Status is a convenience; an unwritable folder must not stop an update.
    on EStreamError do ;
    on EInOutError do ;
  end;
end;

function ReadDataSource(const What: string; out Url: string; out When: TDateTime): Boolean;
var
  Ini: TMemIniFile;
begin
  Url := '';
  When := 0;
  Result := False;
  if (DataStatusDir = '') or not FileExists(SourcesPath) then
    Exit;
  Ini := TMemIniFile.Create(SourcesPath);
  try
    Url := Ini.ReadString(What, 'Source', '');
    if not TryISO8601ToDate(Ini.ReadString(What, 'Updated', ''), When, False) then
      When := 0;
    Result := (Url <> '') and (When > 0);
  finally
    Ini.Free;
  end;
end;

function ReadLines(const FileName: string; Lines: TStrings): Boolean;
begin
  Result := FileExists(FileName);
  if Result then
  try
    Lines.LoadFromFile(FileName);
  except
    on E: Exception do
      Result := False;
  end;
end;

function LeapSecondsExpiry(const FileName: string): TDateTime;
var
  Lines: TStringList;
  Line: string;
  Seconds: Int64;
begin
  Result := 0;
  Lines := TStringList.Create;
  try
    if not ReadLines(FileName, Lines) then
      Exit;
    for Line in Lines do
      if AnsiStartsStr('#@', Line) and
        TryStrToInt64(Trim(StringReplace(Copy(Line, 3, MaxInt), #9, ' ', [rfReplaceAll])), Seconds) and
        (Seconds > 0) then
        // NTP seconds count from 1900-01-01.
        Exit(EncodeDate(1900, 1, 1) + Seconds / SecsPerDay);
  finally
    Lines.Free;
  end;
end;

function FinalsLastDay(const FileName: string): TDateTime;
const
  MjdZero = -15018; // 1858-11-17 as a TDateTime
var
  Lines: TStringList;
  I: Integer;
  Mjd: Double;
  Fmt: TFormatSettings;
begin
  Result := 0;
  Fmt := DefaultFormatSettings;
  Fmt.DecimalSeparator := '.';
  Lines := TStringList.Create;
  try
    if not ReadLines(FileName, Lines) then
      Exit;
    // Columns 8 to 15 hold the MJD; trailing lines may be short or blank.
    for I := Lines.Count - 1 downto 0 do
      if (Length(Lines[I]) >= 15) and
        TryStrToFloat(Trim(Copy(Lines[I], 8, 8)), Mjd, Fmt) and (Mjd > 40000) then
        Exit(MjdZero + Trunc(Mjd));
  finally
    Lines.Free;
  end;
end;

function DeltaTLastYear(const FileName: string): Double;
var
  Lines: TStringList;
  I: Integer;
  Parts: TStringArray;
  Year: Double;
  Fmt: TFormatSettings;
begin
  Result := 0;
  Fmt := DefaultFormatSettings;
  Fmt.DecimalSeparator := '.';
  Lines := TStringList.Create;
  try
    if not ReadLines(FileName, Lines) then
      Exit;
    for I := Lines.Count - 1 downto 0 do
    begin
      Parts := Trim(StringReplace(Lines[I], #9, ' ', [rfReplaceAll])).Split([' '],
        TStringSplitOptions.ExcludeEmpty);
      if (Length(Parts) >= 2) and TryStrToFloat(Parts[0], Year, Fmt) and
        (Year > 1000) and (Year < 3000) then
        Exit(Year);
    end;
  finally
    Lines.Free;
  end;
end;

function NewestFile(const Dir, Masks: string): string;
var
  Mask: string;
  Found: TSearchRec;
  Newest: Int64;
begin
  Result := '';
  Newest := -1;
  for Mask in Masks.Split([';'], TStringSplitOptions.ExcludeEmpty) do
    if FindFirst(IncludeTrailingPathDelimiter(Dir) + Mask, faAnyFile and not faDirectory, Found) = 0 then
    try
      repeat
        if Found.Time > Newest then
        begin
          Newest := Found.Time;
          Result := IncludeTrailingPathDelimiter(Dir) + Found.Name;
        end;
      until FindNext(Found) <> 0;
    finally
      FindClose(Found);
    end;
end;

function AgeText(When, Today: TDateTime): string;
var
  Days: Integer;
begin
  if When <= 0 then
    Exit(rsNever);
  Days := Trunc(DateOf(Today)) - Trunc(DateOf(When));
  if Days <= 0 then
    Result := rsToday
  else if Days = 1 then
    Result := rsYesterday
  else if Days < 14 then
    Result := Format(rsDaysAgo, [Days])
  else
    Result := FormatDateTime('mmm d, yyyy', When);
end;

function StateText(State: TDataState): string;
begin
  case State of
    dsCurrent: Result := rsCurrent;
    dsDue: Result := rsDue;
  else
    Result := rsMissing;
  end;
end;

end.
