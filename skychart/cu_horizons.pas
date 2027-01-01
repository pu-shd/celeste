// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_horizons;
{ Spacecraft positions from JPL Horizons state vector tables.

  Horizons makes SPK files for comets and asteroids only. For a spacecraft it
  gives a table of states instead, so Celeste writes that table to a small SPK
  file (type 13, Hermite interpolation) and draws it through the same CALCEPH
  path as the other SPK bodies. }
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils;
type
  THorizonsState = record
    // Seconds past J2000 TDB, then position (km) and velocity (km/s).
    ET: Double;
    S: array[0..5] of Double;
  end;
  THorizonsStates = array of THorizonsState;
  // The kinds of Horizons body the chart can add.
  THorizonsKind = (hkSpacecraft, hkAsteroid, hkComet);
  THorizonsBody = record
    Id: Integer;          // NAIF (SPK) identifier
    Kind: THorizonsKind;
    Designation: string;  // primary designation; a comet is asked for by it
    Name: string;
  end;
  THorizonsBodies = array of THorizonsBody;
const
  HorizonsAPI = 'https://ssd.jpl.nasa.gov/api/horizons.api';
  HorizonsLookupAPI = 'https://ssd.jpl.nasa.gov/api/horizons_lookup.api';
  // NAIF identifiers: the Sun as center, and the J2000 (ICRF) frame.
  SpkSunCenter = 10;
  SpkJ2000Frame = 1;
  SpkHermiteType = 13;
  SpkMinimumStates = 8;

function HorizonsVectorsURL(const Command: string; Start, Stop: TDateTime;
  const Step: string): string;
// The result text of a Horizons JSON answer; raises with Horizons' message.
function HorizonsResultText(const Json: string): string;
// The states between $$SOE and $$EOE of a CSV vector table (VEC_TABLE=2).
function ParseHorizonsVectors(const Text: string): THorizonsStates;
{ True when Message is Horizons saying its ephemeris for the object ends
  ("after A.D. 2027-FEB-01 ...") or starts ("prior to A.D. ...") inside the
  requested span; Limit is that day, and After tells which end. }
function HorizonsCoverageLimit(const Message: string; out Limit: TDateTime;
  out After: Boolean): Boolean;
procedure WriteSpkHermite(const FileName: string; Target, Center: Integer;
  const SegmentName: string; const States: THorizonsStates; WindowSize: Integer = 8);
{ The COMMAND that asks Horizons for Body: a spacecraft by its number, an
  asteroid by its record number, and a comet by its designation at the
  apparition closest to now, without fragments. }
function HorizonsCommand(const Body: THorizonsBody): string;
// A Horizons lookup of spacecraft, asteroids and comets whose names match.
function HorizonsLookupURL(const Query: string): string;
{ The spacecraft, asteroids and comets of a lookup answer, in its order;
  planets, moons and other bodies are left out. Raises on a bad answer. }
function ParseHorizonsLookup(const Json: string): THorizonsBodies;
{ The span (seconds past J2000 TDB) of the first segment of an SPK file;
  False when the file is not one. }
function ReadSpkCoverage(const FileName: string; out StartET, StopET: Double): Boolean;
// A time past J2000 TDB as a date, to the second (TDB is taken as UTC).
function SpkDate(ET: Double): TDateTime;

implementation
uses fpjson, jsonparser, StrUtils;
const
  J2000 = 2451545;
  DafRecord = 1024;
  DafFtp = 'FTPSTR:'#13':'#10':'#13#10':'#13#0':'#$81':'#$10#$CE':ENDFTP';

// Percent-encodes all but letters, digits, '-' and '.'.
function Encoded(const S: string): string;
var I: Integer;
begin
  Result := '';
  for I := 1 to Length(S) do
    if S[I] in ['0'..'9', 'A'..'Z', 'a'..'z', '-', '.'] then
      Result := Result + S[I]
    else
      Result := Result + '%' + IntToHex(Ord(S[I]), 2);
