// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_sbdb;

{ Comet and asteroid elements from the NASA/JPL Small-Body Database (SBDB)
  query API, written in the formats Celeste already loads: the MPC one-line
  comet format (as CometEls.txt) and MPCORB. Update > Comet elements and
  Asteroid elements use them when their configured sources fail, so one
  unreachable host no longer stops the update. The data terms are recorded
  with the pinned snapshot in data/sources/jpl-ssd.

  The comet line is a port of tools/data_pipeline/comet_samples.py, which
  produced the reviewed bundled samples; tests/notices/sbdb-elements.pas
  checks that both give the same lines for the pinned JPL snapshot. Numbers
  are rounded as decimals, half to even, as Python's Decimal does, so the
  output does not depend on binary floating point. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  // The fields and order tools/data_pipeline/comet_samples.py reads.
  SbdbCometURL = 'https://ssd-api.jpl.nasa.gov/sbdb_query.api?sb-kind=c&fields=' +
    'full_name,pdes,epoch,tp,q,e,w,om,i,M1,K1,source,first_obs,last_obs&full-prec=true';
  // The brightest numbered asteroids, one more than kept to allow for Pluto.
  SbdbAsteroidLimit = 5000;
  SbdbAsteroidURL = 'https://ssd-api.jpl.nasa.gov/sbdb_query.api?sb-kind=a&sb-ns=n&fields=' +
    'full_name,pdes,name,epoch,ma,w,om,i,e,a,H,G,source&full-prec=true&sort=H&limit=5001';

type
  TSbdbResult = record
    Written, Skipped: Integer;
  end;

{ One comet row (values in comet_samples.FIELDS order, '' for null) as an MPC
  comet line without its line ending; raises on anything that does not fit. }
function SbdbCometLine(const Row: array of string): string;
{ One asteroid row (full_name, pdes, name, epoch, ma, w, om, i, e, a, H, G,
  source) as an MPCORB line; raises on anything that does not fit. }
function SbdbAsteroidLine(const Row: array of string): string;
{ Text with Places decimals, rounded half to even, right-justified in Width
  (blank when Text is empty); Tenths4 multiplies by 0.4 first, which turns
  SBDB's comet K1 into the MPC slope. Raises when it does not fit. }
function SbdbFixed(const Text: string; Width, Places: Integer; Tenths4: Boolean = False): string;
{ Convert a saved query response. Rows that do not fit are skipped and
  counted; a response that is not an SBDB result raises. }
function ConvertSbdbComets(const JsonFile, OutFile: string): TSbdbResult;
function ConvertSbdbAsteroids(const JsonFile, OutFile: string): TSbdbResult;

implementation

uses
  DateUtils, fpjson, jsonparser;

const
  Base62 = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';
  CometFields: array[0..13] of string = ('full_name', 'pdes', 'epoch', 'tp', 'q', 'e',
    'w', 'om', 'i', 'M1', 'K1', 'source', 'first_obs', 'last_obs');
  AsteroidFields: array[0..12] of string = ('full_name', 'pdes', 'name', 'epoch', 'ma',
    'w', 'om', 'i', 'e', 'a', 'H', 'G', 'source');
  MaxDigits = 18;

type
  { A decimal as Mantissa / 10^Scale, with the sign kept apart so that -0.04
    still formats as -0.0, as Python does. }
  TDec = record
    Negative: Boolean;
    Mantissa: QWord;
    Scale: Integer;
  end;

function Pow10(N: Integer): QWord;
begin
  Result := 1;
  while N > 0 do
  begin
    Result := Result * 10;
    Dec(N);
  end;
end;

function ParseDec(const Text: string): TDec;
var
  I, Digits: Integer;
  Seen, Point: Boolean;
begin
  Result.Negative := False;
  Result.Mantissa := 0;
  Result.Scale := 0;
  Digits := 0;
  Seen := False;
  Point := False;
  I := 1;
  if (I <= Length(Text)) and (Text[I] in ['+', '-']) then
  begin
    Result.Negative := Text[I] = '-';
    Inc(I);
  end;
  for I := I to Length(Text) do
    case Text[I] of
      '0'..'9':
        begin
          Seen := True;
          if (Digits = 0) and (Text[I] = '0') then
          begin
            if Point then
              Inc(Result.Scale);
            Continue;
          end;
          // Digits past what fits change nothing at the widths written here.
          if Digits >= MaxDigits then
          begin
            if not Point then
              raise EConvertError.Create('Number too large: ' + Text);
            Continue;
          end;
          Result.Mantissa := Result.Mantissa * 10 + QWord(Ord(Text[I]) - Ord('0'));
          Inc(Digits);
          if Point then
            Inc(Result.Scale);
        end;
      '.':
        if Point then
          raise EConvertError.Create('Not a number: ' + Text)
        else
          Point := True;
    else
      raise EConvertError.Create('Not a number: ' + Text);
    end;
  if not Seen then
    raise EConvertError.Create('Not a number: ' + Text);
end;

{ comet_samples.number. }
function SbdbFixed(const Text: string; Width, Places: Integer; Tenths4: Boolean): string;
var
  D: TDec;
  Divisor, Whole, Rest: QWord;
  Digits: string;
begin
  if Text = '' then
    Exit(StringOfChar(' ', Width));
  D := ParseDec(Text);
  if Tenths4 then
  begin
    D.Mantissa := D.Mantissa * 4;
    Inc(D.Scale);
  end;
  if D.Scale > Places then
  begin
    if D.Scale - Places > 19 then
      Whole := 0
    else
    begin
      Divisor := Pow10(D.Scale - Places);
      Whole := D.Mantissa div Divisor;
      Rest := D.Mantissa mod Divisor;
      if (Rest > Divisor - Rest) or ((Rest = Divisor - Rest) and Odd(Whole)) then
        Inc(Whole);
    end;
  end
  else
    Whole := D.Mantissa * Pow10(Places - D.Scale);
  Digits := IntToStr(Whole);
  if Places > 0 then
  begin
    if Length(Digits) <= Places then
      Digits := StringOfChar('0', Places - Length(Digits) + 1) + Digits;
    Insert('.', Digits, Length(Digits) - Places + 1);
  end;
  if D.Negative then
    Digits := '-' + Digits;
  if Length(Digits) > Width then
    raise EConvertError.Create('Value outside its field: ' + Text);
  Result := StringOfChar(' ', Width - Length(Digits)) + Digits;
end;

{ A Julian date as a calendar date and the day's fraction to 4 decimals,
  rounded half to even; a fraction that rounds to a whole day moves on to
  the next date, as comet_samples.line does. }
procedure CalendarDay(const JulianDate: string; out Day: TDateTime; out Fraction: Integer);
var
  D: TDec;
  Units, Offset, Whole, Rest, Divisor: Int64;
begin
  D := ParseDec(JulianDate);
  if D.Negative or (D.Scale > 12) then
    raise EConvertError.Create('Unexpected Julian date: ' + JulianDate);
  // Offset from JD 2451544.5 (2000-01-01 0h) in 1e-Scale days, Scale >= 1.
  if D.Scale = 0 then
  begin
    D.Mantissa := D.Mantissa * 10;
    D.Scale := 1;
  end;
  Units := Int64(Pow10(D.Scale));
  Offset := Int64(D.Mantissa) - 24515445 * (Units div 10);
  Whole := Offset div Units;
  Rest := Offset mod Units;
  if Rest < 0 then
  begin
    Dec(Whole);
    Inc(Rest, Units);
  end;
  if D.Scale > 4 then
  begin
    Divisor := Int64(Pow10(D.Scale - 4));
    Fraction := Rest div Divisor;
    Rest := Rest mod Divisor;
    if (Rest > Divisor - Rest) or ((Rest = Divisor - Rest) and Odd(Fraction)) then
      Inc(Fraction);
  end
  else
    Fraction := Rest * Int64(Pow10(4 - D.Scale));
  if Fraction = 10000 then
  begin
    Inc(Whole);
    Fraction := 0;
  end;
  Day := EncodeDate(2000, 1, 1) + Whole;
end;

function IsDigits(const Text: string; First, Last: Integer): Boolean;
var
  I: Integer;
begin
  Result := (First <= Last) and (Last <= Length(Text));
  for I := First to Last do
    if Result and not (Text[I] in ['0'..'9']) then
      Result := False;
end;

{ comet_samples.designation: the 12-character MPC comet identifier. }
function CometDesignation(const FullName, Pdes: string): string;
var
  Number, Kind, Fragment, Rest: string;
  Dash, Year, Order, Century: Integer;
  Month, Second, Digits: string;
begin
  // A numbered comet: 1P, 73P-BA, ...
  Dash := Pos('-', Pdes);
  if Dash > 0 then
  begin
    Number := Copy(Pdes, 1, Dash - 1);
    Fragment := Copy(Pdes, Dash + 1, MaxInt);
  end
  else
  begin
    Number := Pdes;
    Fragment := '';
  end;
  if (Length(Number) >= 2) and (Length(Number) <= 5) and
    (Number[Length(Number)] in ['P', 'D', 'I']) and IsDigits(Number, 1, Length(Number) - 1) and
    ((Dash = 0) or ((Length(Fragment) in [1, 2]) and (Fragment[1] in ['A'..'Z']) and
     ((Length(Fragment) = 1) or (Fragment[2] in ['A'..'Z'])))) then
  begin
    Kind := Number[Length(Number)];
    Result := Format('%.4d', [StrToInt(Copy(Number, 1, Length(Number) - 1))]) + Kind +
      Format('%7s', [LowerCase(Fragment)]);
    Exit;
  end;
  // A provisional designation: 2023 A3, 1996 B2-A, 2019 Q4-AB ...
  Kind := Copy(FullName, 1, Pos('/', FullName) - 1);
  if (Kind <> 'C') and (Kind <> 'P') and (Kind <> 'D') and (Kind <> 'X') and (Kind <> 'I') then
    raise EConvertError.Create('Invalid comet designation: ' + FullName);
  if (Length(Pdes) < 6) or not IsDigits(Pdes, 1, 4) or (Pdes[5] <> ' ') or
    not (Pdes[6] in ['A'..'Z']) then
    raise EConvertError.Create('Invalid comet designation: ' + FullName);
  Year := StrToInt(Copy(Pdes, 1, 4));
  Month := Pdes[6];
  Rest := Copy(Pdes, 7, MaxInt);
  Second := '';
  if (Rest <> '') and (Rest[1] in ['A'..'Z']) then
  begin
    Second := Rest[1];
    Delete(Rest, 1, 1);
  end;
  Dash := Pos('-', Rest);
  if Dash > 0 then
  begin
    Fragment := Copy(Rest, Dash + 1, MaxInt);
    Digits := Copy(Rest, 1, Dash - 1);
    if not (Length(Fragment) in [1, 2]) or not (Fragment[1] in ['A'..'Z', '0'..'9']) or
      ((Length(Fragment) = 2) and not (Fragment[2] in ['A'..'Z', '0'..'9'])) then
      raise EConvertError.Create('Invalid comet designation: ' + FullName);
  end
  else
  begin
    Fragment := '';
    Digits := Rest;
  end;
  if (Length(Digits) > 3) or ((Digits <> '') and not IsDigits(Digits, 1, Length(Digits))) then
    raise EConvertError.Create('Invalid comet designation: ' + FullName);
  if Length(Fragment) = 2 then
  begin
    Result := StringReplace(Kind + Pdes, ' ', '', [rfReplaceAll]);
    Result := Format('%12s', [Result]);
    Exit;
  end;
  if Digits = '' then
    Order := 0
  else
    Order := StrToInt(Digits);
  Century := Year div 100;
  if (Century > 61) or (Order div 10 > 61) then
    raise EConvertError.Create('Invalid comet designation: ' + FullName);
  Result := '    ' + Kind + Base62[Century + 1] + Format('%.2d', [Year mod 100]) + Month +
    Base62[Order div 10 + 1] + IntToStr(Order mod 10);
  if Fragment <> '' then
    Result := Result + LowerCase(Fragment)
  else if Second <> '' then
    Result := Result + Second
  else
    Result := Result + '0';
end;

function Printable(const Text: string): Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := 1 to Length(Text) do
    if (Text[I] < ' ') or (Text[I] > '~') or (Text[I] = '"') then
      Exit(False);
end;

function SbdbCometLine(const Row: array of string): string;
var
  Name, Identifier: string;
  Day, EpochDay: TDateTime;
  Fraction, Ignored: Integer;
begin
  if Length(Row) <> Length(CometFields) then
    raise EConvertError.Create('Unexpected comet row');
  if (Row[0] = '') or (Row[1] = '') or (Row[2] = '') or (Row[3] = '') then
    raise EConvertError.Create('Unexpected missing JPL comet fields');
  Name := Trim(Row[0]);
  if (Row[11] <> 'ORB') or not Printable(Name) then
    raise EConvertError.Create('Unexpected comet data or source');
  Identifier := CometDesignation(Name, Row[1]);
  if Length(Identifier) <> 12 then
    raise EConvertError.Create('Comet designation exceeds import width: ' + Row[1]);
  CalendarDay(Row[3], Day, Fraction);
  CalendarDay(Row[2], EpochDay, Ignored);
  Result := Identifier + '  ' + FormatDateTime('yyyy mm dd', Day) +
    '.' + Format('%.4d', [Fraction]) + ' ' +
    SbdbFixed(Row[4], 9, 6) + ' ' + SbdbFixed(Row[5], 9, 6) + ' ' + SbdbFixed(Row[6], 9, 4) + ' ' +
    SbdbFixed(Row[7], 9, 4) + ' ' + SbdbFixed(Row[8], 9, 4) + '  ' + FormatDateTime('yyyymmdd', EpochDay) +
    '  ' + SbdbFixed(Row[9], 4, 1) + ' ' + SbdbFixed(Row[10], 4, 1, True) + '  ' + Copy(Name, 1, 36);
end;

{ The MPC packed number of a numbered asteroid: 00001, A0000, ~0000. }
function PackedNumber(const Number: string): string;
var
  N, Rest, I: Int64;
begin
  if not IsDigits(Number, 1, Length(Number)) or (Length(Number) > 9) then
    raise EConvertError.Create('Not an asteroid number: ' + Number);
  N := StrToInt64(Number);
  if (N < 1) then
    raise EConvertError.Create('Not an asteroid number: ' + Number);
  if N < 100000 then
    Result := Format('%.5d', [N])
  else if N < 620000 then
    Result := Base62[N div 10000 + 1] + Format('%.4d', [N mod 10000])
  else
  begin
    Rest := N - 620000;
    if Rest >= 62 * 62 * 62 * 62 then
      raise EConvertError.Create('Asteroid number out of range: ' + Number);
    Result := '';
    for I := 1 to 4 do
    begin
      Result := Base62[Rest mod 62 + 1] + Result;
      Rest := Rest div 62;
    end;
    Result := '~' + Result;
  end;
end;

{ The MPC packed date of a standard epoch (JD at 0h TT, ending .5). }
function PackedEpoch(const JulianDate: string): string;
var
  Day: TDateTime;
  Fraction: Integer;
  Y, M, D: Word;
begin
  CalendarDay(JulianDate, Day, Fraction);
  if Fraction <> 0 then
    raise EConvertError.Create('Epoch is not at 0h: ' + JulianDate);
  DecodeDate(Day, Y, M, D);
  if (Y < 1800) or (Y > 2099) then
    raise EConvertError.Create('Epoch out of range: ' + JulianDate);
  Result := Base62[Y div 100 + 1] + Format('%.2d', [Y mod 100]) + Base62[M + 1] + Base62[D + 1];
end;

{ The semimajor axis in MPCORB's 11 columns: 7 decimals, fewer for the few
  orbits past 999 AU (sednoids), which the loader reads all the same. }
function AxisField(const Text: string): string;
var
  Places: Integer;
begin
  for Places := 7 downto 3 do
  try
    Exit(SbdbFixed(Text, 11, Places));
  except
    on E: EConvertError do
      if Places = 3 then
        raise;
  end;
end;

function SbdbAsteroidLine(const Row: array of string): string;
var
  Readable, Name, Pdes: string;
  Open, Close: Integer;
  Axis, Motion: Double;
begin
  if Length(Row) <> Length(AsteroidFields) then
    raise EConvertError.Create('Unexpected asteroid row');
  Pdes := Row[1];
  // Pluto is drawn as a planet; its asteroid number would draw it twice.
  if Pdes = '134340' then
    raise EConvertError.Create('Pluto is drawn as a planet');
  if Row[12] <> 'ORB' then
    raise EConvertError.Create('Unexpected asteroid source');
  if (Row[3] = '') or (Row[9] = '') then
    raise EConvertError.Create('Unexpected missing JPL asteroid fields');
  Name := Trim(Row[2]);
  if Name = '' then
  begin
    // full_name is "  3708 (1974 FV1)" when the asteroid has no name.
    Open := Pos('(', Row[0]);
    Close := Pos(')', Row[0]);
    if (Open > 0) and (Close > Open) then
      Name := Copy(Row[0], Open + 1, Close - Open - 1);
  end;
  Readable := Copy('(' + Pdes + ') ' + Name, 1, 28);
  if not Printable(Readable) then
    raise EConvertError.Create('Unexpected asteroid name');
  Axis := StrToFloat(Row[9], DefaultFormatSettings);
  if Axis <= 0 then
    raise EConvertError.Create('Not an elliptical orbit');
  // Mean daily motion, which MPCORB carries; Gaussian constant in degrees.
  Motion := 0.9856076686 / (Axis * Sqrt(Axis));
  Result := Format('%-7s', [PackedNumber(Pdes)]) + ' ' + SbdbFixed(Row[10], 5, 2) + ' ' +
    SbdbFixed(Row[11], 5, 2) + ' ' + PackedEpoch(Row[3]) + ' ' + SbdbFixed(Row[4], 9, 5) + '  ' +
    SbdbFixed(Row[5], 9, 5) + '  ' + SbdbFixed(Row[6], 9, 5) + '  ' + SbdbFixed(Row[7], 9, 5) + '  ' +
    SbdbFixed(Row[8], 9, 7) + ' ' + SbdbFixed(FloatToStrF(Motion, ffFixed, 15, 8, DefaultFormatSettings), 11, 8) +
    ' ' + AxisField(Row[9]) + '    ' + Format('%-9s', ['JPL SBDB']);
  Result := Result + StringOfChar(' ', 166 - Length(Result)) + Readable;
end;

{ The rows of a saved response, each as strings in the order of Wanted. }
function ReadResponse(const JsonFile: string; const Wanted: array of string): TJSONArray;
var
  Text: TStringList;
  Document: TJSONData;
  Fields: TJSONArray;
  I: Integer;
begin
  Text := TStringList.Create;
  try
    Text.LoadFromFile(JsonFile);
    Document := GetJSON(Text.Text);
  finally
    Text.Free;
  end;
  try
    if not (Document is TJSONObject) or (TJSONObject(Document).Find('fields') = nil) or
      not (TJSONObject(Document).Find('fields') is TJSONArray) or
      not (TJSONObject(Document).Find('data') is TJSONArray) then
      raise EConvertError.Create('Not an SBDB query result');
    Fields := TJSONArray(TJSONObject(Document).Find('fields'));
    if Fields.Count <> Length(Wanted) then
      raise EConvertError.Create('Unexpected SBDB fields');
    for I := 0 to High(Wanted) do
      if Fields.Strings[I] <> Wanted[I] then
        raise EConvertError.Create('Unexpected SBDB fields');
    Result := TJSONArray(TJSONObject(Document).Extract('data'));
  finally
    Document.Free;
  end;
end;

function RowStrings(Row: TJSONData; Count: Integer): TStringArray;
var
  I: Integer;
begin
  if not (Row is TJSONArray) or (TJSONArray(Row).Count <> Count) then
    raise EConvertError.Create('Unexpected SBDB row');
  SetLength(Result, Count);
  for I := 0 to Count - 1 do
    if TJSONArray(Row).Items[I].JSONType = jtNull then
      Result[I] := ''
    else
      Result[I] := TJSONArray(Row).Items[I].AsString;
end;

function Convert(const JsonFile, OutFile: string; Comets: Boolean): TSbdbResult;
var
  Data: TJSONArray;
  Lines: TStringList;
  I: Integer;
begin
  Result.Written := 0;
  Result.Skipped := 0;
  if Comets then
    Data := ReadResponse(JsonFile, CometFields)
  else
    Data := ReadResponse(JsonFile, AsteroidFields);
  Lines := TStringList.Create;
  try
    Lines.LineBreak := #10;
    for I := 0 to Data.Count - 1 do
    begin
      if not Comets and (Result.Written >= SbdbAsteroidLimit) then
        Break;
      try
        if Comets then
          Lines.Add(SbdbCometLine(RowStrings(Data[I], Length(CometFields))))
        else
          Lines.Add(SbdbAsteroidLine(RowStrings(Data[I], Length(AsteroidFields))));
        Inc(Result.Written);
      except
        on E: EConvertError do
          Inc(Result.Skipped);
      end;
    end;
    if Result.Written = 0 then
      raise EConvertError.Create('No usable elements in the SBDB result');
    Lines.SaveToFile(OutFile);
  finally
    Lines.Free;
    Data.Free;
  end;
end;

function ConvertSbdbComets(const JsonFile, OutFile: string): TSbdbResult;
begin
  Result := Convert(JsonFile, OutFile, True);
end;

function ConvertSbdbAsteroids(const JsonFile, OutFile: string): TSbdbResult;
begin
  Result := Convert(JsonFile, OutFile, False);
end;

end.
