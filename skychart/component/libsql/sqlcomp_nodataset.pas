{ Modified by catoastro contributors, 2026. }
// SPDX-License-Identifier: GPL-3.0-or-later
// catoastro change 2026-11-08: remove MySQL backend; MAL section 9a licensing election; see NOTICES.txt.
unit sqlcomponents;

{$IFDEF FPC}
{$MODE Delphi}
{$ENDIF}

interface

uses Classes, passql, passqlite, pasthreadedsqlite, pasodbc, pasjansql, lsdatasetbase, lsdatasetquery, lsdatasettable;

procedure Register;

implementation

procedure Register;
begin
  RegisterComponents('libsql', [TLiteDB, TODBCDB, TJanDB, TMLiteDB]);
end;


end.
