// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program horizons_spk;
{ Spacecraft SPK files written from a Horizons state table must read back
  through CALCEPH at the positions the table describes. The states here come
  from a synthetic two-body orbit, so the interpolated positions between
  table rows can be checked against the exact orbit. }
{$mode objfpc}{$H+}
uses Classes, SysUtils, Math, dynlibs, cu_horizons;
type
  TPV = array[0..5] of Double;
  TOpen = function(FileName: PChar): Pointer; cdecl;
  TCompute = function(Eph: Pointer; JD0, Time: Double; Target, Center, Units: LongInt;
    var PV: TPV): LongInt; cdecl;
  TRecord = function(Eph: Pointer; Index: LongInt; var Target, Center: LongInt;
    var First, Last: Double; var Frame: LongInt): LongInt; cdecl;
  TClose = procedure(Eph: Pointer); cdecl;
const
  Mu = 1.32712440018e11;
  Radius = 1.5e8;
  Incline = 0.4;
  JD0 = 2461406.5;
  Rows = 40;
  Target = -999;
var
  Checks: Integer = 0;
  Lib: TLibHandle;
  Open: TOpen; Compute: TCompute; GetRecord: TRecord; Close: TClose;
  Folder, Spk, Table: string;
  States: THorizonsStates;
  Eph: Pointer;
  PV: TPV;
  I, T, C, F: LongInt;
  First, Last, Worst, WorstV, Day: Double;
  Lines: TStringList;
  Bytes: TBytesStream;
  Settings: TFormatSettings;
  Raised: Boolean;

procedure Check(Value: Boolean; const What: string);
begin
  if not Value then
  begin
    WriteLn('FAILED: ', What);
    Halt(1);
  end;
  Inc(Checks);
end;

// The exact state on the synthetic orbit, Day days after JD0.
procedure Orbit(Day: Double; out S: TPV);
var Rate, A: Double;
begin
  Rate := Sqrt(Mu / Power(Radius, 3));
  A := Rate * Day * 86400;
  S[0] := Radius * Cos(A);
  S[1] := Radius * Sin(A) * Cos(Incline);
  S[2] := Radius * Sin(A) * Sin(Incline);
  S[3] := -Radius * Rate * Sin(A);
  S[4] := Radius * Rate * Cos(A) * Cos(Incline);
  S[5] := Radius * Rate * Cos(A) * Sin(Incline);
end;

function TableText(Count: Integer; Swap: Boolean): string;
var R, J: Integer; S: TPV; Line: string; Day: Double;
begin
  Lines.Clear;
  Lines.Add('*** synthetic table ***');
  Lines.Add('$$SOE');
  for R := 0 to Count - 1 do
  begin
    Day := R;
    if Swap and (R = 3) then Day := 2;
    Orbit(Day, S);
    Line := Format('%.9f, A.D. synthetic,', [JD0 + Day], Settings);
    for J := 0 to 5 do
      Line := Line + Format(' %.15E,', [S[J]], Settings);
    Lines.Add(Line);
  end;
  Lines.Add('$$EOE');
  Lines.Add('*** end ***');
  Result := Lines.Text;
end;

function Refused(const Text: string): Boolean;
begin
  Result := False;
  try
    ParseHorizonsVectors(Text);
  except
    on EConvertError do Result := True;
  end;
end;