end;

function HorizonsVectorsURL(const Command: string; Start, Stop: TDateTime;
  const Step: string): string;
  function Quoted(const S: string): string;
  begin
    Result := '%27' + S + '%27';
  end;
var I: Integer;
begin
  // Only characters a number, record or designation needs, all encoded.
  for I := 1 to Length(Command) do
    if not (Command[I] in ['0'..'9', 'A'..'Z', 'a'..'z', '-', '+', '.', '=', ';', '/', ' ']) then
      raise EConvertError.Create('Unsupported Horizons object: ' + Command);
  for I := 1 to Length(Step) do
    if not (Step[I] in ['0'..'9', 'a'..'z']) then
      raise EConvertError.Create('Unsupported Horizons step: ' + Step);
  Result := HorizonsAPI + '?format=json&EPHEM_TYPE=VECTORS&OBJ_DATA=NO&MAKE_EPHEM=YES' +
    '&COMMAND=' + Quoted(Encoded(Command)) + '&CENTER=' + Quoted('500@10') +
    '&REF_PLANE=FRAME&REF_SYSTEM=ICRF&VEC_TABLE=2&VEC_CORR=NONE&OUT_UNITS=KM-S' +
    '&CSV_FORMAT=YES&VEC_LABELS=NO&TIME_TYPE=TDB' +
    '&START_TIME=' + Quoted(FormatDateTime('yyyy"-"mm"-"dd', Start)) +
    '&STOP_TIME=' + Quoted(FormatDateTime('yyyy"-"mm"-"dd', Stop)) +
    '&STEP_SIZE=' + Quoted(Step);
end;

function HorizonsCommand(const Body: THorizonsBody): string;
begin
  case Body.Kind of
    hkSpacecraft: Result := IntToStr(Body.Id);
    hkAsteroid: Result := 'DES=' + IntToStr(Body.Id) + ';';
  else
    Result := 'DES=' + Body.Designation + ';CAP;NOFRAG;';
  end;
end;

function HorizonsLookupURL(const Query: string): string;
var Text: string;
begin
  Text := Trim(Query);
  if (Text = '') or (Length(Text) > 60) then
    raise EConvertError.Create('Search for 1 to 60 characters');
  Result := HorizonsLookupAPI + '?sstr=' + Encoded(Text);
end;

function ParseHorizonsLookup(const Json: string): THorizonsBodies;
var
  Data, Item, Field: TJSONData;
  List: TJSONArray;
  I, N, Id: Integer;
  Kind: string;
  Body: THorizonsBody;
