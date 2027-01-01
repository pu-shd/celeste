// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_spacecraft;
{ The bodies Data > Update Spacecraft downloads from JPL Horizons: a curated list
  of spacecraft, and the spacecraft, asteroids and comets the user added from
  a Horizons search. Each one is saved as an SPK file named after it, so the
  SPICE body layer labels it. The step between states suits its motion:
  Parker Solar Probe moves fast near the Sun, the Voyagers barely move. }
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, cu_horizons;
type
  TSpacecraft = record
    Id: Integer;      // NAIF identifier, as Horizons takes it
    Name: string;     // label and file name
    Step: string;     // Horizons step size
    Mission: string;  // a line for the object's details
  end;
  TTrackedBody = record
    Body: THorizonsBody;
    Step: string;
    Mission: string;
    Added: Boolean;   // from a search, so the user can remove it
  end;
  TTrackedBodies = array of TTrackedBody;
const
  Spacecraft: array[0..12] of TSpacecraft = (
    (Id: -170; Name: 'JWST'; Step: '6h';
      Mission: 'Infrared space telescope near the Sun-Earth L2 point'),
    (Id: -96; Name: 'Parker Solar Probe'; Step: '1h';
      Mission: 'Studies the Sun''s corona from close passes'),
    (Id: -144; Name: 'Solar Orbiter'; Step: '3h';
      Mission: 'Images the Sun and its poles from an inclined orbit'),
    (Id: -21; Name: 'SOHO'; Step: '6h';
      Mission: 'Watches the Sun from the Sun-Earth L1 point'),
    (Id: -234; Name: 'STEREO-A'; Step: '1d';
      Mission: 'Views the Sun from ahead of the Earth in its orbit'),
    (Id: -61; Name: 'Juno'; Step: '1h';
      Mission: 'In orbit around Jupiter'),
    (Id: -159; Name: 'Europa Clipper'; Step: '1d';
      Mission: 'On its way to Jupiter''s moon Europa'),
    (Id: -28; Name: 'JUICE'; Step: '1d';
      Mission: 'On its way to Jupiter''s icy moons'),
    (Id: -49; Name: 'Lucy'; Step: '1d';
      Mission: 'Visiting Jupiter''s Trojan asteroids'),
    (Id: -255; Name: 'Psyche'; Step: '1d';
      Mission: 'On its way to the metal-rich asteroid Psyche'),
    (Id: -98; Name: 'New Horizons'; Step: '5d';
      Mission: 'Past Pluto, in the Kuiper belt'),
    (Id: -31; Name: 'Voyager 1'; Step: '5d';
      Mission: 'In interstellar space since 2012'),
    (Id: -32; Name: 'Voyager 2'; Step: '5d';
      Mission: 'In interstellar space since 2018'));
  // Days of states before and after today.
  SpacecraftDaysBefore = 30;
  SpacecraftDaysAfter = 120;
  // A body added from a search: its states every 6 hours.
  AddedStep = '6h';
  // The added bodies, in the SPK folder.
  AddedBodiesFile = 'horizons-bodies.txt';

function SpacecraftFile(const Craft: TSpacecraft): string;
function IsSpacecraftFile(const FileName: string): Boolean;
{ The SPK file name for a body: its name, with '/' (in comet names) as a
  division slash, which file names can hold. }
function BodyFile(const Name: string): string;
// The label of an SPK file name without its extension: BodyFile reversed.
function BodyLabel(const FileNameOnly: string): string;
// The bodies the user added, from Dir; a damaged line is left out.
function LoadAddedBodies(const Dir: string): THorizonsBodies;
procedure SaveAddedBodies(const Dir: string; const Bodies: THorizonsBodies);
// The curated spacecraft, then the added bodies that are not among them.
function TrackedBodies(const Dir: string): TTrackedBodies;
// The tracked body with this label.
function FindTrackedBody(const Dir, Name: string; out Found: TTrackedBody): Boolean;
{ What the object's details say about a tracked body's data: where it came
  from, when it was fetched, and the dates it covers. Empty for other SPK
  bodies. }
function TrackedBodyNote(const Dir, Name: string): string;

implementation

resourcestring
  rsTrackedSource = 'JPL Horizons, fetched %s';
  rsTrackedSpan = 'positions %s to %s';

const
  // U+2215 DIVISION SLASH in UTF-8.
  FileSlash = #$E2#$88#$95;
  KindLetter: array[THorizonsKind] of Char = ('s', 'a', 'c');

function SpacecraftFile(const Craft: TSpacecraft): string;
begin
  Result := BodyFile(Craft.Name);
end;

function IsSpacecraftFile(const FileName: string): Boolean;
var I: Integer;
begin
  for I := 0 to High(Spacecraft) do
    if SameText(ExtractFileName(FileName), SpacecraftFile(Spacecraft[I])) then
      Exit(True);
  Result := False;
end;

function BodyFile(const Name: string): string;
begin
  Result := StringReplace(Name, '/', FileSlash, [rfReplaceAll]) + '.bsp';
end;

function BodyLabel(const FileNameOnly: string): string;
begin
  Result := StringReplace(FileNameOnly, FileSlash, '/', [rfReplaceAll]);
end;

// A name or designation the list file and a file name can hold.
function Clean(const S: string): Boolean;
var I: Integer;
begin
  Result := (S <> '') and (Length(S) <= 80) and (S[1] <> '.');
  for I := 1 to Length(S) do
    if S[I] < ' ' then
      Exit(False);
