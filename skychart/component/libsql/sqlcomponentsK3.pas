// SPDX-License-Identifier: GPL-3.0-or-later
// catoastro change 2026-11-08: remove MySQL backend; MAL section 9a GPL fork.
unit sqlcomponentsK3;

{$IFDEF FPC}
{$MODE Delphi}
{$ENDIF}

interface

uses Classes, passql, passqlite, pasodbc;

procedure Register;

implementation

procedure Register;
begin
  RegisterComponents('libsql', [TLiteDB, TODBCDB]);
end;


end.