begin
  Result := nil;
  Data := GetJSON(Json);
  try
    if not (Data is TJSONObject) then
      raise EConvertError.Create('Horizons answer is not an object');
    Item := TJSONObject(Data).Find('error');
    if Item <> nil then
      raise EConvertError.Create('Horizons: ' + Trim(Item.AsString));
    Item := TJSONObject(Data).Find('result');
    // No match comes without a result list.
    if Item = nil then
      Exit;
    if not (Item is TJSONArray) then
      raise EConvertError.Create('Horizons lookup has no result list');
    List := TJSONArray(Item);
    N := 0;
    SetLength(Result, List.Count);
    for I := 0 to List.Count - 1 do
    begin
      if not (List[I] is TJSONObject) then
        Continue;
      Field := TJSONObject(List[I]).Find('type');
      if (Field = nil) or (Field.JSONType <> jtString) then
        Continue;
      Kind := Field.AsString;
      if Kind = 'spacecraft' then
        Body.Kind := hkSpacecraft
      else if AnsiStartsText('asteroid', Kind) then
        Body.Kind := hkAsteroid
      else if AnsiStartsText('comet', Kind) then
        Body.Kind := hkComet
      else
        Continue;
      Field := TJSONObject(List[I]).Find('spkid');
      if (Field = nil) or (Field.JSONType <> jtString) or
        not TryStrToInt(Field.AsString, Id) or (Id = 0) then
        Continue;
      // Spacecraft numbers are negative, small bodies' positive.
      if (Body.Kind = hkSpacecraft) <> (Id < 0) then
        Continue;
      Body.Id := Id;
      Field := TJSONObject(List[I]).Find('pdes');
      if (Field <> nil) and (Field.JSONType = jtString) then
        Body.Designation := Trim(Field.AsString)
      else
        Body.Designation := '';
      Field := TJSONObject(List[I]).Find('name');
      if (Field <> nil) and (Field.JSONType = jtString) then
        Body.Name := Trim(Field.AsString)
      else
        Body.Name := '';
      if AnsiEndsText(' (spacecraft)', Body.Name) then
        SetLength(Body.Name, Length(Body.Name) - Length(' (spacecraft)'));
      if Body.Name = '' then
        Body.Name := Body.Designation;
      // A comet is asked for by its designation, so it needs a safe one.
      if (Body.Kind = hkComet) and ((Body.Designation = '') or
        (Length(Body.Designation) > 30)) then
        Continue;
      if Body.Kind = hkComet then
      try
        HorizonsVectorsURL(HorizonsCommand(Body), 0, 0, '1d');
      except
        on EConvertError do
          Continue;
      end;
      if Body.Name = '' then
        Continue;
      Result[N] := Body;
      Inc(N);
    end;
    SetLength(Result, N);
  finally
    Data.Free;
  end;
end;

function ReadSpkCoverage(const FileName: string; out StartET, StopET: Double): Boolean;
var
  Stream: TFileStream;
  Head: array[0..DafRecord - 1] of Byte;
  ND, NI, Forward: LongInt;
  Count: Double;

  function Text(Offset, Len: Integer): string;
  begin
    SetString(Result, PChar(@Head[Offset]), Len);
  end;
begin
  Result := False;
  StartET := 0;
  StopET := 0;
  if not FileExists(FileName) then
    Exit;
  try
    Stream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
    try
      if Stream.Read(Head, DafRecord) <> DafRecord then
        Exit;
      if (Text(0, 7) <> 'DAF/SPK') or (Text(88, 8) <> 'LTL-IEEE') then
        Exit;
      Move(Head[8], ND, 4);
      Move(Head[12], NI, 4);
      Move(Head[76], Forward, 4);
      ND := LEtoN(ND);
      NI := LEtoN(NI);
      Forward := LEtoN(Forward);
      if (ND <> 2) or (NI <> 6) or (Forward < 2) or
        (Int64(Forward) * DafRecord > Stream.Size) then
        Exit;
      Stream.Position := Int64(Forward - 1) * DafRecord;
      if Stream.Read(Head, DafRecord) <> DafRecord then
        Exit;
      Move(Head[16], Count, 8);
      if Count < 1 then
        Exit;
      Move(Head[24], StartET, 8);
      Move(Head[32], StopET, 8);
      Result := StopET > StartET;
    finally
      Stream.Free;
    end;
  except
    on EStreamError do
      Result := False;
  end;
end;

function SpkDate(ET: Double): TDateTime;
begin
  // J2000 is 2000-01-01 12:00 TDB.
  Result := EncodeDate(2000, 1, 1) + 0.5 + ET / 86400;
end;

function HorizonsResultText(const Json: string): string;
var Data: TJSONData; Item: TJSONData;
begin
  Data := GetJSON(Json);
  try
    if not (Data is TJSONObject) then
      raise EConvertError.Create('Horizons answer is not an object');
    Item := TJSONObject(Data).Find('error');
    if Item <> nil then
      raise EConvertError.Create('Horizons: ' + Trim(Item.AsString));
    Item := TJSONObject(Data).Find('result');
    if (Item = nil) or (Item.JSONType <> jtString) then
      raise EConvertError.Create('Horizons answer has no result');
    Result := Item.AsString;
  finally
    Data.Free;
  end;
end;