end;

// Tab-separated fields, taken as they are, without quoting.
procedure SplitTabs(const Line: string; Fields: TStrings);
var Start, I: Integer;
begin
  Fields.Clear;
  Start := 1;
  for I := 1 to Length(Line) + 1 do
    if (I > Length(Line)) or (Line[I] = #9) then
    begin
      Fields.Add(Copy(Line, Start, I - Start));
      Start := I + 1;
    end;
end;

function LoadAddedBodies(const Dir: string): THorizonsBodies;
var
  Lines, Fields: TStringList;
  I, N, Id: Integer;
  K: THorizonsKind;
  Body: THorizonsBody;
  Known: Boolean;
begin
  Result := nil;
  if not FileExists(IncludeTrailingPathDelimiter(Dir) + AddedBodiesFile) then
    Exit;
  Lines := TStringList.Create;
  Fields := TStringList.Create;
  try
    Lines.LoadFromFile(IncludeTrailingPathDelimiter(Dir) + AddedBodiesFile);
    SetLength(Result, Lines.Count);
    N := 0;
    for I := 0 to Lines.Count - 1 do
    begin
      SplitTabs(Lines[I], Fields);
      if (Fields.Count <> 4) or not TryStrToInt(Fields[0], Id) or (Id = 0) or
        (Length(Fields[1]) <> 1) then
        Continue;
      Known := False;
      for K := Low(THorizonsKind) to High(THorizonsKind) do
        if Fields[1][1] = KindLetter[K] then
        begin
          Body.Kind := K;
          Known := True;
        end;
      if not Known or ((Body.Kind = hkSpacecraft) <> (Id < 0)) or
        not Clean(Fields[3]) or ((Fields[2] <> '') and not Clean(Fields[2])) then
        Continue;
      Body.Id := Id;
      Body.Designation := Fields[2];
      Body.Name := Fields[3];
      // The request must be one Horizons can take.
      try
        HorizonsVectorsURL(HorizonsCommand(Body), 0, 0, AddedStep);
      except
        on EConvertError do
          Continue;
      end;
      Result[N] := Body;
      Inc(N);
    end;
    SetLength(Result, N);
  finally
    Fields.Free;
    Lines.Free;
  end;
end;

procedure SaveAddedBodies(const Dir: string; const Bodies: THorizonsBodies);
var
  Lines: TStringList;
  I: Integer;
begin
  Lines := TStringList.Create;
  try
    for I := 0 to High(Bodies) do
      if Clean(Bodies[I].Name) and ((Bodies[I].Designation = '') or Clean(Bodies[I].Designation)) then
        Lines.Add(IntToStr(Bodies[I].Id) + #9 + KindLetter[Bodies[I].Kind] + #9 +
        Bodies[I].Designation + #9 + Bodies[I].Name);
    Lines.SaveToFile(IncludeTrailingPathDelimiter(Dir) + AddedBodiesFile);
  finally
    Lines.Free;
  end;
end;

function TrackedBodies(const Dir: string): TTrackedBodies;
var
  Added: THorizonsBodies;
  I, J, N: Integer;
  Curated: Boolean;
begin
  Added := LoadAddedBodies(Dir);
  SetLength(Result, Length(Spacecraft) + Length(Added));
  for I := 0 to High(Spacecraft) do
  begin
    Result[I].Body.Id := Spacecraft[I].Id;
    Result[I].Body.Kind := hkSpacecraft;
    Result[I].Body.Designation := '';
    Result[I].Body.Name := Spacecraft[I].Name;
    Result[I].Step := Spacecraft[I].Step;
    Result[I].Mission := Spacecraft[I].Mission;
    Result[I].Added := False;
  end;
  N := Length(Spacecraft);
  for I := 0 to High(Added) do
  begin
    Curated := False;
    for J := 0 to N - 1 do
      if (Result[J].Body.Id = Added[I].Id) or SameText(Result[J].Body.Name, Added[I].Name) then
        Curated := True;
    if Curated then
      Continue;
    Result[N].Body := Added[I];
    Result[N].Step := AddedStep;
    Result[N].Mission := '';
    Result[N].Added := True;
    Inc(N);
  end;
  SetLength(Result, N);
end;

function FindTrackedBody(const Dir, Name: string; out Found: TTrackedBody): Boolean;
var
  Bodies: TTrackedBodies;
  I: Integer;
begin
  Bodies := TrackedBodies(Dir);
  for I := 0 to High(Bodies) do
    if SameText(Bodies[I].Body.Name, Name) then
    begin
      Found := Bodies[I];
      Exit(True);
    end;
  Result := False;
end;

function TrackedBodyNote(const Dir, Name: string): string;
var
  Body: TTrackedBody;
  FileName: string;
  Fetched: LongInt;
  First, Last: Double;
begin
  Result := '';
  if not FindTrackedBody(Dir, Name, Body) then
    Exit;
  FileName := IncludeTrailingPathDelimiter(Dir) + BodyFile(Body.Body.Name);
  Fetched := FileAge(FileName);
  if Fetched = -1 then
    Exit;
  Result := Format(rsTrackedSource, [FormatDateTime('mmm d, yyyy', FileDateToDateTime(Fetched))]);
  if ReadSpkCoverage(FileName, First, Last) then
    Result := Result + '; ' + Format(rsTrackedSpan,
      [FormatDateTime('mmm d, yyyy', SpkDate(First)), FormatDateTime('mmm d, yyyy', SpkDate(Last))]);
end;

end.
