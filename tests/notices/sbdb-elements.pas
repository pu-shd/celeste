// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program SbdbElements;

{ Update > Comet elements and Asteroid elements fall back to the NASA/JPL
  Small-Body Database when their configured sources fail (the asteroid
  default is on www.ap-i.net, which has answered with a browser security
  check and with TLS errors). The fallback is only as good as its
  conversion, so these checks hold it to the formats Celeste loads:
  - comets: the same lines as the reviewed Python converter
    (tools/data_pipeline/comet_samples.py) for the whole pinned JPL
    snapshot, and its decimal rounding;
  - asteroids: MPCORB columns where cu_database.LoadAsteroidFile reads
    them, MPC packed numbers and epochs, and Pluto left to the planets.
  Arguments: the project root and an owned scratch directory. }

{$mode objfpc}{$H+}

uses
  Classes, SysUtils, Math, cu_sbdb;

var
  Root, Scratch: string;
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

function Raises(const Row: array of string; Comet: Boolean): Boolean;
begin
  Result := False;
  try
    if Comet then
      SbdbCometLine(Row)
    else
      SbdbAsteroidLine(Row);
  except
    on E: EConvertError do
      Result := True;
  end;
end;

function SortedLines(const Files: array of string): TStringList;
var
  I: Integer;
  Part: TStringList;
begin
  Result := TStringList.Create;
  Part := TStringList.Create;
  try
    for I := 0 to High(Files) do
    begin
      Part.LoadFromFile(Files[I]);
      Result.AddStrings(Part);
    end;
  finally
    Part.Free;
  end;
  Result.Sort;
end;

procedure CheckRounding;
begin
  // Half to even, as Decimal formatting rounds in comet_samples.number.
  Check(SbdbFixed('2.25', 4, 1) = ' 2.2', 'a tie rounds to the even digit below');
  Check(SbdbFixed('2.35', 4, 1) = ' 2.4', 'a tie rounds to the even digit above');
  Check(SbdbFixed('2.2500001', 4, 1) = ' 2.3', 'more than half rounds up');
  Check(SbdbFixed('-0.04', 4, 1) = '-0.0', 'a small negative keeps its sign');
  Check(SbdbFixed('.0796922951', 9, 7) = '0.0796923', 'no leading digit');
  Check(SbdbFixed('', 4, 1) = '    ', 'a missing value leaves the field blank');
  // K1 = 8.875 is a slope of 3.55, a tie the binary 3.55 would round down.
  Check(SbdbFixed('8.875', 4, 1, True) = ' 3.6', 'the comet slope is K1 times 0.4, as a decimal');
  try
    SbdbFixed('12345.6', 4, 1);
    Check(False, 'a value wider than its field is refused');
  except
    on E: EConvertError do
      Check(True, 'a value wider than its field is refused');
  end;
end;

procedure CheckComets;
var
  Converted: TSbdbResult;
  Pascal, Python: TStringList;
  OutFile, Bad: string;
  Text: TStringList;
