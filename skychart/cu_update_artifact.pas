// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_update_artifact;

{$mode objfpc}{$H+}

interface

function UpdateArtifactPrefix(const Version: String): String;
function ReadUpdateChecksum(const Manifest, AssetName: String): String;

implementation

uses Classes, SysUtils, cu_branding;

function UpdateArtifactPrefix(const Version: String): String;
var
  Index, Start, Part: Integer;

  function ReadNumber(MaxDigits: Integer; AllowZero: Boolean): Boolean;
  var
    FirstDigit: Integer;
  begin
    FirstDigit := Index;
    while (Index <= Length(Version)) and (Version[Index] in ['0'..'9']) do Inc(Index);
    Result := (Index > FirstDigit) and (Index - FirstDigit <= MaxDigits) and
      ((Version[FirstDigit] <> '0') or (AllowZero and (Index - FirstDigit = 1)));
  end;

begin
  Result := '';
  Index := 1;
  if not ReadNumber(4, False) then Exit;
  for Part := 1 to 2 do
  begin
    if (Index > Length(Version)) or (Version[Index] <> '.') then Exit;
    Inc(Index);
    if not ReadNumber(2, True) then Exit;
  end;
  if Index <= Length(Version) then
  begin
    if Copy(Version, Index, 4) <> '-rc.' then Exit;
    Inc(Index, 4);
    Start := Index;
    if not ReadNumber(3, False) then Exit;
    if StrToInt(Copy(Version, Start, Index - Start)) > 255 then Exit;
  end;
  if Index = Length(Version) + 1 then
    Result := ProductSlug + '-' + Version + '-macos-arm64';
end;

function ReadUpdateChecksum(const Manifest, AssetName: String): String;
var
  Lines: TStringList;
  Line, Digest: String;
  Character: Char;
begin
  Result := '';
  Lines := TStringList.Create;
  try
    Lines.Text := Manifest;
    for Line in Lines do
    begin
      if Copy(Line, 65, MaxInt) <> '  ' + AssetName then Continue;
      if Result <> '' then Exit('');
      Digest := LowerCase(Copy(Line, 1, 64));
      for Character in Digest do
        if not (Character in ['0'..'9', 'a'..'f']) then Exit('');
      Result := Digest;
    end;
  finally
    Lines.Free;
  end;
end;

end.
