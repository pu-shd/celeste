// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
unit cu_profileimport_ui;
{$mode objfpc}{$H+}
interface
procedure OfferPreviousProfileImport(const Previous, Target: String);
implementation
uses SysUtils, Controls, Dialogs, cu_branding, cu_profileimport;
procedure OfferPreviousProfileImport(const Previous, Target: String);
var Accepted: Boolean;
begin
  if not ProfileImportNeeded(Previous, Target) then Exit;
  Accepted := MessageDlg(ProductName,
    Format('Import a copy of your %s settings and user catalogs into %s?' + LineEnding +
      'Close %s before importing. Choosing No starts a fresh profile.',
      [LegacyProductName, ProductName, LegacyProductName]),
    mtConfirmation, [mbYes, mbNo], 0, mbNo) = mrYes;
  ImportPreviousProfile(Previous, Target, Accepted);
end;
end.