begin
  Settings := DefaultFormatSettings;
  Settings.DecimalSeparator := '.';
  Folder := IncludeTrailingPathDelimiter(ParamStr(2));
  ForceDirectories(Folder);
  Spk := Folder + 'synthetic.bsp';
  Lines := TStringList.Create;
  try
    // The request names a fixed table layout and quotes only safe values.
    Table := HorizonsVectorsURL('-170', EncodeDate(2027, 1, 1), EncodeDate(2027, 3, 1), '6h');
    Check(Pos('https://ssd.jpl.nasa.gov/api/horizons.api?format=json&EPHEM_TYPE=VECTORS', Table) = 1,
      'request uses the Horizons API');
    Check((Pos('&COMMAND=%27-170%27', Table) > 0) and (Pos('&CENTER=%27500@10%27', Table) > 0) and
      (Pos('&STEP_SIZE=%276h%27', Table) > 0) and (Pos('VEC_TABLE=2', Table) > 0) and
      (Pos('OUT_UNITS=KM-S', Table) > 0) and (Pos('TIME_TYPE=TDB', Table) > 0),
      'request asks for heliocentric TDB states in km and km/s');
    Raised := False;
    try HorizonsVectorsURL('-170'';X', Now, Now, '1d'); except on EConvertError do Raised := True; end;
    Check(Raised, 'an object name that could change the request is refused');

    Raised := False;
    try HorizonsResultText('{"error":"No ephemeris for target"}'); except
      on E: EConvertError do Raised := Pos('No ephemeris for target', E.Message) > 0; end;
    Check(Raised, 'a Horizons error is reported');
    Check(HorizonsResultText('{"result":"x","signature":{}}') = 'x', 'a Horizons result is read');

    Check(HorizonsCoverageLimit('No ephemeris for target "SOHO (spacecraft)" after A.D. 2027-FEB-01 23:51:09.1848 TDB',
      First, Raised) and Raised and (First = EncodeDate(2027, 2, 1)), 'an ephemeris that ends early gives its last day');
    Check(HorizonsCoverageLimit('No ephemeris for target "X" prior to A.D. 2026-DEC-31 00:00:00.0000 TDB',
      First, Raised) and not Raised and (First = EncodeDate(2026, 12, 31)), 'an ephemeris that starts late gives its first day');
    Check(not HorizonsCoverageLimit('No such object', First, Raised) and
      not HorizonsCoverageLimit('No ephemeris for target "X" after A.D. 2027-FOO-01', First, Raised),
      'other errors are not taken for a coverage limit');
    States := ParseHorizonsVectors(TableText(Rows, False));
    Check(Length(States) = Rows, 'every table row is read');
    Check(SameValue(States[0].ET, (JD0 - 2451545) * 86400, 1e-6) and
      SameValue(States[1].ET - States[0].ET, 86400, 1e-6), 'epochs are seconds past J2000');
    Orbit(0, PV);
    Check(SameValue(States[0].S[0], PV[0], 1e-3) and SameValue(States[0].S[5], PV[5], 1e-12),
      'positions and velocities are read');
    Check(Refused('no table here'), 'a page without a table is refused');
    Check(Refused(TableText(5, False)), 'too few states are refused');
    Check(Refused(TableText(Rows, True)), 'states out of time order are refused');
    Check(Refused(StringReplace(TableText(Rows, False), ' A.D. synthetic,', ' A.D. synthetic, 9,',
      [])), 'a line with extra values is refused');

    Raised := False;
    try WriteSpkHermite(Spk, Target, SpkSunCenter, 'X', States, 7); except on EConvertError do Raised := True; end;
    Check(Raised, 'an odd Hermite window is refused');

    WriteSpkHermite(Spk, Target, SpkSunCenter, 'SYNTHETIC', States);
    Bytes := TBytesStream.Create;
    try
      Bytes.LoadFromFile(Spk);
      Check(Bytes.Size mod 1024 = 0, 'file is whole DAF records');
      Check((Copy(TEncoding.ASCII.GetString(Bytes.Bytes, 0, 8), 1, 8) = 'DAF/SPK ') and
        (TEncoding.ASCII.GetString(Bytes.Bytes, 88, 8) = 'LTL-IEEE') and
        (Bytes.Bytes[699] = Ord('F')) and (Bytes.Bytes[726] = Ord('P')),
        'file record names the SPK format, byte order and FTP check');
    finally
      Bytes.Free;
    end;

    Lib := LoadLibrary(ParamStr(1));
    Check(Lib <> 0, 'CALCEPH library loads');
    Open := TOpen(GetProcAddress(Lib, 'calceph_open'));
    Compute := TCompute(GetProcAddress(Lib, 'calceph_compute_unit'));
    GetRecord := TRecord(GetProcAddress(Lib, 'calceph_getpositionrecordindex'));
    Close := TClose(GetProcAddress(Lib, 'calceph_close'));
    Eph := Open(PChar(Spk));
    Check(Eph <> nil, 'CALCEPH opens the written file');
    T := 0; C := 0; F := 0;
    Check(GetRecord(Eph, 1, T, C, First, Last, F) <> 0, 'CALCEPH lists the segment');
    Check((T = Target) and (C = SpkSunCenter) and (F = SpkJ2000Frame), 'segment names target, Sun and J2000');
    Check(SameValue(First, JD0, 1e-9) and SameValue(Last, JD0 + Rows - 1, 1e-9), 'segment spans the table');
    Worst := 0; WorstV := 0;
    for I := 0 to (Rows - 1) * 4 - 1 do
    begin
      Day := I * 0.25 + 0.137;
      Check(Compute(Eph, JD0, Day, Target, SpkSunCenter, 2 + 8 + 32, PV) <> 0, 'CALCEPH computes a state');
      Orbit(Day, States[0].S);
      Worst := Max(Worst, Sqrt(Sqr(PV[0] - States[0].S[0]) + Sqr(PV[1] - States[0].S[1]) +
        Sqr(PV[2] - States[0].S[2])));
      WorstV := Max(WorstV, Sqrt(Sqr(PV[3] - States[0].S[3]) + Sqr(PV[4] - States[0].S[4]) +
        Sqr(PV[5] - States[0].S[5])));
    end;
    Close(Eph);
    WriteLn(Format('worst between rows: %.3g m, %.3g mm/s', [Worst * 1000, WorstV * 1e6]));
    Check(Worst < 0.001, 'positions between rows within 1 m');
    Check(WorstV < 1e-6, 'velocities between rows within 1 mm/s');
  finally
    Lines.Free;
  end;
  WriteLn('PASS: ', Checks, ' Horizons spacecraft SPK checks');
end.