begin
  // The whole pinned snapshot, against the reviewed Python output.
  OutFile := Scratch + '/comets.dat';
  Converted := ConvertSbdbComets(Root + '/data/sources/jpl-ssd/comet-orbits.json', OutFile);
  Check((Converted.Written = 2252) and (Converted.Skipped = 0), 'every pinned JPL comet converts');
  Pascal := SortedLines([OutFile]);
  Python := SortedLines([Root + '/tools/data/sample/Cometsample.dat',
    Root + '/tools/data/sample/historical_comet.txt']);
  try
    Check(Pascal.Count = Python.Count, 'as many comet lines as the Python converter');
    Check(Pascal.Text = Python.Text, 'the same comet lines as the Python converter');
  finally
    Pascal.Free;
    Python.Free;
  end;

  // Rows the Python converter refuses are skipped, not loaded.
  Check(Raises(['C/2023 A3 (Tsuchinshan-ATLAS)', '2023 A3', '2460600.5', '2460581.7',
    '.39', '1.0001', '308.5', '21.6', '139.1', '7.8', '7.8', 'MPC', '', ''], True),
    'a comet orbit from another source is skipped');
  Check(Raises(['C/2023 A3 (Tsuchinshan "ATLAS")', '2023 A3', '2460600.5', '2460581.7',
    '.39', '1.0001', '308.5', '21.6', '139.1', '7.8', '7.8', 'ORB', '', ''], True),
    'a name with a quote is skipped');
  Check(Raises(['Q/2023 A3', '2023 A3', '2460600.5', '2460581.7',
    '.39', '1.0001', '308.5', '21.6', '139.1', '7.8', '7.8', 'ORB', '', ''], True),
    'an unknown comet kind is skipped');
  Check(Raises(['C/2023 A3', '2023 A3', '', '2460581.7',
    '.39', '1.0001', '308.5', '21.6', '139.1', '7.8', '7.8', 'ORB', '', ''], True),
    'a comet without an epoch is skipped');

  // A response that is not an SBDB result fails as a whole.
  Bad := Scratch + '/not-sbdb.json';
  Text := TStringList.Create;
  try
    Text.Text := '<html><title>Security check</title></html>';
    Text.SaveToFile(Bad);
  finally
    Text.Free;
  end;
  try
    ConvertSbdbComets(Bad, Scratch + '/never.dat');
    Check(False, 'a page that is not an SBDB result is refused');
  except
    on E: Exception do
      Check(not FileExists(Scratch + '/never.dat'), 'a page that is not an SBDB result is refused');
  end;
end;

function Field(const Line: string; First, Width: Integer): string;
begin
  Result := Trim(Copy(Line, First, Width));
end;

procedure CheckAsteroids;
const
  Ceres: array[0..12] of string = ('     1 Ceres (A801 AA)', '1', 'Ceres', '2461200.5',
    '274.4193463761342', '73.29421453021587', '80.24862682043221', '10.58802780183462',
    '.07969229514816586', '2.765552595034094', '3.34', '0.12', 'ORB');
var
  Line, OutFile: string;
  Motion: Double;
  Response: TStringList;
  Converted: TSbdbResult;
  Lines: TStringList;
