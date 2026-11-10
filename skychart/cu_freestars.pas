// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
unit cu_freestars;
{$mode objfpc}{$H+}
interface
uses gcatunit;
const
  FreeStarIdentifiersFile = 'identifiers.tsv';
  FreeStarIdentifiersHeader = 'FREE_STAR_IDENTIFIERS_V1';
  FreeDefaultStarDirectory = 'gaia-default';
  FreeBrightStarDirectory = 'bright-stars';
  FreeGaiaTitle = 'Gaia DR3 G to8';
  FreeBrightTitle = 'BSC5 missing naked-eye stars';
procedure SetFreeStarFallbackPath(const Directory: String);
procedure FindFreeDefaultStar(const PrimaryPath, Identifier: String; out Row: GCatRec; out Found: Boolean);
procedure NormalizeFreeStarRecord(var Row: GCatRec);
function ConstellationYearOffset(CurrentYear, EndpointEpoch, LegacyEpoch: Double): Double;
implementation
uses Classes, SysUtils, Math, BaseUnix, findunit;
var CachedPath: String = '';
    FallbackPath: String = '';
    Identifiers: TStringList = nil;

function PositiveID(const Text: String; Maximum: QWord): Boolean;
var I: Integer; Value: QWord;
begin
  Result := False;
  if (Text = '') or (Text[1] = '0') then Exit;
  for I := 1 to Length(Text) do if not (Text[I] in ['0'..'9']) then Exit;
  Result := TryStrToQWord(Text, Value) and (Value > 0) and (Value <= Maximum);
end;

function LoadIdentifiers(const PrimaryPath: String): Boolean;
var Filename, Key, Source, Number: String;
    Info: Stat;
    Rows, Fields, NewIdentifiers: TStringList;
    I: Integer;