// Seconds past J2000 from a JD string, keeping the whole days exact.
function EpochSeconds(const Field: string): Double;
var Dot: Integer; Days: Int64; Fraction: Double;
    Settings: TFormatSettings;
begin
  Settings := DefaultFormatSettings;
  Settings.DecimalSeparator := '.';
  Dot := Pos('.', Field);
  if Dot = 0 then
  begin
    Days := StrToInt64(Field);
    Fraction := 0;
  end
  else
  begin
    Days := StrToInt64(Copy(Field, 1, Dot - 1));
    Fraction := StrToFloat('0' + Copy(Field, Dot, MaxInt), Settings);
  end;
  Result := (Days - J2000) * 86400.0 + Fraction * 86400.0;
end;

function ParseHorizonsVectors(const Text: string): THorizonsStates;
var Lines, Fields: TStringList; I, J, Count, First, Last: Integer;
    Settings: TFormatSettings; Line: string;
begin
  Result := nil;
  Settings := DefaultFormatSettings;
  Settings.DecimalSeparator := '.';
  Lines := TStringList.Create;
  Fields := TStringList.Create;
  try
    Lines.Text := Text;
    First := -1; Last := -1;
    for I := 0 to Lines.Count - 1 do
      if Trim(Lines[I]) = '$$SOE' then First := I
      else if (Trim(Lines[I]) = '$$EOE') and (First >= 0) then
      begin
        Last := I;
        Break;
      end;
    if (First < 0) or (Last < 0) then
      raise EConvertError.Create('No state table in the Horizons answer');
    SetLength(Result, Last - First - 1);
    Count := 0;
    Fields.StrictDelimiter := True;
    Fields.Delimiter := ',';
    for I := First + 1 to Last - 1 do
    begin
      Line := Trim(Lines[I]);
      if Line = '' then Continue;
      Fields.DelimitedText := Line;
      // JD, calendar date, six numbers and the trailing empty field.
      if (Fields.Count < 8) or ((Fields.Count > 8) and (Trim(Fields[8]) <> '')) then
        raise EConvertError.Create('Unexpected Horizons state line: ' + Line);
      Result[Count].ET := EpochSeconds(Trim(Fields[0]));
      for J := 0 to 5 do
        Result[Count].S[J] := StrToFloat(Trim(Fields[J + 2]), Settings);
      if (Count > 0) and (Result[Count].ET <= Result[Count - 1].ET) then
        raise EConvertError.Create('Horizons states are not in time order');
      Inc(Count);
    end;
    SetLength(Result, Count);
    if Count < SpkMinimumStates then
      raise EConvertError.Create(Format('Only %d Horizons states', [Count]));
  finally
    Fields.Free;
    Lines.Free;
  end;
end;

function HorizonsCoverageLimit(const Message: string; out Limit: TDateTime;
  out After: Boolean): Boolean;
const Months = 'JANFEBMARAPRMAYJUNJULAUGSEPOCTNOVDEC';
var At, Month, Year, Day: Integer; Text: string;
begin
  Result := False;
  Limit := 0;
  After := Pos('" after A.D. ', Message) > 0;
  if not After and (Pos('" prior to A.D. ', Message) = 0) then Exit;
  if Pos('No ephemeris for target "', Message) = 0 then Exit;
  At := Pos('A.D. ', Message) + 5;
  Text := Copy(Message, At, 11);
  // yyyy-MON-dd
  if (Length(Text) <> 11) or (Text[5] <> '-') or (Text[9] <> '-') then Exit;
  Month := Pos(Copy(Text, 6, 3), Months);
  if (Month = 0) or ((Month - 1) mod 3 <> 0) then Exit;
  if not TryStrToInt(Copy(Text, 1, 4), Year) or not TryStrToInt(Copy(Text, 10, 2), Day) then Exit;
  Result := TryEncodeDate(Year, (Month - 1) div 3 + 1, Day, Limit);
end;