begin
  Line := SbdbAsteroidLine(Ceres);
  // The columns cu_database.LoadAsteroidFile reads.
  Check(Field(Line, 1, 7) = '00001', 'number in columns 1-7');
  Check(Field(Line, 9, 5) = '3.34', 'H in columns 9-13');
  Check(Field(Line, 15, 5) = '0.12', 'G in columns 15-19');
  Check(Field(Line, 21, 5) = 'K2669', 'packed epoch 2026-06-09 in columns 21-25');
  Check(Field(Line, 27, 9) = '274.41935', 'mean anomaly in columns 27-35');
  Check(Field(Line, 38, 9) = '73.29421', 'argument of perihelion in columns 38-46');
  Check(Field(Line, 49, 9) = '80.24863', 'ascending node in columns 49-57');
  Check(Field(Line, 60, 9) = '10.58803', 'inclination in columns 60-68');
  Check(Field(Line, 71, 9) = '0.0796923', 'eccentricity in columns 71-79');
  Motion := StrToFloat(Field(Line, 81, 11), DefaultFormatSettings);
  Check(Abs(Motion - 0.9856076686 / Power(2.765552595034094, 1.5)) < 1e-8,
    'mean daily motion in columns 81-91');
  Check(Field(Line, 93, 11) = '2.7655526', 'semimajor axis in columns 93-103');
  Check(Field(Line, 108, 9) = 'JPL SBDB', 'reference in columns 108-116');
  Check(Field(Line, 167, 28) = '(1) Ceres', 'readable designation from column 167');

  // Packed numbers, as the MPC writes them.
  Line := SbdbAsteroidLine(['100000 Astronautica (1982 SH1)', '100000', 'Astronautica',
    '2461200.5', '1', '1', '1', '1', '.1', '2.5', '14.1', '', 'ORB']);
  Check(Field(Line, 1, 7) = 'A0000', '100000 packs as A0000');
  Check(Field(Line, 15, 5) = '', 'a missing G is left for the default');
  Line := SbdbAsteroidLine(['360017 (2002 RK57)', '360017', '', '2461200.5', '1', '1', '1',
    '1', '.1', '2.5', '17.0', '0.15', 'ORB']);
  Check(Field(Line, 1, 7) = 'a0017', '360017 packs as a0017');
  Check(Field(Line, 167, 28) = '(360017) 2002 RK57', 'an unnamed asteroid shows its designation');
  Line := SbdbAsteroidLine(['3140113 (2010 AB)', '3140113', '', '2461200.5', '1', '1', '1',
    '1', '.1', '2.5', '17.0', '0.15', 'ORB']);
  Check(Field(Line, 1, 7) = '~AZaz', '3140113 packs as ~AZaz');

  // A sednoid's axis keeps its place with fewer decimals.
  Line := SbdbAsteroidLine(['541132 Leleakuhonua (2015 TG387)', '541132', 'Leleakuhonua',
    '2461200.5', '359.6185683300886', '118.2293603285907', '301.1344316943008',
    '11.67887107280718', '.951905319172072', '1344.905387006164', '5.57', '', 'ORB']);
  Check(Field(Line, 93, 11) = '1344.905387', 'an axis past 999 AU fits columns 93-103');
  Check(Field(Line, 167, 28) = '(541132) Leleakuhonua', 'the sednoid keeps its name column');
  Check(Raises(['134340 Pluto (1930 BM)', '134340', 'Pluto', '2461200.5', '1', '1', '1',
    '1', '.25', '39.5', '-0.55', '', 'ORB'], False), 'Pluto is left to the planets');
  Check(Raises(['     1 Ceres (A801 AA)', '1', 'Ceres', '2461200.25', '1', '1', '1', '1',
    '.1', '2.7', '3.3', '', 'ORB'], False), 'an epoch not at 0h is skipped');
  Check(Raises(['     1 Ceres (A801 AA)', '1', 'Ceres', '2461200.5', '1', '1', '1', '1',
    '1.1', '-2.7', '3.3', '', 'ORB'], False), 'a hyperbolic orbit is skipped');

  // A whole response: the rows that fit, Pluto skipped.
  OutFile := Scratch + '/asteroids.json';
  Response := TStringList.Create;
  try
    Response.Text := '{"signature":{"source":"NASA/JPL SBDB (Small-Body DataBase) Query API",' +
      '"version":"1.0"},"fields":["full_name","pdes","name","epoch","ma","w","om","i","e",' +
      '"a","H","G","source"],"data":[["134340 Pluto (1930 BM)","134340","Pluto","2461200.5",' +
      '"1","1","1","1",".25","39.5","-0.55",null,"ORB"],["     1 Ceres (A801 AA)","1","Ceres",' +
      '"2461200.5","274.4193463761342","73.29421453021587","80.24862682043221",' +
      '"10.58802780183462",".07969229514816586","2.765552595034094","3.34","0.12","ORB"]]}';
    Response.SaveToFile(OutFile);
  finally
    Response.Free;
  end;
  Converted := ConvertSbdbAsteroids(OutFile, Scratch + '/asteroids.dat');
  Check((Converted.Written = 1) and (Converted.Skipped = 1), 'a response converts, skipping Pluto');
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(Scratch + '/asteroids.dat');
    Check((Lines.Count = 1) and (Lines[0] = SbdbAsteroidLine(Ceres)), 'the file holds the converted rows');
    // LoadAsteroidFile starts at line 1 when columns 27-35 are a number.
    Check(StrToFloatDef(Field(Lines[0], 27, 9), -1, DefaultFormatSettings) >= 0,
      'the file has no header for the loader to skip');
  finally
    Lines.Free;
  end;
end;

begin
  if ParamCount <> 2 then
  begin
    WriteLn('Usage: sbdb-elements <project root> <scratch directory>');
    Halt(2);
  end;
  Root := ExcludeTrailingPathDelimiter(ParamStr(1));
  Scratch := ExcludeTrailingPathDelimiter(ParamStr(2));
  if not ForceDirectories(Scratch) then
  begin
    WriteLn('FAIL: scratch directory');
    Halt(1);
  end;
  CheckRounding;
  CheckComets;
  CheckAsteroids;
  WriteLn('PASS: ', Passed, ' SBDB element checks');
end.