begin
  Filename := IncludeTrailingPathDelimiter(PrimaryPath) + FreeStarIdentifiersFile;
  Result := fpLStat(PChar(Filename), Info) = 0;
  if not Result then Exit;
  if not FPS_ISREG(Info.st_mode) or (Info.st_size <= 0) or (Info.st_size > 2000000) then
    raise Exception.Create('Invalid free-star identifier file');
  if (CachedPath = Filename) and Assigned(Identifiers) then Exit;
  Rows := TStringList.Create;
  Fields := TStringList.Create;
  NewIdentifiers := TStringList.Create;
  try
    Rows.LoadFromFile(Filename);
    if (Rows.Count < 2) or (Rows.Count > 10001) or (Rows[0] <> FreeStarIdentifiersHeader) then
      raise Exception.Create('Invalid free-star identifier schema or count');
    Fields.Delimiter := #9;
    Fields.StrictDelimiter := True;
    NewIdentifiers.Sorted := True;
    for I := 1 to Rows.Count - 1 do begin
      Fields.DelimitedText := Rows[I];
      if Fields.Count <> 3 then raise Exception.Create('Invalid free-star identifier row');
      Key := Fields[0]; Source := Fields[1]; Number := Fields[2];
      if (Copy(Key, 1, 2) <> 'HR') or not PositiveID(Copy(Key, 3, MaxInt), 9110) or
        not PositiveID(Number, High(Int64)) or (NewIdentifiers.IndexOfName(Key) >= 0) then
        raise Exception.Create('Invalid or duplicate free-star identifier');
      if (Source <> 'gaia-dr3') and ((Source <> 'bsc5') or (Number <> Copy(Key, 3, MaxInt))) then
        raise Exception.Create('Unreviewed free-star identifier source');
      NewIdentifiers.Add(Key + '=' + Source + #9 + Number);
    end;
    FreeAndNil(Identifiers);
    Identifiers := NewIdentifiers;
    NewIdentifiers := nil;
    CachedPath := Filename;
  finally NewIdentifiers.Free; Fields.Free; Rows.Free; end;
end;

procedure Query(const Directory, ShortName, Identifier: String; out Row: GCatRec; out Found: Boolean);
var Header: TCatHeader; Info: TCatHdrInfo;
    Version: Integer; Filter: Boolean;
begin
  SetGCatPath(Directory, ShortName);
  GetGCatInfo(Header, Info, Version, Filter, Found);
  if Found and (Version = rtStar) then
    FindNumGcatRec(Directory, ShortName, Identifier, Header.ixkeylen, Row, Found)
  else Found := False;
end;

procedure NormalizeFreeStarRecord(var Row: GCatRec);
var Flags: String;
begin
  if (Trim(Row.options.LongName) <> FreeGaiaTitle) and
    (Trim(Row.options.LongName) <> FreeBrightTitle) then Exit;
  Flags := ' ' + Trim(Row.star.comment) + ' ';
  if Pos(' NO_PM ', Flags) > 0 then begin
    Row.star.valid[vsPmra] := False;
    Row.star.valid[vsPmdec] := False;
  end;
  if Pos(' NO_PARALLAX ', Flags) > 0 then Row.star.valid[vsPx] := False;
  if Pos(' NO_BP ', Flags) > 0 then Row.star.valid[vsMagB] := False;
  if Pos(' NO_RP ', Flags) > 0 then Row.star.valid[vsMagR] := False;
end;

procedure SetFreeStarFallbackPath(const Directory: String);
begin
  FallbackPath := ExcludeTrailingPathDelimiter(Directory);
end;

procedure FindFreeDefaultStar(const PrimaryPath, Identifier: String; out Row: GCatRec; out Found: Boolean);
var Key, Value, Directory, MappingPath: String; Split: Integer;
    Header: TCatHeader; Info: TCatHdrInfo;
    Version: Integer; Filter, Restored: Boolean;
begin
  Query(PrimaryPath, 'star', Identifier, Row, Found);
  if Found then begin NormalizeFreeStarRecord(Row); Exit; end;
  Key := UpperCase(StringReplace(Trim(Identifier), ' ', '', [rfReplaceAll]));
  if (Copy(Key, 1, 2) <> 'HR') or not PositiveID(Copy(Key, 3, MaxInt), 9110) then Exit;
  try
    MappingPath := PrimaryPath;
    if not LoadIdentifiers(MappingPath) then begin
      if (FallbackPath = '') or (ExpandFileName(FallbackPath) = ExpandFileName(PrimaryPath)) then Exit;
      MappingPath := FallbackPath;
      if not LoadIdentifiers(MappingPath) then raise Exception.Create('Configured free HR fallback metadata is missing');
    end;
    Value := Identifiers.Values[Key];
    if Value = '' then Exit;
    Split := Pos(#9, Value);
    if Copy(Value, 1, Split - 1) = 'gaia-dr3' then
      Query(MappingPath, 'star', 'Gaia DR3 ' + Copy(Value, Split + 1, MaxInt), Row, Found)
    else begin
      Directory := IncludeTrailingPathDelimiter(ExtractFileDir(ExcludeTrailingPathDelimiter(MappingPath))) + FreeBrightStarDirectory;
      Query(Directory, 'brgt', 'HR' + Copy(Value, Split + 1, MaxInt), Row, Found);
    end;
    if Found then NormalizeFreeStarRecord(Row);
  finally
    SetGCatPath(PrimaryPath, 'star');
    GetGCatInfo(Header, Info, Version, Filter, Restored);
    if not Restored then raise Exception.Create('Cannot restore the original primary star header');
  end;
end;

function ConstellationYearOffset(CurrentYear, EndpointEpoch, LegacyEpoch: Double): Double;
begin
  if IsNan(CurrentYear) or IsInfinite(CurrentYear) or IsNan(EndpointEpoch) or
    IsInfinite(EndpointEpoch) or IsNan(LegacyEpoch) or IsInfinite(LegacyEpoch) then
    raise Exception.Create('Invalid constellation reference epoch');
  if EndpointEpoch = 0 then EndpointEpoch := LegacyEpoch;
  Result := CurrentYear - EndpointEpoch;
end;

finalization
  Identifiers.Free;
end.
