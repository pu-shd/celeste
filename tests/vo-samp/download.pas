// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program vo_download;
{$mode objfpc}{$H+}
uses cthreads, Classes, SysUtils, blcksock, cu_vodata, u_voconstant;
type
  TFixtureServer = class(TThread)
  private
    Listener: TTCPBlockSocket;
    Body: string;
  protected
    procedure Execute; override;
  public
    Port: Integer;
    Request, ErrorText: string;
    constructor Create(const Fixture: string);
    destructor Destroy; override;
  end;
  TObserver = class
    Columns, Rows: Integer;
    procedure OnColumns(Sender: TObject);
    procedure OnRow(Sender: TObject);
  end;
constructor TFixtureServer.Create(const Fixture: string);
var Input: TStringStream;
begin
  inherited Create(True);
  Input := TStringStream.Create('');
  try Input.LoadFromFile(Fixture); Body := Input.DataString; finally Input.Free; end;
  Listener := TTCPBlockSocket.Create;
  Listener.Bind('127.0.0.1', '0');
  Listener.Listen;
  if Listener.LastError <> 0 then raise Exception.Create('fixture listener failed');
  Port := Listener.GetLocalSinPort;
  if Port <= 0 then raise Exception.Create('fixture listener has no port');
end;
destructor TFixtureServer.Destroy;
begin WaitFor; Listener.Free; inherited Destroy; end;
procedure TFixtureServer.Execute;
var Peer: TTCPBlockSocket; Line: string; Headers: Integer;
begin
  Peer := TTCPBlockSocket.Create;
  try
    try
      if not Listener.CanRead(15000) then raise Exception.Create('fixture request timeout');
      Peer.Socket := Listener.Accept;
      Request := Peer.RecvString(5000);
      Headers := 0;
      repeat
        Line := Peer.RecvString(5000);
        Inc(Headers);
        if (Peer.LastError <> 0) or (Headers > 100) then raise Exception.Create('fixture request headers failed');
      until Line = '';
      Peer.SendString('HTTP/1.0 200 OK' + #13#10 +
        'Content-Type: application/x-votable+xml' + #13#10 +
        'Content-Length: ' + IntToStr(Length(Body)) + #13#10 +
        'Connection: close' + #13#10#13#10 + Body);
      if Peer.LastError <> 0 then raise Exception.Create('fixture response failed');
    except on E: Exception do ErrorText := E.Message; end;
  finally Peer.Free; end;
end;
procedure TObserver.OnColumns(Sender: TObject);
begin Columns := TVO_TableData(Sender).Cols; end;
procedure TObserver.OnRow(Sender: TObject);
begin Inc(Rows); end;
procedure Require(OK: Boolean; const LabelText: string);
begin if not OK then raise Exception.Create('FAILED: VO download ' + LabelText); end;
var Server: TFixtureServer; Table: TVO_TableData; Observer: TObserver;
    Original, Downloaded: TStringStream;
begin
  Require(ParamCount = 2, 'fixture and cache directory required');
  ForceDirectories(ParamStr(2));
  Server := TFixtureServer.Create(ParamStr(1));
  Observer := TObserver.Create;
  Table := TVO_TableData.Create(nil);
  Original := TStringStream.Create('');
  Downloaded := TStringStream.Create('');
  try
    Server.Start;
    Table.CachePath := ParamStr(2);
    Table.BaseUrl := 'http://127.0.0.1:' + IntToStr(Server.Port) + '/catalog?';
    Table.vo_type := ConeSearch;
    Table.Ra := 12.5;
    Table.Dec := -3.25;
    Table.onColsDef := @Observer.OnColumns;
    Table.onDataRow := @Observer.OnRow;
    Table.GetData('fixture', 'star', True);
    Server.WaitFor;
    Require(Server.ErrorText = '', 'HTTP fixture server: ' + Server.ErrorText);
    Require(Pos('GET /catalog?RA=12.500000&DEC=-3.250000&SR=', Server.Request) = 1, 'real client query');
    Require(Table.LastErr = '', 'real client HTTP status: ' + Table.LastErr);
    Require(Observer.Columns = 16, 'downloaded columns');
    Require(Observer.Rows = 14, 'downloaded rows');
    Original.LoadFromFile(ParamStr(1));
    Downloaded.LoadFromFile(IncludeTrailingPathDelimiter(ParamStr(2)) + Table.Datafile);
    Require(Original.DataString = Downloaded.DataString, 'downloaded fixture bytes');
    WriteLn('CATOASTRO_VO_DOWNLOAD_TEST result=pass checks=6 columns=16 rows=14 transport=loopback-http');
  finally Downloaded.Free; Original.Free; Table.Free; Observer.Free; Server.Free; end;
end.
