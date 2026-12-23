// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_telescope_autoconnect;

{ On macOS, Connect automatically on startup can be turned on only for a
  telescope that has connected: the telescope setup that last connected is
  remembered, and a chart connects at startup only while its setup is still
  that one. A changed driver, server or interface has to connect once more
  first, so Celeste never connects at startup to a telescope that has never
  worked, such as the INDI simulator its defaults name. A manual mount has
  nothing to connect to.

  Celeste keeps the setup in the [main] section of skychart.ini; the main
  form loads it, and saves it through OnTelescopeConnected. Settings >
  General shows the option for the active chart's telescope, and the main
  form applies it through OnSetTelescopeAutoconnect. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StdCtrls, u_constant;

const
  ConnectedTelescopeKey = 'ConnectedTelescope';

type
  TTelescopeConnected = procedure of object;
  TActiveTelescopeConfig = function: Tconf_skychart of object;
  TSetTelescopeAutoconnect = procedure(Value: Boolean) of object;

var
  OnTelescopeConnected: TTelescopeConnected = nil;
  { The active chart's configuration, for Settings > General. }
  ActiveTelescopeConfig: TActiveTelescopeConfig = nil;
  { Turns Connect automatically on startup on or off. }
  OnSetTelescopeAutoconnect: TSetTelescopeAutoconnect = nil;

{ The telescope setup Config names: its interface and that interface's
  driver, server and device. Empty for a manual mount. }
function TelescopeSetupKey(Config: Tconf_skychart): string;
{ The setup that last connected, as read from skychart.ini. }
procedure LoadConnectedTelescope(const Key: string);
function ConnectedTelescope: string;
{ Config's telescope connected: remembers its setup. }
procedure TelescopeConnected(Config: Tconf_skychart);
{ Whether Config's telescope may connect at startup: it is the setup that
  last connected. }
function AutoconnectReady(Config: Tconf_skychart): Boolean;
{ Whether Config's chart connects at startup: turned on, and ready. }
function AutoconnectAtStartup(Config: Tconf_skychart): Boolean;
{ Shows Config's option in Box: available only when ready, and shown off
  while it is not, without changing Config or running Box's OnChange. }
procedure ShowAutoconnect(Box: TCheckBox; Config: Tconf_skychart);

{ Settings > General, for the active chart's telescope: whether the option
  can be turned on, whether it is on, and turning it on or off. }
function StartupAutoconnectAvailable: Boolean;
function StartupAutoconnect: Boolean;
procedure SetStartupAutoconnect(Value: Boolean);

implementation

var
  FConnected: string = '';

function TelescopeSetupKey(Config: Tconf_skychart): string;
begin
  Result := '';
  if (Config = nil) or Config.ManualTelescope then
    Exit;
  case Config.TelescopeInterface of
    0: Result := 'ascom|' + Config.AscomDevice;
    1: Result := 'alpaca|' + IntToStr(Config.AlpacaProtocol) + '|' + Config.AlpacaHost + '|' +
      IntToStr(Config.AlpacaPort) + '|' + IntToStr(Config.AlpacaDevice);
    2: Result := 'indi|' + Config.IndiServerHost + '|' + Config.IndiServerPort + '|' +
      Config.IndiDevice;
  end;
end;

procedure LoadConnectedTelescope(const Key: string);
begin
  FConnected := Key;
end;

function ConnectedTelescope: string;
begin
  Result := FConnected;
end;

procedure TelescopeConnected(Config: Tconf_skychart);
var
  Key: string;
begin
  Key := TelescopeSetupKey(Config);
  if (Key = '') or (Key = FConnected) then
    Exit;
  FConnected := Key;
  if Assigned(OnTelescopeConnected) then
    OnTelescopeConnected();
end;

function AutoconnectReady(Config: Tconf_skychart): Boolean;
var
  Key: string;
begin
  Key := TelescopeSetupKey(Config);
  Result := (Key <> '') and (Key = FConnected);
end;

function AutoconnectAtStartup(Config: Tconf_skychart): Boolean;
begin
  Result := (Config <> nil) and Config.TelescopeAutoconnect and AutoconnectReady(Config);
end;

procedure ShowAutoconnect(Box: TCheckBox; Config: Tconf_skychart);
var
  Ready, Shown: Boolean;
  Change: TNotifyEvent;
begin
  if Box = nil then
    Exit;
  Ready := AutoconnectReady(Config);
  Shown := AutoconnectAtStartup(Config);
  if Box.Enabled <> Ready then
    Box.Enabled := Ready;
  if Box.Checked <> Shown then
  begin
    Change := Box.OnChange;
    Box.OnChange := nil;
    try
      Box.Checked := Shown;
    finally
      Box.OnChange := Change;
    end;
  end;
end;

function ActiveConfig: Tconf_skychart;
begin
  Result := nil;
  if Assigned(ActiveTelescopeConfig) then
    Result := ActiveTelescopeConfig();
end;

function StartupAutoconnectAvailable: Boolean;
begin
  Result := AutoconnectReady(ActiveConfig);
end;

function StartupAutoconnect: Boolean;
begin
  Result := AutoconnectAtStartup(ActiveConfig);
end;

procedure SetStartupAutoconnect(Value: Boolean);
begin
  if Value and not StartupAutoconnectAvailable then
    Exit;
  if Assigned(OnSetTelescopeAutoconnect) then
    OnSetTelescopeAutoconnect(Value);
end;

end.
