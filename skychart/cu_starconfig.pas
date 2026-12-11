// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
unit cu_starconfig;
{$mode objfpc}{$H+}
interface
uses SysUtils, u_constant;
procedure ConfigureFreeStarCatalog(Config: Tconf_catalog; const AppRoot: String;
  const PrivateCatalogRoot: String = '');
implementation
uses gcatunit, cu_freestars, cu_optionalstars;
procedure ConfigureFreeStarCatalog(Config: Tconf_catalog; const AppRoot: String;
  const PrivateCatalogRoot: String);
var Primary, Bright, Current: String;
    I, Found, Version: Integer;
    Header: TCatHeader; Info: TCatHdrInfo; Filter, OK, FreePrimary: Boolean;
begin
  Primary := IncludeTrailingPathDelimiter(AppRoot) + 'cat' + PathDelim + FreeDefaultStarDirectory;
  Bright := IncludeTrailingPathDelimiter(AppRoot) + 'cat' + PathDelim + FreeBrightStarDirectory;
  if not FileExists(IncludeTrailingPathDelimiter(Primary) + 'star.hdr') or
     not FileExists(IncludeTrailingPathDelimiter(Bright) + 'brgt.hdr') then
    raise Exception.Create('Required bundled free star catalogs are missing');
  SetFreeStarFallbackPath(Primary);
  if (PrivateCatalogRoot <> '') and
    (ExpandFileName(Config.StarCatPath[DefStar - BaseStar]) =
     ExpandFileName(OptionalHipCatalogPath(PrivateCatalogRoot))) and
    not OptionalHipparcosInstalled(PrivateCatalogRoot) then
    Config.StarCatPath[DefStar - BaseStar] := '';
  Current := Config.StarCatPath[DefStar - BaseStar];
  if not FileExists(IncludeTrailingPathDelimiter(Current) + 'star.hdr') then
    Config.StarCatPath[DefStar - BaseStar] := Primary;
  FreePrimary := ExpandFileName(Config.StarCatPath[DefStar - BaseStar]) = ExpandFileName(Primary);
  // Every copy of Celeste that saves a shared profile keeps an entry for its own
  // bright-star catalog: its own as the relative path cat/bright-stars, the other
  // copies' as absolute paths. Two entries can then name this copy's catalog, and
  // refusing to start left the profile unusable, so the first entry is kept (with
  // the user's on/off choice) and later duplicates are dropped.
  Found := -1;
  I := 0;
  while I < Config.GCatNum do
    if (LowerCase(Trim(Config.GCatLst[I].shortname)) = 'brgt') and
       (ExpandFileName(Config.GCatLst[I].path) = ExpandFileName(Bright)) then begin
      if Found < 0 then begin
        Found := I;
        Inc(I);
      end else begin
        Delete(Config.GCatLst, I, 1);
        Dec(Config.GCatNum);
      end;
    end else
      Inc(I);
  if (Found < 0) and FreePrimary then begin
    Found := Config.GCatNum;
    Inc(Config.GCatNum);
    SetLength(Config.GCatLst, Config.GCatNum);
    Config.GCatLst[Found].shortname := 'Brgt';
    Config.GCatLst[Found].path := Bright;
    Config.GCatLst[Found].min := 0;
    Config.GCatLst[Found].max := 10;
    Config.GCatLst[Found].Actif := True;
    Config.GCatLst[Found].Search := True;
  end;
  if Found >= 0 then begin
    SetGCatPath(Bright, 'brgt');
    GetGCatInfo(Header, Info, Version, Filter, OK);
    if not OK or (Version <> rtStar) or (Header.Epoch <> 2000) or
       (Trim(Header.LongName) <> FreeBrightTitle) then
      raise Exception.Create('Invalid owned bright-star catalog');
    Config.GCatLst[Found].Name := FreeBrightTitle;
    Config.GCatLst[Found].cattype := rtStar;
    Config.GCatLst[Found].magmax := Header.MagMax;
    if not FreePrimary then begin
      Config.GCatLst[Found].Actif := False;
      Config.GCatLst[Found].Search := False;
    end;
  end;
  SetGCatPath(Config.StarCatPath[DefStar - BaseStar], 'star');
  GetGCatInfo(Header, Info, Version, Filter, OK);
  if not OK or (Version <> rtStar) then raise Exception.Create('Invalid primary star catalog');
end;
end.
