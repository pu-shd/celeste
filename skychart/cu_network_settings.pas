// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_network_settings;

{ The Network pane of the macOS Settings window: the Simbad & Vizier mirror
  and the TCP/IP server. They replace the Simbad, Vizier mirror box of
  Setup > General and its Server page on macOS; other systems keep those.

  The main form owns the values (SesameUrlNum and cfgm.ServerIPaddr,
  ServerIPport, AutostartServer, ServerCoordSys) and assigns the handlers.
  An address or port that the server could not listen on is refused here,
  before it reaches the configuration. As from Setup, server changes take
  effect the next time Celeste opens. The pane also holds the proxy and
  SAMP, which cu_data_settings_ui provides. }

{$mode objfpc}{$H+}

interface

type
  TNetworkText = function: string of object;
  TNetworkSetText = procedure(const Value: string) of object;
  TNetworkNumber = function: Integer of object;
  TNetworkSetNumber = procedure(Value: Integer) of object;
  TNetworkFlag = function: Boolean of object;
  TNetworkSetFlag = procedure(Value: Boolean) of object;

  TNetworkSettingsHandlers = record
    { The mirror names, one per line, in Setup's order. }
    MirrorNames: TNetworkText;
    Mirror: TNetworkNumber;
    SetMirror: TNetworkSetNumber;
    ServerEnabled: TNetworkFlag;
    SetServerEnabled: TNetworkSetFlag;
    ServerAddress: TNetworkText;
    SetServerAddress: TNetworkSetText;
    ServerPort: TNetworkText;
    SetServerPort: TNetworkSetText;
    { 0: force J2000; 1: the chart's coordinate system. }
    ServerCoordinates: TNetworkNumber;
    SetServerCoordinates: TNetworkSetNumber;
  end;

resourcestring
  rsServerAddressInvalid =
    'Enter an IPv4 address, such as 127.0.0.1 for this Mac only.';
  rsServerPortInvalid = 'Enter a port number from 1 to 65535.';
  rsNetworkUnavailable = 'This setting is not available.';

type
  { SAMP's choices by key (cu_data_settings.SampKeys), set by
    cu_data_settings_ui, which saves each change. }
  TSampFlag = function(const Key: string): Boolean;
  TSetSampFlag = procedure(const Key: string; Value: Boolean);

  TNetworkSampHandlers = record
    Flag: TSampFlag;
    { Whether a choice applies: asking first and keeping apply only to
      what is received. }
    Available: TSampFlag;
    SetFlag: TSetSampFlag;
  end;

var
  NetworkSettings: TNetworkSettingsHandlers;
  NetworkSampHandlers: TNetworkSampHandlers;

{ An empty string when Value is an IPv4 address the server can listen on,
  else the reason. }
function ServerAddressProblem(const Value: string): string;
{ An empty string when Value is a TCP port from 1 to 65535, else the reason. }
function ServerPortProblem(const Value: string): string;

function MirrorNames: string;
function MirrorSelection: Integer;
procedure SetMirrorSelection(Index: Integer);
function ServerEnabled: Boolean;
procedure SetServerEnabled(Value: Boolean);
function ServerAddress: string;
{ Saves the address; returns an empty string, or why it was refused. }
function UseServerAddress(const Value: string): string;
function ServerPort: string;
{ Saves the port; returns an empty string, or why it was refused. }
function UseServerPort(const Value: string): string;
function ServerCoordinates: Integer;
procedure SetServerCoordinates(Value: Integer);
procedure ClearNetworkSettings;
function SampFlag(const Key: string): Boolean;
function SampFlagAvailable(const Key: string): Boolean;
procedure SetSampFlag(const Key: string; Value: Boolean);

implementation

uses SysUtils;

function AllDigits(const Value: string): Boolean;
var
  c: Char;
begin
  Result := Value <> '';
  for c in Value do
    if not (c in ['0'..'9']) then Exit(False);
end;

function ServerAddressProblem(const Value: string): string;
var
  Rest, Part: string;
  Dot, Parts: Integer;
begin
  Result := rsServerAddressInvalid;
  Rest := Value;
  Parts := 0;
  repeat
    Dot := Pos('.', Rest);
    if Dot = 0 then
    begin
      Part := Rest;
      Rest := '';
    end
    else
    begin
      Part := Copy(Rest, 1, Dot - 1);
      Rest := Copy(Rest, Dot + 1, MaxInt);
    end;
    Inc(Parts);
    if (not AllDigits(Part)) or (Length(Part) > 3) or (StrToInt(Part) > 255) then Exit;
    // A trailing dot leaves an empty last part, refused above on the next pass.
    if (Dot > 0) and (Rest = '') then Exit;
  until Dot = 0;
  if Parts = 4 then Result := '';
end;

function ServerPortProblem(const Value: string): string;
begin
  if AllDigits(Value) and (Length(Value) <= 5) and (StrToInt(Value) >= 1) and
    (StrToInt(Value) <= 65535) then
    Result := ''
  else
    Result := rsServerPortInvalid;
end;

function MirrorNames: string;
begin
  if Assigned(NetworkSettings.MirrorNames) then
    Result := NetworkSettings.MirrorNames()
  else
    Result := '';
end;

function MirrorCount: Integer;
var
  Names: string;
  c: Char;
begin
  Names := MirrorNames;
  if Names = '' then Exit(0);
  Result := 1;
  for c in Names do
    if c = #10 then Inc(Result);
end;

function MirrorSelection: Integer;
begin
  if Assigned(NetworkSettings.Mirror) then
    Result := NetworkSettings.Mirror()
  else
    Result := 0;
end;

procedure SetMirrorSelection(Index: Integer);
begin
  if Assigned(NetworkSettings.SetMirror) and (Index >= 0) and (Index < MirrorCount) and
    (Index <> MirrorSelection) then
    NetworkSettings.SetMirror(Index);
end;

function ServerEnabled: Boolean;
begin
  Result := Assigned(NetworkSettings.ServerEnabled) and NetworkSettings.ServerEnabled();
end;

procedure SetServerEnabled(Value: Boolean);
begin
  if Assigned(NetworkSettings.SetServerEnabled) and (Value <> ServerEnabled) then
    NetworkSettings.SetServerEnabled(Value);
end;

function ServerAddress: string;
begin
  if Assigned(NetworkSettings.ServerAddress) then
    Result := NetworkSettings.ServerAddress()
  else
    Result := '';
end;

function UseServerAddress(const Value: string): string;
var
  Address: string;
begin
  Address := Trim(Value);
  Result := ServerAddressProblem(Address);
  if Result <> '' then Exit;
  if not Assigned(NetworkSettings.SetServerAddress) then Exit(rsNetworkUnavailable);
  if Address <> ServerAddress then NetworkSettings.SetServerAddress(Address);
end;

function ServerPort: string;
begin
  if Assigned(NetworkSettings.ServerPort) then
    Result := NetworkSettings.ServerPort()
  else
    Result := '';
end;

function UseServerPort(const Value: string): string;
var
  Port: string;
begin
  Port := Trim(Value);
  Result := ServerPortProblem(Port);
  if Result <> '' then Exit;
  // Store the number as written by Setup, without leading zeros.
  Port := IntToStr(StrToInt(Port));
  if not Assigned(NetworkSettings.SetServerPort) then Exit(rsNetworkUnavailable);
  if Port <> ServerPort then NetworkSettings.SetServerPort(Port);
end;

function ServerCoordinates: Integer;
begin
  if Assigned(NetworkSettings.ServerCoordinates) then
    Result := NetworkSettings.ServerCoordinates()
  else
    Result := 0;
end;

procedure SetServerCoordinates(Value: Integer);
begin
  if Assigned(NetworkSettings.SetServerCoordinates) and (Value in [0, 1]) and
    (Value <> ServerCoordinates) then
    NetworkSettings.SetServerCoordinates(Value);
end;

procedure ClearNetworkSettings;
begin
  NetworkSettings := Default(TNetworkSettingsHandlers);
end;

function SampFlag(const Key: string): Boolean;
begin
  Result := Assigned(NetworkSampHandlers.Flag) and NetworkSampHandlers.Flag(Key);
end;

function SampFlagAvailable(const Key: string): Boolean;
begin
  Result := Assigned(NetworkSampHandlers.Available) and NetworkSampHandlers.Available(Key);
end;

procedure SetSampFlag(const Key: string; Value: Boolean);
begin
  if Assigned(NetworkSampHandlers.SetFlag) then
    NetworkSampHandlers.SetFlag(Key, Value);
end;

end.
