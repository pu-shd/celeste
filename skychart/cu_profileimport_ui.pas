// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
unit cu_profileimport_ui;
{$mode objfpc}{$H+}
interface
procedure OfferPreviousProfileImport(const Parent, Target: String; const PreviousNames: array of String);
implementation
uses SysUtils, Controls, Dialogs, cu_branding, cu_profileimport;
procedure OfferPreviousProfileImport(const Parent, Target: String; const PreviousNames: array of String);
var
  Accepted: Boolean;
  Previous, PreviousName, DisplayName: String;
begin
  for PreviousName in PreviousNames do
  begin
    Previous := IncludeTrailingPathDelimiter(Parent) + PreviousName;
    if not ProfileImportNeeded(Previous, Target) then Continue;
    DisplayName := PreviousName;
    if PreviousName = LegacyDataDirectoryName then DisplayName := LegacyProductName;
    Accepted := MessageDlg(ProductName,
      Format('Import a copy of your %s settings and user catalogs into %s?' + LineEnding +
        'Close %s before importing. Choosing No starts a fresh profile.',
        [DisplayName, ProductName, DisplayName]),
      mtConfirmation, [mbYes, mbNo], 0, mbNo) = mrYes;
    ImportPreviousProfile(Previous, Target, Accepted);
    Break;
  end;
end;
end.
