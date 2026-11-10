// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
unit cu_branding_translation;

{$mode objfpc}{$H+}

interface

procedure ApplyProductTranslations(const Language, Directory: String;
  const ResourceUnit: String = 'u_translation');

implementation

uses Classes, SysUtils, Translations, cu_branding;

function TranslateProduct(Name, Value: AnsiString; Hash: LongInt;
  Argument: Pointer): AnsiString;
var
  PO: TPOFile;
begin
  PO := TPOFile(Argument);
  // TPOFile.Translate returns the original text when an entry is absent.
  // Returning that fallback would reset an unrelated existing translation.
  if (PO.FindPoItem(Name) = nil) and (PO.OriginalToItem(Value) = nil) then
    Exit('');
  Result := ProductText(PO.Translate(Name, Value));
end;

procedure ApplyProductTranslations(const Language, Directory: String;
  const ResourceUnit: String);
var
  PO: TPOFile;
  Filename, Fallback: String;
  Character: Char;
  Separator: Integer;

  procedure ApplyFile(const Name: String);
  begin
    PO := TPOFile.Create(Name);
    try
      SetUnitResourceStrings(ResourceUnit, @TranslateProduct, PO);
    finally
      PO.Free;
    end;
  end;

begin
  for Character in Language do
    if not (Character in ['a'..'z', 'A'..'Z', '0'..'9', '_', '-']) then
      raise EReadError.Create('Invalid branding overlay language');
  Filename := IncludeTrailingPathDelimiter(Directory) + 'skychart.en.po';
  if not FileExists(Filename) then
    raise EReadError.Create('Required product translation overlay is missing');
  ApplyFile(Filename);
  if (Language = '') or (Language = 'en') then Exit;
  Filename := IncludeTrailingPathDelimiter(Directory) + 'skychart.' + Language + '.po';
  if FileExists(Filename) then ApplyFile(Filename)
  else begin
    Fallback := Language;
    Separator := Pos('_', Fallback);
    if Separator = 0 then Separator := Pos('-', Fallback);
    if Separator > 0 then SetLength(Fallback, Separator - 1);
    Filename := IncludeTrailingPathDelimiter(Directory) + 'skychart.' + Fallback + '.po';
    if FileExists(Filename) then ApplyFile(Filename);
  end;
end;

end.
