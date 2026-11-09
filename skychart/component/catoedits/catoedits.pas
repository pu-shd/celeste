// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
unit catoedits;
{$mode objfpc}{$H+}
interface
uses cdcEdits, LazarusPackageIntf;
implementation
procedure Register;
begin
  RegisterUnit('cdcEdits', @cdcEdits.Register);
end;
initialization
  RegisterPackage('catoedits', @Register);
end.
