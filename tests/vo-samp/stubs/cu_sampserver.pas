// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
unit cu_sampserver;

{$mode objfpc}{$H+}

// Test transport boundary: deliver recorded XML to the real client's registered
// notification callback. No thread, socket, hub profile or credentials exist.
interface

uses Classes, SysUtils;

type
  TProcessNotification = function(Data: TMemoryStream): Boolean of object;
  TTCPHttpDaemon = class
  private
    FNotification: TProcessNotification;
    FStopped: Boolean;
    FListenPort: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Terminate;
    function Deliver(const XML: string): Boolean;
    property ListenPort: Integer read FListenPort;
    property onProcessNotification: TProcessNotification read FNotification write FNotification;
    property Stopped: Boolean read FStopped;
  end;

var CurrentStubDaemon: TTCPHttpDaemon;

implementation

constructor TTCPHttpDaemon.Create;
begin
  inherited Create;
  if CurrentStubDaemon <> nil then
    raise Exception.Create('FAILED: duplicate fixture daemon');
  CurrentStubDaemon := Self;
end;

destructor TTCPHttpDaemon.Destroy;
begin
  if CurrentStubDaemon = Self then CurrentStubDaemon := nil;
  inherited Destroy;
end;

procedure TTCPHttpDaemon.Terminate;
begin
  FStopped := True;
end;

function TTCPHttpDaemon.Deliver(const XML: string): Boolean;
var Data: TMemoryStream;
begin
  if FStopped or not Assigned(FNotification) then
    raise Exception.Create('FAILED: notification transport is unavailable');
  Data := TMemoryStream.Create;
  try
    if Length(XML) > 0 then Data.WriteBuffer(XML[1], Length(XML));
    Data.Position := 0;
    Result := FNotification(Data);
  finally
    Data.Free;
  end;
end;

end.
