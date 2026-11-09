{ Modified by catoastro contributors, 2026. }
// SPDX-License-Identifier: GPL-3.0-or-later
// catoastro change 2026-11-08: remove MySQL backend; MAL section 9a licensing election; see NOTICES.txt.
unit sqlcomponents;

{$IFDEF FPC}
{$MODE Delphi}
{$ENDIF}

interface

uses Classes, passql, passqlite, pasthreadedsqlite {$IFNDEF FPC}{$IFNDEF UNIX}, pasjansql, lsdatasetbase, lsdatasetquery, lsdatasettable{$ENDIF}{$ENDIF};

procedure Register;

implementation

procedure Register;
begin
  RegisterComponents('libsql', [TLiteDB, {$IFNDEF FPC}{$IFNDEF UNIX}TJanDB, TlsTable, TlsQuery,{$ENDIF}{$ENDIF} TMLiteDB]);
end;


end.
