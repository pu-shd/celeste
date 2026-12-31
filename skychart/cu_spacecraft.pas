// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_spacecraft;
{ The spacecraft Update > Spacecraft downloads from JPL Horizons. Each one is
  saved as an SPK file named after it, so the SPICE body layer labels it. The
  step between states suits its motion: Parker Solar Probe moves fast near
  the Sun, the Voyagers barely move. }
{$mode objfpc}{$H+}
interface
uses SysUtils;
type
  TSpacecraft = record
    Id: Integer;      // NAIF identifier, as Horizons takes it
    Name: string;     // label and file name
    Step: string;     // Horizons step size
  end;
const
  Spacecraft: array[0..12] of TSpacecraft = (
    (Id: -170; Name: 'JWST'; Step: '6h'),
    (Id: -96; Name: 'Parker Solar Probe'; Step: '1h'),
    (Id: -144; Name: 'Solar Orbiter'; Step: '3h'),
    (Id: -21; Name: 'SOHO'; Step: '6h'),
    (Id: -234; Name: 'STEREO-A'; Step: '1d'),
    (Id: -61; Name: 'Juno'; Step: '1h'),
    (Id: -159; Name: 'Europa Clipper'; Step: '1d'),
    (Id: -28; Name: 'JUICE'; Step: '1d'),
    (Id: -49; Name: 'Lucy'; Step: '1d'),
    (Id: -255; Name: 'Psyche'; Step: '1d'),
    (Id: -98; Name: 'New Horizons'; Step: '5d'),
    (Id: -31; Name: 'Voyager 1'; Step: '5d'),
    (Id: -32; Name: 'Voyager 2'; Step: '5d'));
  // Days of states before and after today.
  SpacecraftDaysBefore = 30;
  SpacecraftDaysAfter = 120;

function SpacecraftFile(const Craft: TSpacecraft): string;
function IsSpacecraftFile(const FileName: string): Boolean;

implementation

function SpacecraftFile(const Craft: TSpacecraft): string;
begin
  Result := Craft.Name + '.bsp';
end;

function IsSpacecraftFile(const FileName: string): Boolean;
var I: Integer;
begin
  for I := 0 to High(Spacecraft) do
    if SameText(ExtractFileName(FileName), SpacecraftFile(Spacecraft[I])) then
      Exit(True);
  Result := False;
end;

end.
