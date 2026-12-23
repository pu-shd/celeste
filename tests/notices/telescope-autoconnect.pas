// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program TelescopeAutoconnect;

{ On macOS, Connect automatically on startup is offered only for the
  telescope setup that last connected (cu_telescope_autoconnect.pas). These
  checks guard that:
  - a fresh setup, even Celeste's default INDI simulator, is not ready until
    it connects;
  - a connection remembers its setup, once, and tells the main form to save
    it; connecting the same setup again saves nothing;
  - changing the interface, or the driver, server or device of the one in
    use, makes the setup not ready again, and changing it back makes it
    ready; changing another interface's fields does not matter;
  - a manual mount is never ready and is never remembered;
  - a chart connects at startup only when turned on and ready;
  - a setup read back from skychart.ini is ready as before;
  - Telescope Connection's check box is available only when ready, and shows
    the option off while it is not, keeping the chart's value and without
    running its OnChange, which would store what it shows;
  - Settings > General follows the active chart: it cannot turn the option
    on for a telescope that is not ready, but can always turn it off. }

{$mode objfpc}{$H+}

uses Interfaces, Classes, SysUtils, Forms, StdCtrls, u_constant, cu_telescope_autoconnect;

var
  Checks: Integer = 0;

procedure Check(Condition: Boolean; const Description: string);
begin
  if not Condition then
  begin
    WriteLn(StdErr, 'FAIL: ', Description);
    Halt(1);
  end;
  Inc(Checks);
end;

type
  TSaver = class
    Saves: Integer;
    procedure Save;
  end;

  TChart = class
    Config: Tconf_skychart;
    Changes, Sets: Integer;
    LastSet: Boolean;
    function Active: Tconf_skychart;
    procedure Apply(Value: Boolean);
    procedure BoxChange(Sender: TObject);
  end;

procedure TSaver.Save;
begin
  Inc(Saves);
end;

function TChart.Active: Tconf_skychart;
begin
  Result := Config;
end;

procedure TChart.Apply(Value: Boolean);
begin
  Inc(Sets);
  LastSet := Value;
  Config.TelescopeAutoconnect := Value;
end;

procedure TChart.BoxChange(Sender: TObject);
begin
  Inc(Changes);
end;

var
  Config: Tconf_skychart;
  Saver: TSaver;
  Saved: string;

procedure CheckBoxAndSettings;
var
  Form: TForm;
  Box: TCheckBox;
  Chart: TChart;
begin
  Form := TForm.CreateNew(nil);
  Chart := TChart.Create;
  try
    Chart.Config := Config;
    Box := TCheckBox.Create(Form);
    Box.Parent := Form;
    Box.OnChange := @Chart.BoxChange;
    ActiveTelescopeConfig := @Chart.Active;
    OnSetTelescopeAutoconnect := @Chart.Apply;

    // Config is the Alpaca mount that connected last, turned on.
    Config.TelescopeAutoconnect := True;
    ShowAutoconnect(Box, Config);
    Check(Box.Enabled and Box.Checked, 'a ready setup''s box is available and shows the option');
    Check(StartupAutoconnectAvailable and StartupAutoconnect,
      'Settings shows the option for the active chart''s ready setup');

    Config.AlpacaDevice := 3;
    ShowAutoconnect(Box, Config);
    Check(not Box.Enabled and not Box.Checked, 'a changed setup''s box is unavailable and off');
    Check(Config.TelescopeAutoconnect, 'showing it off keeps the chart''s value');
    Check(Chart.Changes = 0, 'showing the option runs no OnChange');
    Check(not StartupAutoconnectAvailable and not StartupAutoconnect,
      'Settings shows the option unavailable and off for a changed setup');
    SetStartupAutoconnect(True);
    Check(Chart.Sets = 0, 'Settings cannot turn it on for a setup that is not ready');
    SetStartupAutoconnect(False);
    Check((Chart.Sets = 1) and not Chart.LastSet and not Config.TelescopeAutoconnect,
      'Settings can always turn it off');

    Config.AlpacaDevice := 0;
    ShowAutoconnect(Box, Config);
    Check(Box.Enabled and not Box.Checked, 'ready again, the box is available, and off as set');
    SetStartupAutoconnect(True);
    Check((Chart.Sets = 2) and Chart.LastSet and StartupAutoconnect,
      'Settings turns it on for a ready setup');
    ShowAutoconnect(Box, Config);
    Check(Box.Checked and (Chart.Changes = 0), 'the box follows Settings, quietly');

    ActiveTelescopeConfig := nil;
    Check(not StartupAutoconnectAvailable and not StartupAutoconnect,
      'with no chart, Settings offers nothing');
    ShowAutoconnect(nil, Config);
    Check(True, 'a missing box is safe');
  finally
    ActiveTelescopeConfig := nil;
    OnSetTelescopeAutoconnect := nil;
    Chart.Free;
    Form.Free;
  end;
