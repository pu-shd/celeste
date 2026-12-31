// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_time_data;

{ The three files Update > Delta T downloads, checked before they replace the
  ones Celeste uses, and converted when they come from another source:
  - leap-seconds.list: as IERS publishes it, with its own SHA-1 line and
    expiry date. IERS and IANA serve the same bytes as www.ap-i.net.
  - finals.data: the USNO rapid solution (polar motion and UT1-UTC), the
    first 78 columns of IERS/USNO "finals" files, as
    tools/data_pipeline/earth_orientation.py selects them.
  - deltat.txt: decimal year, Delta T and its error. When www.ap-i.net can't
    supply it, it is derived from the other two files, as the bundled table
    is (earth_orientation.derive_delta_t).
  The loaders in pu_main.pas skip what they can't read without a word, so a
  truncated or wrong file would otherwise load as if it were complete. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  // Fallbacks, tried in order after www.ap-i.net.
  LeapSecondFallbacks: array[0..1] of string = (
    'https://hpiers.obspm.fr/iers/bul/bulc/ntp/leap-seconds.list',
    'https://data.iana.org/time-zones/tzdb/leap-seconds.list');
  FinalsFallbacks: array[0..1] of string = (
    'https://maia.usno.navy.mil/ser7/finals.daily.extended',
    'https://datacenter.iers.org/data/latestVersion/finals.all.iau2000.txt');

{ Raises EConvertError, saying why, unless FileName is a complete
  leap-seconds.list whose SHA-1 line matches and which has not expired by
  Today. Returns its expiry date. }
function CheckLeapSeconds(const FileName: string; Today: TDateTime): TDateTime;
{ Raises unless FileName holds consecutive daily USNO rapid records, as
  LoadIERS reads them, from 2000 or earlier through Today at least. }
procedure CheckFinals(const FileName: string; Today: TDateTime);
{ Writes the USNO rapid records of a full finals file (FinalsFallbacks) to
  OutFile, as select_rapid_solution does. Returns the number of records. }
function SelectRapidSolution(const SourceFile, OutFile: string): Integer;
{ Raises unless FileName is a Delta T table LoadDeltaT can read: three
  numbers a line, years increasing, plausible values, reaching ThisYear. }
procedure CheckDeltaT(const FileName: string; ThisYear: Integer);
{ derive_delta_t: Delta T from the rapid UT1-UTC and the leap seconds, one
  line a month over the leap-second list's validity. }
procedure DeriveDeltaT(const FinalsFile, LeapFile, OutFile: string);

implementation

uses
  DateUtils, sha1;

const
  NtpEpoch = 2; // EncodeDate(1900, 1, 1) as a TDateTime
  MjdEpoch = -15018; // EncodeDate(1858, 11, 17) as a TDateTime

procedure Refuse(const Why: string);
begin
  raise EConvertError.Create(Why);
end;

function NoSpaces(const Text: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Text) do
    if not (Text[I] in [' ', #9, #13]) then
      Result := Result + Text[I];
end;

function Words(const Line: string): TStringArray;
begin
  Result := Trim(StringReplace(Line, #9, ' ', [rfReplaceAll])).Split([' '],
    TStringSplitOptions.ExcludeEmpty);
end;

function NtpDay(const Text: string): TDateTime;
var
  Seconds: Int64;
begin
  Seconds := StrToInt64(Text);
  if Seconds mod 86400 <> 0 then
    Refuse('A leap-second date is not on a day boundary');
  Result := NtpEpoch + Seconds div 86400;
end;

type
  TLeap = record
    Day: TDateTime;
    Offset: Integer;
  end;
  TLeaps = array of TLeap;

{ The data lines and the expiry, checked against the file's SHA-1 line: the
  SHA-1 of the update and expiry stamps and each line's first two fields,
  without spaces, as the file's own header describes. }
function ReadLeapSeconds(const FileName: string; out Expiry: TDateTime): TLeaps;
var
  Lines: TStringList;
  Line, Hashed, Stated: string;
  Fields: TStringArray;
  I, N: Integer;
begin
  Result := nil;
  Expiry := 0;
  Hashed := '';
  Stated := '';
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    N := 0;
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      if (Copy(Line, 1, 2) = '#$') or (Copy(Line, 1, 2) = '#@') then
      begin
        Hashed := Hashed + NoSpaces(Copy(Line, 3, MaxInt));
        if Copy(Line, 1, 2) = '#@' then
          Expiry := NtpDay(Trim(Copy(Line, 3, MaxInt)));
      end
      else if Copy(Line, 1, 2) = '#h' then
        Stated := LowerCase(NoSpaces(Copy(Line, 3, MaxInt)))
      else if (Line <> '') and (Line[1] in ['0'..'9']) then
      begin
        if Pos('#', Line) > 0 then
          Line := Copy(Line, 1, Pos('#', Line) - 1);
        Fields := Words(Line);
        if Length(Fields) < 2 then
          Refuse('A leap-second line has too few fields');
        Hashed := Hashed + Fields[0] + Fields[1];
        SetLength(Result, N + 1);
        Result[N].Day := NtpDay(Fields[0]);
        Result[N].Offset := StrToInt(Fields[1]);
        Inc(N);
      end;
    end;
  finally
    Lines.Free;
  end;
  if Stated = '' then
    Refuse('The leap-second list has no SHA-1 line');
  if SHA1Print(SHA1String(Hashed)) <> Stated then
    Refuse('The leap-second list does not match its SHA-1 line');
  if Expiry = 0 then
    Refuse('The leap-second list has no expiry date');
  if Length(Result) < 20 then
    Refuse('The leap-second list is incomplete');
  for I := 0 to High(Result) do
    if (Result[I].Offset < 10) or (Result[I].Offset > 60) or
      ((I > 0) and ((Result[I].Day <= Result[I - 1].Day) or
       (Result[I].Offset < Result[I - 1].Offset))) then
      Refuse('The leap-second list is out of order');
  if Expiry <= Result[High(Result)].Day then
    Refuse('The leap-second list expires before its last entry');
end;

function CheckLeapSeconds(const FileName: string; Today: TDateTime): TDateTime;
begin
  ReadLeapSeconds(FileName, Result);
  if Result <= Today then
    Refuse('The leap-second list has expired');
end;

{ A fixed-point field as an integer count of 10^-Places, exactly. }
function Units(const Text: string; Places: Integer): Int64;
var
  S, Whole, Fraction: string;
  Dot: Integer;
  Negative: Boolean;
begin
  S := Trim(Text);
  Negative := (S <> '') and (S[1] = '-');
  if (S <> '') and (S[1] in ['-', '+']) then
    Delete(S, 1, 1);
  Dot := Pos('.', S);
  if Dot > 0 then
  begin
    Whole := Copy(S, 1, Dot - 1);
    Fraction := Copy(S, Dot + 1, MaxInt);
  end
  else
  begin
    Whole := S;
    Fraction := '';
  end;
  if Whole = '' then
    Whole := '0';
  if (Length(Fraction) > Places) or (Whole + Fraction = '') then
    Refuse('Unexpected number: ' + Text);
  Fraction := Fraction + StringOfChar('0', Places - Length(Fraction));
  Result := StrToInt64(Whole + Fraction);
  if Negative then
    Result := -Result;
end;

{ Value / 10^From to Places decimals (Places < From), half to even, as
  Python formats a Decimal. }
function Rounded(Value: Int64; From, Places: Integer): string;
var
  Divisor, Whole, Rest: Int64;
  I: Integer;
  Negative: Boolean;
begin
  Negative := Value < 0;
  Value := Abs(Value);
  Divisor := 1;
  for I := 1 to From - Places do
    Divisor := Divisor * 10;
  Whole := Value div Divisor;
  Rest := Value mod Divisor;
  if (2 * Rest > Divisor) or ((2 * Rest = Divisor) and Odd(Whole)) then
    Inc(Whole);
  Result := IntToStr(Whole);
  while Length(Result) <= Places do
    Result := '0' + Result;
  Insert('.', Result, Length(Result) - Places + 1);
  if Negative then
    Result := '-' + Result;
end;

type
  TRapid = record
    Day: TDateTime;
    UT1, Sigma: Int64; // 10^-7 s
  end;
  TRapids = array of TRapid;

{ The rapid records of a finals file: the selected 78 columns, or a full
  finals file (www.ap-i.net's has 187 columns and empty future days). Only
  lines with rapid polar motion and UT1, flagged I or P, count, as
  select_rapid_solution and LoadIERS have it. }
function ReadRapid(const FileName: string): TRapids;
var
  Lines: TStringList;
  I, N: Integer;
  Line: string;
  Mjd: Int64;
begin
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    SetLength(Result, Lines.Count);
    N := 0;
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      if (Length(Line) < 78) or not (Line[17] in ['I', 'P']) or not (Line[58] in ['I', 'P']) then
      begin
        // LoadIERS stops at the first day without data; so does this.
        if N > 0 then
          Break;
        Continue;
      end;
      Line := Copy(Line, 1, 78);
      if Trim(Copy(Line, 14, 2)) <> '00' then
        Refuse('Earth orientation records must be whole days');
      Mjd := StrToInt64(Trim(Copy(Line, 8, 5)));
      Result[N].Day := MjdEpoch + Mjd;
      if (N > 0) and (Result[N].Day <> Result[N - 1].Day + 1) then
        Refuse('Earth orientation records must be consecutive days');
      Units(Copy(Line, 19, 9), 6);
      Units(Copy(Line, 38, 9), 6);
      Result[N].UT1 := Units(Copy(Line, 59, 10), 7);
      Result[N].Sigma := Units(Copy(Line, 69, 10), 7);
      if (Abs(Result[N].UT1) >= 10000000) or (Result[N].Sigma < 0) then
        Refuse('Unexpected UT1-UTC');
      Inc(N);
    end;
    SetLength(Result, N);
  finally
    Lines.Free;
  end;
end;

procedure CheckFinals(const FileName: string; Today: TDateTime);
var
  Rapid: TRapids;
begin
  Rapid := ReadRapid(FileName);
  // www.ap-i.net's file starts in 1992, USNO's and IERS's in 1973.
  if (Length(Rapid) < 1000) or (Rapid[0].Day > EncodeDate(2000, 1, 1)) or
    (Rapid[High(Rapid)].Day < Today) then
    Refuse('The Earth orientation data do not reach from 2000 to today');
end;

function SelectRapidSolution(const SourceFile, OutFile: string): Integer;
var
  Source, Selected: TStringList;
  I: Integer;
  Line: string;
begin
  Source := TStringList.Create;
  Selected := TStringList.Create;
  try
    Source.LoadFromFile(SourceFile);
    Selected.LineBreak := #10;
    for I := 0 to Source.Count - 1 do
    begin
      Line := Source[I];
      // Later columns carry the IERS final solution; keep USNO's rapid one.
      if (Length(Line) >= 78) and (Line[17] in ['I', 'P']) and (Line[58] in ['I', 'P']) then
        Selected.Add(Copy(Line, 1, 78));
    end;
    Result := Selected.Count;
    if Result < 1000 then
      Refuse('Not a complete Earth orientation file');
    Selected.SaveToFile(OutFile);
  finally
    Source.Free;
    Selected.Free;
  end;
end;

procedure CheckDeltaT(const FileName: string; ThisYear: Integer);
var
  Lines: TStringList;
  Fields: TStringArray;
  I: Integer;
  Year, Value, Previous: Double;
  Settings: TFormatSettings;
begin
  Settings := DefaultFormatSettings;
  Settings.DecimalSeparator := '.';
  Previous := -1E9;
  Year := 0;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    if Lines.Count < 20 then
      Refuse('The Delta T table is incomplete');
    for I := 0 to Lines.Count - 1 do
    begin
      Fields := Words(Lines[I]);
      if Length(Fields) <> 3 then
        Refuse('A Delta T line does not have three numbers');
      Year := StrToFloat(Fields[0], Settings);
      Value := StrToFloat(Fields[1], Settings);
      StrToFloat(Fields[2], Settings);
      if (Year <= Previous) or (Value < -20) or (Value > 250) then
        Refuse('The Delta T table is out of order or out of range');
      Previous := Year;
    end;
    if Year < ThisYear then
      Refuse('The Delta T table ends before this year');
  finally
    Lines.Free;
  end;
end;

procedure DeriveDeltaT(const FinalsFile, LeapFile, OutFile: string);
var
  Leaps: TLeaps;
  Rapid: TRapids;
  Expiry: TDateTime;
  Output: TStringList;
  I, J: Integer;
  Y, M, D: Word;
  Numerator, Whole, Rest, Value: Int64;
  Year: string;
begin
  Leaps := ReadLeapSeconds(LeapFile, Expiry);
  Rapid := ReadRapid(FinalsFile);
  Output := TStringList.Create;
  try
    Output.LineBreak := #10;
    for I := 0 to High(Rapid) do
    begin
      if (Rapid[I].Day < Leaps[0].Day) or (Rapid[I].Day >= Expiry) then
        Continue;
      DecodeDate(Rapid[I].Day, Y, M, D);
      if (Output.Count > 0) and (D <> 1) and (Rapid[I].Day <> Expiry - 1) then
        Continue;
      J := High(Leaps);
      while Leaps[J].Day > Rapid[I].Day do
        Dec(J);
      // Y + (M-1)/12 + (D-1)/365.25 = Y + ((M-1)*36525 + (D-1)*1200) / 438300.
      Numerator := (Int64(M) - 1) * 36525 + (Int64(D) - 1) * 1200;
      Whole := Numerator * 10000 div 438300;
      Rest := Numerator * 10000 mod 438300;
      if (2 * Rest > 438300) or ((2 * Rest = 438300) and Odd(Whole)) then
        Inc(Whole);
      Year := IntToStr(Y + Whole div 10000) + '.' + Format('%.4d', [Whole mod 10000]);
      // Delta T = TAI-UTC + 32.184 - (UT1-UTC), in 10^-7 s.
      Value := Int64(Leaps[J].Offset) * 10000000 + 321840000 - Rapid[I].UT1;
      Output.Add(Year + #9 + Rounded(Value, 7, 4) + #9 + Rounded(Rapid[I].Sigma, 7, 4));
    end;
    if Output.Count < 2 then
      Refuse('The Earth orientation data and the leap seconds do not overlap');
    Output.SaveToFile(OutFile);
  finally
    Output.Free;
  end;
end;

end.
