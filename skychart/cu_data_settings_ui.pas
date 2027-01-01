// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_data_settings_ui;

{ Settings > Data, the proxy in Settings > Network, and SAMP in Settings >
  Sharing, on macOS. They replace Chart > Update and the SAMP page of Telescope
  Settings, which stay on other systems.

  The Data pane and the proxy are laid out by SwiftUI over a Chart > Update
  page that is never shown, so its preset buttons and rules stay as they
  are. The page edits its own copy of the configuration. Each time the
  Settings window opens, the copy is read again from the running
  configuration, and a timer copies back any change made on the page, only
  to the fields these panes hold (cu_data_settings), then writes them to the
  configuration file. SAMP's choices are set in the running configuration
  and written at once.

  The main form sets Main to its configuration and Save to the procedure
  that writes one [main] key. }

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

interface

uses Classes, u_constant;

type
  PConfMain = ^Tconf_main;
  TDataSettingsSave = procedure(const Key, Value: string) of object;

  TDataSettingsLinks = record
    { The running configuration's field: the object it holds may change. }
    Main: PConfMain;
    Save: TDataSettingsSave;
    { Data > Data Status. }
    ShowDataStatus: TNotifyEvent;
    { After a SAMP choice changes, to tell a connected hub. }
    SampChanged: TNotifyEvent;
    { After one of Appearance's chart choices changes, by key, to apply it. }
    DisplayChanged: TDataSettingsSave;
  end;

resourcestring
  rsNightVisionRed = 'Red';
  rsNightVisionOrange = 'Orange';
  rsAnimSizeChart = 'Chart Size';
  rsAnimSizeOther = 'Other Size';

var
  DataSettings: TDataSettingsLinks;

{ Reads the page again from the running configuration, making it first, and
  returns its controls for SwiftUI; nil without a configuration. }
function DataSettingsControls: Pointer;
{ Copies a change made on the page to the running configuration and the
  configuration file. The timer does it three times a second. }
procedure SyncDataSettings;
{ The chart in front, for the menu bar icon's panel: its name and its
  details, one per line. The first call shows the icon if Settings >
  Appearance turned it on. }
procedure ShowChartStatus(const Title, Details: string);

implementation

uses SysUtils, IniFiles, ExtCtrls, Forms, CocoaAll, pu_config_internet, pu_getdss, cu_native_setup,
  cu_chart_status,
  cu_data_settings, cu_network_settings, cu_sparkle_updates, cu_app_settings;

type
  TDataSettingsPage = class
  private
    FForm: Tf_configinternet;
    FControls: TSetupControls;
    FTarget: NSObject;
    FTimer: TTimer;
    FApplied: string;
    { Set once the page has been read from the running configuration: until
      then it holds nothing to copy back. }
    FLoaded: Boolean;
    procedure Tick(Sender: TObject);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Reload;
    procedure Sync;
  end;

var
  Page: TDataSettingsPage;

constructor TDataSettingsPage.Create;
begin
  inherited Create;
  FForm := Tf_configinternet.Create(nil);
  FTarget := NativeSetupTarget(FForm.f_config_internet1, FForm.f_config_internet1, FControls);
  FTimer := TTimer.Create(nil);
  FTimer.Interval := 300;
  FTimer.OnTimer := @Tick;
end;

destructor TDataSettingsPage.Destroy;
begin
  FTimer.Free;
  if FTarget <> nil then
    FTarget.release;
  FControls.Free;
  FForm.Free;
  inherited Destroy;
end;

procedure TDataSettingsPage.Tick(Sender: TObject);
begin
  Sync;
end;

procedure TDataSettingsPage.Sync;
var
  State: string;
  Ini: TMemIniFile;
  Main: Tconf_main;
begin
  if not FLoaded or (DataSettings.Main = nil) or (DataSettings.Main^ = nil) or
    (f_getdss = nil) then
    Exit;
  with FForm.f_config_internet1 do
    State := DataSettingsState(cmain, cdss);
  if State = FApplied then
    Exit;
  FApplied := State;
  Main := DataSettings.Main^;
  with FForm.f_config_internet1 do
    CopyDataSettings(cmain, Main, cdss, f_getdss.cfgdss);
  // Kept even if Celeste is later quit without saving, as in the other panes.
  try
    Ini := TMemIniFile.Create(Configfile);
    try
      WriteDataSettings(Ini, Main, f_getdss.cfgdss);
      Ini.UpdateFile;
    finally
      Ini.Free;
    end;
  except
    on E: Exception do
      WriteLn(StdErr, 'Settings: could not save the data settings: ', E.Message);
  end;
end;

procedure TDataSettingsPage.Reload;
begin
  // A change not copied yet is kept before the page is read again.
  Sync;
  with FForm.f_config_internet1 do
  begin
    cmain.Assign(DataSettings.Main^);
    cdss.Assign(f_getdss.cfgdss);
    Init;
    FApplied := DataSettingsState(cmain, cdss);
  end;
  FLoaded := True;
  FTimer.Enabled := True;
end;

function DataSettingsControls: Pointer;
begin
  Result := nil;
  if (DataSettings.Main = nil) or (DataSettings.Main^ = nil) or (f_getdss = nil) then
    Exit;
  if Page = nil then
    Page := TDataSettingsPage.Create;
  Page.Reload;
  Result := Page.FTarget;
end;

procedure SyncDataSettings;
begin
  if Page <> nil then
    Page.Sync;
end;

function SampFlag(const Key: string): Boolean;
begin
  Result := (DataSettings.Main <> nil) and (DataSettings.Main^ <> nil) and
    SampFlagOf(DataSettings.Main^, Key);
end;

function SampFlagAvailable(const Key: string): Boolean;
begin
  Result := (DataSettings.Main <> nil) and (DataSettings.Main^ <> nil) and
    SampFlagEnabled(DataSettings.Main^, Key);
end;

procedure SetSampFlag(const Key: string; Value: Boolean);
begin
  if (DataSettings.Main = nil) or (DataSettings.Main^ = nil) then
    Exit;
  if not SetSampFlagOf(DataSettings.Main^, Key, Value) then
    Exit;
  if Assigned(DataSettings.Save) then
    DataSettings.Save(SampConfigKey(Key), BoolToStr(Value, '1', '0'));
  if Assigned(DataSettings.SampChanged) then
    DataSettings.SampChanged(nil);
end;

function HasMain: Boolean;
begin
  Result := (DataSettings.Main <> nil) and (DataSettings.Main^ <> nil);
end;

procedure Changed(const ConfigKey, Value, Key: string);
begin
  if Assigned(DataSettings.Save) then
    DataSettings.Save(ConfigKey, Value);
  if Assigned(DataSettings.DisplayChanged) then
    DataSettings.DisplayChanged(Key, Value);
end;

var
  ChartStatusLoaded: Boolean = False;

{ Shows the menu bar icon once, as the configuration file says. }
procedure LoadChartStatus;
var
  Ini: TMemIniFile;
begin
  if ChartStatusLoaded then
    Exit;
  ChartStatusLoaded := True;
  try
    Ini := TMemIniFile.Create(Configfile);
    try
      SetChartStatusShown(MenuBarIconIn(Ini));
    finally
      Ini.Free;
    end;
  except
    on E: Exception do
      WriteLn(StdErr, 'Settings: could not read the menu bar icon: ', E.Message);
  end;
end;

procedure ShowChartStatus(const Title, Details: string);
begin
  LoadChartStatus;
  UpdateChartStatus(Title, Details);
end;

{ Writes one key of the configuration file, as the other panes do. }
procedure SaveSetting(const Section, Key, Value: string);
var
  Ini: TMemIniFile;
begin
  try
    Ini := TMemIniFile.Create(Configfile);
    try
      Ini.WriteString(Section, Key, Value);
      Ini.UpdateFile;
    finally
      Ini.Free;
    end;
  except
    on E: Exception do
      WriteLn(StdErr, 'Settings: could not save ', Key, ': ', E.Message);
  end;
end;

function DisplayFlag(const Key: string): Boolean;
begin
  if Key = 'menuBarIcon' then
  begin
    LoadChartStatus;
    Exit(ChartStatusShown);
  end;
  if (Key = 'archive') or (Key = 'archivePrompt') then
    Result := (f_getdss <> nil) and ArchiveFlagOf(f_getdss.cfgdss, Key)
  else
    Result := HasMain and DisplayFlagOf(DataSettings.Main^, Key);
end;

procedure SetDisplayFlag(const Key: string; Value: Boolean);
begin
  if Key = 'menuBarIcon' then
  begin
    LoadChartStatus;
    SetChartStatusShown(Value);
    // The charts redraw, which gives the panel the chart in front.
    Changed(MenuBarIconConfigKey, BoolToStr(Value, '1', '0'), Key);
  end
  else if (f_getdss <> nil) and SetArchiveFlagOf(f_getdss.cfgdss, Key, Value) then
    SaveSetting('dss', 'dss' + LowerCase(Key), BoolToStr(Value, '1', '0'))
  else if HasMain and SetDisplayFlagOf(DataSettings.Main^, Key, Value) then
    Changed(DisplayConfigKey(Key), BoolToStr(Value, '1', '0'), Key);
end;

function TextSetting(const Key: string): string;
begin
  if HasMain and (f_getdss <> nil) then
    Result := SettingTextOf(DataSettings.Main^, f_getdss.cfgdss, Key)
  else
    Result := '';
end;

function UseTextSetting(const Key, Value: string): string;
var
  Section, ConfigKey, Stored: string;
begin
  if not HasMain or (f_getdss = nil) then
    Exit(rsSettingUnknown);
  Result := UseSettingTextOf(DataSettings.Main^, f_getdss.cfgdss, Key, Value, Section,
    ConfigKey, Stored);
  if Result = '' then
    SaveSetting(Section, ConfigKey, Stored);
end;

function DisplayChoices(const Key: string): string;
begin
  if Key = 'theme' then
    Result := ThemeNamesIn(IncludeTrailingPathDelimiter(appdir) + 'data' + PathDelim + 'Themes')
  else if Key = 'nightColor' then
    Result := rsNightVisionRed + #10 + rsNightVisionOrange
  else if Key = 'animSize' then
    Result := rsAnimSizeChart + #10'VGA'#10'WVGA'#10'HD 720'#10'HD 1080'#10 + rsAnimSizeOther
  else
    Result := '';
end;

function DisplayChoice(const Key: string): Integer;
begin
  Result := -1;
  if not HasMain then
    Exit;
  if Key = 'theme' then
    Result := LineIndex(DisplayChoices(Key), DataSettings.Main^.ThemeName)
  else if Key = 'nightColor' then
    Result := DataSettings.Main^.NightColor
  else if Key = 'animSize' then
    Result := DataSettings.Main^.AnimSize;
end;

procedure SetDisplayChoice(const Key: string; Value: Integer);
var
  Name: string;
begin
  if not HasMain then
    Exit;
  if Key = 'theme' then
  begin
    Name := LineAt(DisplayChoices(Key), Value);
    if (Name = '') or (Name = DataSettings.Main^.ThemeName) then
      Exit;
    DataSettings.Main^.ThemeName := Name;
    Changed('Theme', Name, Key);
  end
  else if (Key = 'nightColor') and (Value >= 0) and (Value < NightColorCount) and
    (Value <> DataSettings.Main^.NightColor) then
  begin
    DataSettings.Main^.NightColor := Value;
    Changed('NightColor', IntToStr(Value), Key);
  end
  else if (Key = 'animSize') and (Value >= 0) and (Value < AnimSizeCount) then
  begin
    DataSettings.Main^.AnimSize := Value;
    SaveSetting('main', 'AnimSize', IntToStr(Value));
  end;
end;

procedure ShowDataStatus;
begin
  if Assigned(DataSettings.ShowDataStatus) then
    DataSettings.ShowDataStatus(nil);
end;

initialization
  DataControlsHandler := @DataSettingsControls;
  DataStatusHandler := @ShowDataStatus;
  NetworkSampHandlers.Flag := @SampFlag;
  NetworkSampHandlers.Available := @SampFlagAvailable;
  NetworkSampHandlers.SetFlag := @SetSampFlag;
  SettingHandlers.Flag := @DisplayFlag;
  SettingHandlers.SetFlag := @SetDisplayFlag;
  SettingHandlers.Choices := @DisplayChoices;
  SettingHandlers.Choice := @DisplayChoice;
  SettingHandlers.SetChoice := @SetDisplayChoice;
  SettingHandlers.Text := @TextSetting;
  SettingHandlers.UseText := @UseTextSetting;

finalization
  FreeAndNil(Page);

end.