end;

begin
  Application.Initialize;
  Config := Tconf_skychart.Create;
  Saver := TSaver.Create;
  try
    OnTelescopeConnected := @Saver.Save;
    Config.ManualTelescope := False;
    Config.TelescopeInterface := 2;
    Config.IndiServerHost := 'localhost';
    Config.IndiServerPort := '7624';
    Config.IndiDevice := 'Telescope Simulator';
    Config.TelescopeAutoconnect := True;
    Check(not AutoconnectReady(Config), 'a setup that never connected is not ready');
    Check(not AutoconnectAtStartup(Config), 'nor does it connect at startup, though turned on');

    TelescopeConnected(Config);
    Check(AutoconnectReady(Config), 'a setup that connected is ready');
    Check(Saver.Saves = 1, 'connecting tells the main form to save the setup');
    Check(AutoconnectAtStartup(Config), 'turned on and ready, it connects at startup');
    TelescopeConnected(Config);
    Check(Saver.Saves = 1, 'connecting the same setup again saves nothing');

    Config.TelescopeAutoconnect := False;
    Check(not AutoconnectAtStartup(Config), 'turned off, it does not connect at startup');
    Config.TelescopeAutoconnect := True;

    Config.IndiDevice := 'EQMod Mount';
    Check(not AutoconnectReady(Config), 'another device is not ready');
    Config.IndiDevice := 'Telescope Simulator';
    Config.IndiServerHost := 'mount.local';
    Check(not AutoconnectReady(Config), 'another server is not ready');
    Config.IndiServerHost := 'localhost';
    Config.IndiServerPort := '7625';
    Check(not AutoconnectReady(Config), 'another port is not ready');
    Config.IndiServerPort := '7624';
    Check(AutoconnectReady(Config), 'the setup changed back is ready again');

    Config.AlpacaHost := 'elsewhere';
    Config.AscomDevice := 'ASCOM.Simulator.Telescope';
    Check(AutoconnectReady(Config), 'another interface''s fields do not matter');
    Config.TelescopeInterface := 1;
    Check(not AutoconnectReady(Config), 'another interface is not ready');
    Config.TelescopeInterface := 2;

    Config.ManualTelescope := True;
    Check(TelescopeSetupKey(Config) = '', 'a manual mount names no setup');
    Check(not AutoconnectReady(Config), 'a manual mount is never ready');
    Saved := ConnectedTelescope;
    TelescopeConnected(Config);
    Check((ConnectedTelescope = Saved) and (Saver.Saves = 1), 'a manual mount is not remembered');
    Config.ManualTelescope := False;

    Config.TelescopeInterface := 1;
    Config.AlpacaProtocol := 0;
    Config.AlpacaHost := '192.168.1.20';
    Config.AlpacaPort := 11111;
    Config.AlpacaDevice := 0;
    TelescopeConnected(Config);
    Check(AutoconnectReady(Config) and (Saver.Saves = 2), 'an Alpaca mount that connected is ready');
    Config.AlpacaDevice := 1;
    Check(not AutoconnectReady(Config), 'another Alpaca device is not ready');
    Config.AlpacaDevice := 0;
    Config.TelescopeInterface := 2;
    Check(not AutoconnectReady(Config), 'only the setup that last connected is ready');

    Config.TelescopeInterface := 1;
    Saved := ConnectedTelescope;
    LoadConnectedTelescope('');
    Check(not AutoconnectReady(Config), 'with nothing read back, nothing is ready');
    LoadConnectedTelescope(Saved);
    Check(AutoconnectReady(Config) and (Saver.Saves = 2),
      'a setup read back is ready, and reading it saves nothing');

    CheckBoxAndSettings;
  finally
    OnTelescopeConnected := nil;
    Saver.Free;
    Config.Free;
  end;
  WriteLn('PASS: ', Checks, ' telescope autoconnect checks');
end.
