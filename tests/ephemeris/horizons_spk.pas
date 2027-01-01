// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program horizons_spk;
{ Spacecraft SPK files written from a Horizons state table must read back
  through CALCEPH at the positions the table describes. The states here come
  from a synthetic two-body orbit, so the interpolated positions between
  table rows can be checked against the exact orbit. }
{$mode objfpc}{$H+}
uses Classes, SysUtils, DateUtils, Math, dynlibs, cu_horizons, cu_spacecraft, cu_data_status;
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
  Body: THorizonsBody;
  Found, Added: THorizonsBodies;
  Tracked: TTrackedBodies;
  TrackedOne: TTrackedBody;
  StartET, StopET: Double;
  Note: string;
  SourceUrl: string;
  SourceWhen: TDateTime;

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

    // The span of the written file, read back for the details' data age.
    Check(ReadSpkCoverage(Spk, StartET, StopET) and SameValue(StartET, States[0].ET, 1e-6) and
      SameValue(StopET, States[Rows - 1].ET, 1e-6), 'the file''s span is read back');
    Check(SameValue(SpkDate(StartET), EncodeDate(2027, 1, 1), 1e-9), 'a span start is a date');
    Check(not ReadSpkCoverage(Folder + 'missing.bsp', StartET, StopET) and
      not ReadSpkCoverage(ParamStr(0), StartET, StopET), 'other files have no span');

    // Each kind is asked for as Horizons takes it, with every value encoded.
    Body.Id := -31; Body.Kind := hkSpacecraft; Body.Designation := '1977-084A'; Body.Name := 'Voyager 1';
    Check(HorizonsCommand(Body) = '-31', 'a spacecraft is asked for by its number');
    Body.Id := 20000433; Body.Kind := hkAsteroid; Body.Designation := 'A898 PA'; Body.Name := '433 Eros';
    Check(HorizonsCommand(Body) = 'DES=20000433;', 'an asteroid is asked for by its record');
    Check(Pos('&COMMAND=%27DES%3D20000433%3B%27', HorizonsVectorsURL(HorizonsCommand(Body),
      Now, Now, '6h')) > 0, 'the record request is encoded');
    Body.Id := 1003816; Body.Kind := hkComet; Body.Designation := 'C/2023 A3'; Body.Name := 'Tsuchinshan-ATLAS';
    Check(HorizonsCommand(Body) = 'DES=C/2023 A3;CAP;NOFRAG;', 'a comet is asked for at its closest apparition');
    Check(Pos('&COMMAND=%27DES%3DC%2F2023%20A3%3BCAP%3BNOFRAG%3B%27', HorizonsVectorsURL(
      HorizonsCommand(Body), Now, Now, '6h')) > 0, 'the comet request is encoded');
    Body.Designation := 'X''&Y';
    Raised := False;
    try HorizonsVectorsURL(HorizonsCommand(Body), Now, Now, '6h'); except on EConvertError do Raised := True; end;
    Check(Raised, 'a designation that could change the request is refused');
    Check(HorizonsLookupURL(' Voyager 1 ') = 'https://ssd.jpl.nasa.gov/api/horizons_lookup.api?sstr=Voyager%201',
      'a search is trimmed and encoded');
    Raised := False;
    try HorizonsLookupURL('   '); except on EConvertError do Raised := True; end;
    Check(Raised, 'an empty search is refused');

    // A lookup keeps spacecraft, asteroids and comets, in Horizons' order.
    Found := ParseHorizonsLookup('{"count":6,"result":[' +
      '{"name":"Voyager 1 (spacecraft)","spkid":"-31","alias":[],"pdes":"1977-084A","type":"spacecraft"},' +
      '{"name":"433 Eros","spkid":"20000433","pdes":"A898 PA","type":"asteroid (integrated barycenter)"},' +
      '{"name":"Tsuchinshan-ATLAS (C/2023 A3)","spkid":"1003816","pdes":"C/2023 A3","type":"comet (integrated barycenter)"},' +
      '{"name":"Phobos","spkid":"401","pdes":null,"type":"moon"},' +
      '{"name":"Odd","spkid":"31","pdes":"X","type":"spacecraft"},' +
      '{"name":"Bad comet","spkid":"1000001","pdes":"1P'';X","type":"comet"}]}');
    Check(Length(Found) = 3, 'planets, moons and unsafe entries are left out');
    Check((Found[0].Id = -31) and (Found[0].Kind = hkSpacecraft) and (Found[0].Name = 'Voyager 1'),
      'a spacecraft is read without its suffix');
    Check((Found[1].Id = 20000433) and (Found[1].Kind = hkAsteroid) and (Found[1].Designation = 'A898 PA'),
      'an asteroid is read');
    Check((Found[2].Kind = hkComet) and (Found[2].Designation = 'C/2023 A3'), 'a comet is read');
    Check(Length(ParseHorizonsLookup('{"count":0,"signature":{}}')) = 0, 'no match is an empty list');
    Raised := False;
    try ParseHorizonsLookup('{"error":"server busy"}'); except
      on E: EConvertError do Raised := Pos('server busy', E.Message) > 0; end;
    Check(Raised, 'a lookup error is reported');

    // A comet's '/' becomes a division slash in its file name and back.
    Check(BodyFile('Tsuchinshan-ATLAS (C/2023 A3)') = 'Tsuchinshan-ATLAS (C'#$E2#$88#$95'2023 A3).bsp',
      'a file name holds no slash');
    Check(BodyLabel(ChangeFileExt(BodyFile('C/2023 A3'), '')) = 'C/2023 A3', 'the label comes back');
    Check(SpacecraftFile(Spacecraft[0]) = 'JWST.bsp', 'curated files keep their names');

    // The added bodies survive a save, and damaged lines are left out.
    Added := nil;
    SetLength(Added, 2);
    Added[0] := Found[1];
    Added[1] := Found[2];
    SaveAddedBodies(Folder, Added);
    Lines.LoadFromFile(Folder + AddedBodiesFile);
    Lines.Add('not a body');
    Lines.Add('-5'#9'a'#9'X'#9'Wrong sign');
    Lines.Add('7'#9'c'#9'1P'';X'#9'Unsafe');
    Lines.Add('-31'#9's'#9#9'Voyager 1');
    Lines.SaveToFile(Folder + AddedBodiesFile);
    Added := LoadAddedBodies(Folder);
    Check(Length(Added) = 3, 'damaged lines are left out');
    Check((Added[0].Name = '433 Eros') and (Added[1].Designation = 'C/2023 A3') and
      (Added[2].Id = -31), 'added bodies are read back');
    Tracked := TrackedBodies(Folder);
    Check(Length(Tracked) = Length(Spacecraft) + 2, 'a curated spacecraft added again is listed once');
    Check(Tracked[High(Tracked)].Added and (Tracked[High(Tracked)].Step = AddedStep) and
      not Tracked[0].Added and (Tracked[0].Mission <> ''), 'added bodies follow the curated ones');

    // The details say where a body's data came from and the dates it covers.
    Check(TrackedBodyNote(Folder, '433 Eros') = '', 'no note before the file is written');
    WriteSpkHermite(Folder + BodyFile('433 Eros'), 20000433, SpkSunCenter, '433 Eros', States);
    Note := TrackedBodyNote(Folder, '433 Eros');
    Check((Pos('JPL Horizons, fetched ' + FormatDateTime('mmm d, yyyy', Date), Note) = 1) and
      (Pos('positions Jan 1, 2027 to Feb 9, 2027', Note) > 0), 'the note gives the fetch date and span');
    Check(FindTrackedBody(Folder, 'JWST', TrackedOne) and (TrackedOne.Body.Id = -170) and
      not FindTrackedBody(Folder, 'Nothing', TrackedOne), 'bodies are found by label');
    Check(TrackedBodyNote(Folder, 'Nothing') = '', 'other SPK bodies have no note');

    // Data > Data Status: where each kind of data came from, and the span
    // its file covers, read from the file rather than guessed.
    Check((HostOf('https://user@WWW.ap-i.net:443/cdc/x.dat') = 'www.ap-i.net') and
      (HostOf('') = '') and (HostOf('finals.data and leap-seconds.list') =
      'finals.data and leap-seconds.list'), 'a source shows as its host');
    DataStatusDir := '';
    RecordDataSource('comet elements', 'https://example.org/c.dat', Now);
    Check(not ReadDataSource('comet elements', SourceUrl, SourceWhen),
      'nothing is recorded before the profile folder is known');
    DataStatusDir := Folder;
    RecordDataSource('comet elements', 'https://example.org/c.dat', EncodeDate(2026, 12, 30));
    Check(ReadDataSource('comet elements', SourceUrl, SourceWhen) and
      (SourceUrl = 'https://example.org/c.dat') and (Trunc(SourceWhen) = EncodeDate(2026, 12, 30)) and
      not ReadDataSource('asteroid elements', SourceUrl, SourceWhen), 'a source is read back by kind');
    Lines.Clear;
    Lines.Add('#  leap seconds');
    Lines.Add('#@'#9'3960057600');
    Lines.Add('3692217600'#9'37'#9'# 1 Jan 2017');
    Lines.SaveToFile(Folder + 'leap-seconds.list');
    Check(SameDate(LeapSecondsExpiry(Folder + 'leap-seconds.list'), EncodeDate(2025, 6, 28)) and
      (LeapSecondsExpiry(Folder + 'missing.list') = 0), 'the leap-second list''s expiry is read');
    Lines.Clear;
    Lines.Add('261231 61405.00 I  0.123456 0.000010  0.234567 0.000010  I 0.0512345 0.0000100');
    Lines.Add('27 1 1 61406.00 P  0.123500 0.000100  0.234600 0.000100  P 0.0511000 0.0001000');
    Lines.Add('27 1 2');
    Lines.SaveToFile(Folder + 'finals.data');
    Check(SameDate(FinalsLastDay(Folder + 'finals.data'), EncodeDate(2027, 1, 1)),
      'Earth orientation data ends on its last full record');
    Lines.Clear;
    Lines.Add('2026.5 69.10 0.10');
    Lines.Add('2027.0'#9'69.20'#9'0.10');
    Lines.Add('');
    Lines.SaveToFile(Folder + 'deltat.txt');
    Check(SameValue(DeltaTLastYear(Folder + 'deltat.txt'), 2027.0) and
      (DeltaTLastYear(Folder + 'none.txt') = 0), 'Delta T ends on its last year');
    Lines.Clear;
    Lines.Add('old');
    Lines.SaveToFile(Folder + 'COMET-2026-11-01.DAT');
    FileSetDate(Folder + 'COMET-2026-11-01.DAT', DateTimeToFileDate(EncodeDate(2026, 11, 1)));
    Lines.SaveToFile(Folder + 'COMET-2026-12-30.DAT');
    FileSetDate(Folder + 'COMET-2026-12-30.DAT', DateTimeToFileDate(EncodeDate(2026, 12, 30)));
    Check((NewestFile(Folder, 'COMET-*.DAT;COMET-*.dat') = Folder + 'COMET-2026-12-30.DAT') and
      (NewestFile(Folder, 'MPCORB-*.DAT') = ''), 'the newest data file is found');
    Day := EncodeDate(2027, 1, 1) + 0.5;
    Check((AgeText(0, Day) = 'Never') and (AgeText(Day - 0.1, Day) = 'Today') and
      (AgeText(Day - 1, Day) = 'Yesterday') and (AgeText(Day - 3, Day) = '3 days ago') and
      (AgeText(EncodeDate(2026, 1, 5), Day) = 'Jan 5, 2026'), 'ages read as people say them');
    Check((StateText(dsCurrent) = 'Current') and (StateText(dsDue) = 'Update due') and
      (StateText(dsMissing) = 'Not downloaded'), 'each state has its words');
  finally
    Lines.Free;
  end;
  WriteLn('PASS: ', Checks, ' Horizons spacecraft SPK checks');
end.
