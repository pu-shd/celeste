// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
unit cu_primaryeph;
{$mode objfpc}{$H+}
interface
uses SysUtils, Math, Dynlibs, calceph;
type TPrimaryVector = array[0..5] of double;
function PrimaryLoadDate(JD: double; const PrivateFolder, BundledFolder,
  LibraryPath: string): boolean;
function PrimaryCompute(JD: double; Target, Center: integer;
  InAU: boolean; out PV: TPrimaryVector): boolean;
function PrimaryLegacy(JD: double; Target, Center: integer;
  InAU: boolean; out PV: TPrimaryVector): boolean;
procedure PrimaryClose;
var PrimaryActive: boolean = false;
    PrimaryStart, PrimaryStop: double;
    PrimaryFilename: string;
implementation
var LibraryHandle: TLibHandle = 0;
    Ephemeris: Pt_calcephbin = nil;
    OpenKernel: Tcalceph_open;
    Compute: Tcalceph_compute_unit;
    CloseKernel: Tcalceph_close;
    GetSpan: Tcalceph_gettimespan;

procedure PrimaryClose;
begin
  if (Ephemeris <> nil) and Assigned(CloseKernel) then CloseKernel(Ephemeris);
  Ephemeris := nil;
  PrimaryActive := false;
  PrimaryFilename := '';
end;

function Ready(const LibraryPath: string): boolean;
begin
  if LibraryHandle = 0 then begin
    LibraryHandle := LoadLibrary(LibraryPath);
    if LibraryHandle = 0 then exit(false);
    OpenKernel := Tcalceph_open(GetProcedureAddress(LibraryHandle, 'calceph_open'));
    Compute := Tcalceph_compute_unit(GetProcedureAddress(LibraryHandle, 'calceph_compute_unit'));
    CloseKernel := Tcalceph_close(GetProcedureAddress(LibraryHandle, 'calceph_close'));
    GetSpan := Tcalceph_gettimespan(GetProcedureAddress(LibraryHandle, 'calceph_gettimespan'));
  end;
  Result := Assigned(OpenKernel) and Assigned(Compute) and Assigned(CloseKernel) and Assigned(GetSpan);
end;

function PrimaryLoadDate(JD: double; const PrivateFolder, BundledFolder,
  LibraryPath: string): boolean;
var Files: array[0..3] of string;
    I: integer;
    Continuous: longint;
begin
  Result := false;
  if IsNan(JD) or IsInfinite(JD) then exit;
  if (Ephemeris <> nil) and (JD >= PrimaryStart) and (JD <= PrimaryStop) then begin
    PrimaryActive := true;
    exit(true);
  end;
  PrimaryClose;
  if not Ready(LibraryPath) then exit;
  Files[0] := IncludeTrailingPathDelimiter(BundledFolder) + 'default-de441-1.bsp';
  Files[1] := IncludeTrailingPathDelimiter(BundledFolder) + 'default-de441-2.bsp';
  Files[2] := IncludeTrailingPathDelimiter(PrivateFolder) + 'de441_part-1.bsp';
  Files[3] := IncludeTrailingPathDelimiter(PrivateFolder) + 'de441_part-2.bsp';
  for I := 0 to 3 do begin
    if not FileExists(Files[I]) then continue;
    Ephemeris := OpenKernel(PChar(Files[I]));
    if Ephemeris = nil then continue;
    if (GetSpan(Ephemeris^, PrimaryStart, PrimaryStop, Continuous) = 1)
       and (Continuous = 1) and (JD >= PrimaryStart) and (JD <= PrimaryStop) then begin
      PrimaryFilename := Files[I];
      PrimaryActive := true;
      exit(true);
    end;
    PrimaryClose;
  end;
end;

function PrimaryCompute(JD: double; Target, Center: integer;
  InAU: boolean; out PV: TPrimaryVector): boolean;
var Values: TDoubleArray;
    I: integer;
    Scale: double;
begin
  FillChar(PV, SizeOf(PV), 0);
  Result := false;
  if not PrimaryActive or (Ephemeris = nil) or IsNan(JD) or IsInfinite(JD)
     or (JD < PrimaryStart) or (JD > PrimaryStop) then exit;
  if Compute(Ephemeris, 2451545.0, JD - 2451545.0, Target, Center,
      CALCEPH_USE_NAIFID + CALCEPH_UNIT_KM + CALCEPH_UNIT_DAY, Values) <> 1 then exit;
  Scale := 1;
  if InAU then Scale := 149597870.7; // IAU 2012 exact astronomical unit, km.
  for I := 0 to 5 do begin
    if IsNan(Values[I]) or IsInfinite(Values[I]) then exit;
    PV[I] := Values[I] / Scale;
  end;
  Result := true;
end;

function LegacyID(Value: integer): integer;
begin
  case Value of
    1, 2, 4..9: Result := Value;
    3: Result := 399;
    10: Result := 301;
    11: Result := 10;
    12: Result := 0;
    13: Result := 3;
    else Result := -1;
  end;
end;

function PrimaryLegacy(JD: double; Target, Center: integer;
  InAU: boolean; out PV: TPrimaryVector): boolean;
begin
  Result := (LegacyID(Target) >= 0) and (LegacyID(Center) >= 0);
  if Result then Result := PrimaryCompute(JD, LegacyID(Target), LegacyID(Center), InAU, PV)
  else FillChar(PV, SizeOf(PV), 0);
end;

finalization
  PrimaryClose;
  if LibraryHandle <> 0 then UnloadLibrary(LibraryHandle);
end.
