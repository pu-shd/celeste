// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
unit cu_ephemeris;
{$mode objfpc}{$H+}
interface
uses cu_primaryeph;
function EphemerisLoadDate(JD: double; const PrivateFolder, BundledFolder,
  LibraryPath: string): boolean;
function EphemerisCompute(JD: double; Target, Center: integer; InAU: boolean;
  out PV: TPrimaryVector): boolean;
function EphemerisLegacy(JD: double; Target, Center: integer; InAU: boolean;
  out PV: TPrimaryVector): boolean;
function EphemerisName(LegacyType: integer): string;
procedure EphemerisClose;
var EphemerisActive: boolean=false;
    EphemerisStart, EphemerisStop: double;
    EphemerisFilename, EphemerisMethod: string;
implementation
uses SysUtils, cu_fiteph;
procedure EphemerisClose;
begin
  PrimaryClose; FitClose; EphemerisActive:=false;
  EphemerisMethod:=''; EphemerisFilename:='';
  EphemerisStart:=0; EphemerisStop:=0;
end;
function EphemerisLoadDate(JD: double; const PrivateFolder, BundledFolder,
  LibraryPath: string): boolean;
begin
  EphemerisActive:=false; EphemerisMethod:=''; EphemerisFilename:='';
  EphemerisStart:=0; EphemerisStop:=0;
  if PrimaryLoadDate(JD,PrivateFolder,BundledFolder,LibraryPath) then begin
    EphemerisMethod:='DE441'; EphemerisFilename:=PrimaryFilename;
    EphemerisStart:=PrimaryStart; EphemerisStop:=PrimaryStop;
  end else if FitLoad(IncludeTrailingPathDelimiter(BundledFolder)+'catoastro-planfit.bin')
    and (JD>=FitStart) and (JD<=FitStop) then begin
    EphemerisMethod:='catoastro-fit'; EphemerisFilename:=FitFilename;
    EphemerisStart:=FitStart; EphemerisStop:=FitStop;
  end;
  EphemerisActive:=EphemerisMethod<>''; Result:=EphemerisActive;
end;
function EphemerisCompute(JD: double; Target, Center: integer; InAU: boolean;
  out PV: TPrimaryVector): boolean;
begin
  FillChar(PV,SizeOf(PV),0); Result:=false;
  if not EphemerisActive then exit;
  if EphemerisMethod='DE441' then Result:=PrimaryCompute(JD,Target,Center,InAU,PV)
  else if EphemerisMethod='catoastro-fit' then Result:=FitCompute(JD,Target,Center,InAU,PV);
end;
function LegacyID(Value: integer): integer;
begin
  case Value of
    1,2,4..9: Result:=Value;
    3: Result:=399;
    10: Result:=301;
    11: Result:=10;
    12: Result:=0;
    13: Result:=3;
    else Result:=-1;
  end;
end;
function EphemerisLegacy(JD: double; Target, Center: integer; InAU: boolean;
  out PV: TPrimaryVector): boolean;
begin
  FillChar(PV,SizeOf(PV),0);
  Result:=(LegacyID(Target)>=0) and (LegacyID(Center)>=0);
  if Result then Result:=EphemerisCompute(JD,LegacyID(Target),LegacyID(Center),InAU,PV);
end;
function EphemerisName(LegacyType: integer): string;
begin
  if EphemerisActive then Result:=EphemerisMethod
  else Result:='DE'+IntToStr(LegacyType);
end;
finalization EphemerisClose;
end.