procedure WriteSpkHermite(const FileName: string; Target, Center: Integer;
  const SegmentName: string; const States: THorizonsStates; WindowSize: Integer);
var
  Stream: TFileStream;
  Rec: array[0..DafRecord - 1] of Byte;
  Data: array of Double;
  N, I, J, K, Directory, Words, BeginAddress, EndAddress: Integer;
  Name: string;

  procedure PutInt(Offset, Value: Integer);
  var V: LongInt;
  begin
    V := NtoLE(LongInt(Value));
    Move(V, Rec[Offset], 4);
  end;
  procedure PutDouble(Offset: Integer; Value: Double);
  begin
    Move(Value, Rec[Offset], 8);
  end;
  procedure PutText(Offset: Integer; const S: string);
  begin
    if S <> '' then
      Move(S[1], Rec[Offset], Length(S));
  end;
begin
  {$ifdef ENDIAN_BIG}
  raise Exception.Create('SPK files are written little-endian only');
  {$endif}
  N := Length(States);
  if N < SpkMinimumStates then
    raise EConvertError.Create('Too few states for an SPK segment');
  if Odd(WindowSize) or (WindowSize < 2) or (WindowSize > N) then
    raise EConvertError.Create('Hermite window must be even and within the states');
  for I := 1 to N - 1 do
    if States[I].ET <= States[I - 1].ET then
      raise EConvertError.Create('SPK states are not in time order');
  // Type 13: states, epochs, every 100th epoch, window size - 1, count.
  Directory := (N - 1) div 100;
  Words := 6 * N + N + Directory + 2;
  SetLength(Data, Words);
  K := 0;
  for I := 0 to N - 1 do
    for J := 0 to 5 do
    begin
      Data[K] := States[I].S[J];
      Inc(K);
    end;
  for I := 0 to N - 1 do
  begin
    Data[K] := States[I].ET;
    Inc(K);
  end;
  for I := 1 to Directory do
  begin
    Data[K] := States[I * 100 - 1].ET;
    Inc(K);
  end;
  Data[K] := WindowSize - 1;
  Data[K + 1] := N;
  // Record 1 holds the file record, 2 the summary, 3 the name; data from 4.
  BeginAddress := 3 * (DafRecord div 8) + 1;
  EndAddress := BeginAddress + Words - 1;
  Name := Copy(SegmentName, 1, 40);
  Stream := TFileStream.Create(FileName, fmCreate);
  try
    FillChar(Rec, SizeOf(Rec), 0);
    PutText(0, 'DAF/SPK ');
    PutInt(8, 2);
    PutInt(12, 6);
    PutText(16, PadRight(Copy('JPL Horizons states for ' + Name, 1, 60), 60));
    PutInt(76, 2);
    PutInt(80, 2);
    PutInt(84, EndAddress + 1);
    PutText(88, 'LTL-IEEE');
    PutText(699, DafFtp);
    Stream.WriteBuffer(Rec, SizeOf(Rec));

    FillChar(Rec, SizeOf(Rec), 0);
    PutDouble(0, 0);
    PutDouble(8, 0);
    PutDouble(16, 1);
    PutDouble(24, States[0].ET);
    PutDouble(32, States[N - 1].ET);
    PutInt(40, Target);
    PutInt(44, Center);
    PutInt(48, SpkJ2000Frame);
    PutInt(52, SpkHermiteType);
    PutInt(56, BeginAddress);
    PutInt(60, EndAddress);
    Stream.WriteBuffer(Rec, SizeOf(Rec));

    FillChar(Rec, SizeOf(Rec), Ord(' '));
    PutText(0, Name);
    Stream.WriteBuffer(Rec, SizeOf(Rec));

    Stream.WriteBuffer(Data[0], Words * 8);
    FillChar(Rec, SizeOf(Rec), 0);
    I := (Words * 8) mod DafRecord;
    if I > 0 then
      Stream.WriteBuffer(Rec, DafRecord - I);
  finally
    Stream.Free;
  end;
end;

end.
