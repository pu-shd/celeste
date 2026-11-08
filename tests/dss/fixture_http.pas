// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
unit fixture_http;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, blcksock;
type
  TFixtureServer = class(TThread)
  private
    Listener: TTCPBlockSocket;
    Body: string;
  protected
    procedure Execute; override;
  public
    Port: Integer;
    Request, HeadRequest, ErrorText: string;
    Requests: Integer;
    constructor Create(const Fixture: string);
    destructor Destroy; override;
  end;
implementation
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
var Peer: TTCPBlockSocket; Line, Response: string; Headers, Index: Integer;
begin
  Peer := TTCPBlockSocket.Create;
  try
    try
      for Index := 0 to 1 do begin
        if not Listener.CanRead(15000) then raise Exception.Create('fixture request timeout');
        Peer.Socket := Listener.Accept;
        Request := Peer.RecvString(5000);
        Inc(Requests);
        if Index = 0 then begin
          HeadRequest := Request;
          if Pos('HEAD ', Request) <> 1 then raise Exception.Create('expected HEAD preflight');
        end
        else if Pos('GET ', Request) <> 1 then raise Exception.Create('expected GET download');
        Headers := 0;
        repeat
          Line := Peer.RecvString(5000);
          Inc(Headers);
          if (Peer.LastError <> 0) or (Headers > 100) then raise Exception.Create('fixture request headers failed');
        until Line = '';
        Response := 'HTTP/1.0 200 OK' + #13#10 +
          'Content-Type: application/octet-stream' + #13#10 +
          'Content-Length: ' + IntToStr(Length(Body)) + #13#10 +
          'Connection: close' + #13#10#13#10;
        if Index = 1 then Response := Response + Body;
        Peer.SendString(Response);
        if Peer.LastError <> 0 then raise Exception.Create('fixture response failed');
        Peer.CloseSocket;
      end;
    except on E: Exception do ErrorText := E.Message; end;
  finally Peer.Free; end;
end;
end.
