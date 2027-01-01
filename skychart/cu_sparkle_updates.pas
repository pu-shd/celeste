// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_sparkle_updates;

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

interface

resourcestring
  rsCheckForUpdates = 'Check for Updates';

procedure StartSparkleUpdates;
function CheckForSparkleUpdates: Boolean;
procedure ShowSparkleSettings;
{ Shows the SwiftUI Settings window at a pane; False without it. }
function ShowSparkleSettingsPane(Pane: Integer): Boolean;

const
  { Settings panes by their place in the toolbar. }
  SettingsGeneralPane = 0;
  SettingsDataPane = 2;
  SettingsNetworkPane = 3;
  SettingsSharingPane = 4;

type
  { Readies Settings > Data's page; returns its CDCSetupControls, or nil. }
  TDataControlsHandler = function: Pointer;
  TDataStatusHandler = procedure;

var
  { Set by cu_data_settings_ui, which other programs leave out. }
  DataControlsHandler: TDataControlsHandler = nil;
  DataStatusHandler: TDataStatusHandler = nil;

implementation

uses CocoaAll, SysUtils, cu_branding, cu_mac_appearance, cu_update_downloads,
  cu_swift_settings, cu_general_settings, cu_advanced_settings, cu_language_settings,
  cu_network_settings, cu_telescope_autoconnect, cu_app_settings, u_translation;

resourcestring
  rsAppearanceLight = 'Light';
  rsAppearanceDark = 'Dark';
  rsAppearanceAuto = 'Auto';

type
  NSObjectClass = class of NSObject;
  TCelesteSettingsWindowClass = class of TCelesteSettingsWindow;
  TSparkleUpdater = objcclass external name 'SPUUpdater' (NSObject)
    function automaticallyChecksForUpdates: ObjCBOOL; message 'automaticallyChecksForUpdates';
    procedure setAutomaticallyChecksForUpdates(Enabled: ObjCBOOL);
      message 'setAutomaticallyChecksForUpdates:';
  end;
  TSparkleController = objcclass external name 'SPUStandardUpdaterController' (NSObject)
    function initWithStartingUpdater(StartUpdater: ObjCBOOL;
      UpdaterDelegate, UserDriverDelegate: id): id;
      message 'initWithStartingUpdater:updaterDelegate:userDriverDelegate:';
    procedure checkForUpdates(Sender: id); message 'checkForUpdates:';
    function updater: TSparkleUpdater; message 'updater';
  end;
  TSparkleUpdateItem = objcclass external name 'SUAppcastItem' (NSObject)
    function displayVersionString: NSString; message 'displayVersionString';
  end;
  TSparkleSettingsTarget = objcclass(NSObject, TCelesteSettingsActions)
    function appearanceSelection: NSInteger; message 'appearanceSelection';
    procedure setAppearanceSelection(Value: NSInteger); message 'setAppearanceSelection:';
    function updatesAvailable: ObjCBOOL; message 'updatesAvailable';
    function automaticChecksEnabled: ObjCBOOL; message 'automaticChecksEnabled';
    procedure setAutomaticChecksEnabled(Value: ObjCBOOL); message 'setAutomaticChecksEnabled:';
    function automaticDownloadsEnabled: ObjCBOOL; message 'automaticDownloadsEnabled';
    procedure setAutomaticDownloadsEnabled(Value: ObjCBOOL); message 'setAutomaticDownloadsEnabled:';
    function promptsToSaveOnExit: ObjCBOOL; message 'promptsToSaveOnExit';
    procedure setPromptsToSaveOnExit(Value: ObjCBOOL); message 'setPromptsToSaveOnExit:';
    function nativeKeyboardShortcuts: ObjCBOOL; message 'nativeKeyboardShortcuts';
    procedure setNativeKeyboardShortcuts(Value: ObjCBOOL); message 'setNativeKeyboardShortcuts:';
    function promptsToSaveOnChartClose: ObjCBOOL; message 'promptsToSaveOnChartClose';
    procedure setPromptsToSaveOnChartClose(Value: ObjCBOOL); message 'setPromptsToSaveOnChartClose:';
    function telescopeAutoconnectAvailable: ObjCBOOL; message 'telescopeAutoconnectAvailable';
    function telescopeAutoconnect: ObjCBOOL; message 'telescopeAutoconnect';
    procedure setTelescopeAutoconnect(Value: ObjCBOOL); message 'setTelescopeAutoconnect:';
    procedure checkForUpdates; message 'checkForUpdates';
    function databaseFile: NSString; message 'databaseFile';
    function useDatabaseFile(Path: NSString): NSString; message 'useDatabaseFile:';
    function checkDatabase: NSString; message 'checkDatabase';
    function personalDataFolder: NSString; message 'personalDataFolder';
    function usePersonalDataFolder(Path: NSString): NSString; message 'usePersonalDataFolder:';
    function screenScaling: ObjCBOOL; message 'screenScaling';
    procedure setScreenScaling(Value: ObjCBOOL); message 'setScreenScaling:';
    function languageNames: NSString; message 'languageNames';
    function languageSelection: NSInteger; message 'languageSelection';
    procedure setLanguageSelection(Value: NSInteger); message 'setLanguageSelection:';
    function mirrorNames: NSString; message 'mirrorNames';
    function mirrorSelection: NSInteger; message 'mirrorSelection';
    procedure setMirrorSelection(Value: NSInteger); message 'setMirrorSelection:';
    function serverEnabled: ObjCBOOL; message 'serverEnabled';
    procedure setServerEnabled(Value: ObjCBOOL); message 'setServerEnabled:';
    function serverAddress: NSString; message 'serverAddress';
    function useServerAddress(Value: NSString): NSString; message 'useServerAddress:';
    function serverPort: NSString; message 'serverPort';
    function useServerPort(Value: NSString): NSString; message 'useServerPort:';
    function serverCoordinates: NSInteger; message 'serverCoordinates';
    procedure setServerCoordinates(Value: NSInteger); message 'setServerCoordinates:';
    function sampFlag(Key: NSString): ObjCBOOL; message 'sampFlag:';
    function sampFlagAvailable(Key: NSString): ObjCBOOL; message 'sampFlagAvailable:';
    procedure setSampFlag_key(Value: ObjCBOOL; Key: NSString); message 'setSampFlag:key:';
    procedure showDataStatus; message 'showDataStatus';
    function settingFlag(Key: NSString): ObjCBOOL; message 'settingFlag:';
    procedure setSettingFlag_key(Value: ObjCBOOL; Key: NSString); message 'setSettingFlag:key:';
    function settingChoices(Key: NSString): NSString; message 'settingChoices:';
    function settingChoice(Key: NSString): NSInteger; message 'settingChoice:';
    procedure setSettingChoice_key(Value: NSInteger; Key: NSString); message 'setSettingChoice:key:';
    function settingText(Key: NSString): NSString; message 'settingText:';
    function useSettingText_key(Value, Key: NSString): NSString; message 'useSettingText:key:';
    procedure appearanceChanged(Sender: NSPopUpButton); message 'appearanceChanged:';
    procedure automaticChecksChanged(Sender: NSButton); message 'automaticChecksChanged:';
    procedure automaticDownloadsChanged(Sender: NSButton); message 'automaticDownloadsChanged:';
    procedure checkNow(Sender: NSButton); message 'checkNow:';
    procedure didFindUpdate(Updater: TSparkleUpdater; Item: TSparkleUpdateItem);
      message 'updater:didFindValidUpdate:';
  end;

var
  Controller: TSparkleController;
  SettingsTarget: TSparkleSettingsTarget;
  SwiftSettingsWindow: TCelesteSettingsWindow;
  SettingsWindow: NSWindow;
  AppearanceControl: NSPopUpButton;
  AutoCheck, AutoDownload: NSButton;
  DownloadLocationLabel: NSTextField;

procedure StartSparkleUpdates;
var
  MinimumVersion: NSOperatingSystemVersion;
  Host, Framework: NSBundle;
  FrameworkPath: NSString;
  ControllerClass: NSObjectClass;
begin
  if Controller <> nil then Exit;
  Host := NSBundle.mainBundle;
  if Host.objectForInfoDictionaryKey(NSStr('SUFeedURL')) = nil then Exit;
  MinimumVersion.majorVersion := 12;
  MinimumVersion.minorVersion := 0;
  MinimumVersion.patchVersion := 0;
  if not NSProcessInfo.processInfo.isOperatingSystemAtLeastVersion(MinimumVersion) then Exit;
  FrameworkPath := Host.privateFrameworksPath;
  if FrameworkPath = nil then Exit;
  Framework := NSBundle.bundleWithPath(
    FrameworkPath.stringByAppendingPathComponent(NSStr('Sparkle.framework'))
  );
  if (Framework = nil) or not Framework.load then Exit;
  ControllerClass := NSObjectClass(NSClassFromString(NSStr('SPUStandardUpdaterController')));
  if ControllerClass <> nil then
  begin
    if SettingsTarget = nil then SettingsTarget := TSparkleSettingsTarget.alloc.init;
    Controller := TSparkleController(
      TSparkleController(ControllerClass.alloc).initWithStartingUpdater(True, SettingsTarget, nil)
    );
  end;
end;

function CheckForSparkleUpdates: Boolean;
begin
  StartSparkleUpdates;
  Result := Controller <> nil;
  if Result then Controller.checkForUpdates(nil);
end;

function TSparkleSettingsTarget.appearanceSelection: NSInteger;
begin
  Result := Ord(GetMacAppearance);
end;

procedure TSparkleSettingsTarget.setAppearanceSelection(Value: NSInteger);
begin
  if (Value >= Ord(Low(TMacAppearance))) and (Value <= Ord(High(TMacAppearance))) then
    SetMacAppearance(TMacAppearance(Value));
end;

function TSparkleSettingsTarget.updatesAvailable: ObjCBOOL;
begin
  Result := (Controller <> nil) and (Controller.updater <> nil);
end;

function TSparkleSettingsTarget.automaticChecksEnabled: ObjCBOOL;
begin
  Result := updatesAvailable and Controller.updater.automaticallyChecksForUpdates;
end;

procedure TSparkleSettingsTarget.setAutomaticChecksEnabled(Value: ObjCBOOL);
begin
  if updatesAvailable then
    Controller.updater.setAutomaticallyChecksForUpdates(Value);
end;

function TSparkleSettingsTarget.automaticDownloadsEnabled: ObjCBOOL;
begin
  Result := AutomaticUpdateDownloads;
end;

procedure TSparkleSettingsTarget.setAutomaticDownloadsEnabled(Value: ObjCBOOL);
begin
  SetAutomaticUpdateDownloads(Value);
end;

function TSparkleSettingsTarget.promptsToSaveOnExit: ObjCBOOL;
begin
  Result := PromptSaveOnExit;
end;

procedure TSparkleSettingsTarget.setPromptsToSaveOnExit(Value: ObjCBOOL);
begin
  SetPromptSaveOnExit(Value);
end;

function TSparkleSettingsTarget.nativeKeyboardShortcuts: ObjCBOOL;
begin
  Result := cu_general_settings.NativeKeyboardShortcuts;
end;

procedure TSparkleSettingsTarget.setNativeKeyboardShortcuts(Value: ObjCBOOL);
begin
  cu_general_settings.SetNativeKeyboardShortcuts(Value);
end;

function TSparkleSettingsTarget.promptsToSaveOnChartClose: ObjCBOOL;
begin
  Result := PromptSaveOnChartClose;
end;

procedure TSparkleSettingsTarget.setPromptsToSaveOnChartClose(Value: ObjCBOOL);
begin
  SetPromptSaveOnChartClose(Value);
end;

function TSparkleSettingsTarget.telescopeAutoconnectAvailable: ObjCBOOL;
begin
  Result := StartupAutoconnectAvailable;
end;

function TSparkleSettingsTarget.telescopeAutoconnect: ObjCBOOL;
begin
  Result := StartupAutoconnect;
end;

procedure TSparkleSettingsTarget.setTelescopeAutoconnect(Value: ObjCBOOL);
begin
  SetStartupAutoconnect(Value);
end;

procedure TSparkleSettingsTarget.checkForUpdates;
begin
  if not CheckForSparkleUpdates then
    NSWorkspace.sharedWorkspace.openURL(NSURL.URLWithString(NSStr(ProductReleasesURL)));
end;

{ Text handed to Swift, which keeps its own copy. }
function Text(const Value: string): NSString;
begin
  Result := NSString.stringWithUTF8String(PChar(Value));
  if Result = nil then Result := NSStr('');
end;

function Path(Value: NSString): string;
begin
  if Value = nil then Result := '' else Result := StrPas(Value.UTF8String);
end;

function TSparkleSettingsTarget.databaseFile: NSString;
begin
  Result := Text(cu_advanced_settings.DatabaseFile);
end;

function TSparkleSettingsTarget.useDatabaseFile(Path: NSString): NSString;
begin
  Result := Text(cu_advanced_settings.UseDatabaseFile(cu_sparkle_updates.Path(Path)));
end;

function TSparkleSettingsTarget.checkDatabase: NSString;
begin
  Result := Text(cu_advanced_settings.CheckDatabase);
end;

function TSparkleSettingsTarget.personalDataFolder: NSString;
begin
  Result := Text(cu_advanced_settings.PersonalDataFolder);
end;

function TSparkleSettingsTarget.usePersonalDataFolder(Path: NSString): NSString;
begin
  Result := Text(cu_advanced_settings.UsePersonalDataFolder(cu_sparkle_updates.Path(Path)));
end;

function TSparkleSettingsTarget.screenScaling: ObjCBOOL;
begin
  Result := cu_advanced_settings.ScreenScaling;
end;

procedure TSparkleSettingsTarget.setScreenScaling(Value: ObjCBOOL);
begin
  cu_advanced_settings.SetScreenScaling(Value);
end;

function TSparkleSettingsTarget.languageNames: NSString;
begin
  Result := Text(cu_language_settings.LanguageNames);
end;

function TSparkleSettingsTarget.languageSelection: NSInteger;
begin
  Result := cu_language_settings.LanguageSelection;
end;

procedure TSparkleSettingsTarget.setLanguageSelection(Value: NSInteger);
begin
  cu_language_settings.SetLanguageSelection(Value);
end;

function TSparkleSettingsTarget.mirrorNames: NSString;
begin
  Result := Text(cu_network_settings.MirrorNames);
end;

function TSparkleSettingsTarget.mirrorSelection: NSInteger;
begin
  Result := cu_network_settings.MirrorSelection;
end;

procedure TSparkleSettingsTarget.setMirrorSelection(Value: NSInteger);
begin
  cu_network_settings.SetMirrorSelection(Value);
end;

function TSparkleSettingsTarget.serverEnabled: ObjCBOOL;
begin
  Result := cu_network_settings.ServerEnabled;
end;

procedure TSparkleSettingsTarget.setServerEnabled(Value: ObjCBOOL);
begin
  cu_network_settings.SetServerEnabled(Value);
end;

function TSparkleSettingsTarget.serverAddress: NSString;
begin
  Result := Text(cu_network_settings.ServerAddress);
end;

function TSparkleSettingsTarget.useServerAddress(Value: NSString): NSString;
begin
  Result := Text(cu_network_settings.UseServerAddress(Path(Value)));
end;

function TSparkleSettingsTarget.serverPort: NSString;
begin
  Result := Text(cu_network_settings.ServerPort);
end;

function TSparkleSettingsTarget.useServerPort(Value: NSString): NSString;
begin
  Result := Text(cu_network_settings.UseServerPort(Path(Value)));
end;

function TSparkleSettingsTarget.serverCoordinates: NSInteger;
begin
  Result := cu_network_settings.ServerCoordinates;
end;

procedure TSparkleSettingsTarget.setServerCoordinates(Value: NSInteger);
begin
  cu_network_settings.SetServerCoordinates(Value);
end;

function TSparkleSettingsTarget.sampFlag(Key: NSString): ObjCBOOL;
begin
  Result := cu_network_settings.SampFlag(Path(Key));
end;

function TSparkleSettingsTarget.sampFlagAvailable(Key: NSString): ObjCBOOL;
begin
  Result := cu_network_settings.SampFlagAvailable(Path(Key));
end;

procedure TSparkleSettingsTarget.setSampFlag_key(Value: ObjCBOOL; Key: NSString);
begin
  cu_network_settings.SetSampFlag(Path(Key), Value);
end;

procedure TSparkleSettingsTarget.showDataStatus;
begin
  if Assigned(DataStatusHandler) then
    DataStatusHandler();
end;

function TSparkleSettingsTarget.settingFlag(Key: NSString): ObjCBOOL;
begin
  Result := cu_app_settings.SettingFlag(Path(Key));
end;

procedure TSparkleSettingsTarget.setSettingFlag_key(Value: ObjCBOOL; Key: NSString);
begin
  cu_app_settings.SetSettingFlag(Path(Key), Value);
end;

function TSparkleSettingsTarget.settingChoices(Key: NSString): NSString;
begin
  Result := Text(cu_app_settings.SettingChoices(Path(Key)));
end;

function TSparkleSettingsTarget.settingChoice(Key: NSString): NSInteger;
begin
  Result := cu_app_settings.SettingChoice(Path(Key));
end;

procedure TSparkleSettingsTarget.setSettingChoice_key(Value: NSInteger; Key: NSString);
begin
  cu_app_settings.SetSettingChoice(Path(Key), Value);
end;

function TSparkleSettingsTarget.settingText(Key: NSString): NSString;
begin
  Result := Text(cu_app_settings.SettingText(Path(Key)));
end;

function TSparkleSettingsTarget.useSettingText_key(Value, Key: NSString): NSString;
begin
  Result := Text(cu_app_settings.UseSettingText(Path(Key), Path(Value)));
end;

procedure TSparkleSettingsTarget.appearanceChanged(Sender: NSPopUpButton);
begin
  setAppearanceSelection(Sender.indexOfSelectedItem);
end;

procedure TSparkleSettingsTarget.automaticChecksChanged(Sender: NSButton);
begin
  if Controller <> nil then
  begin
    setAutomaticChecksEnabled(Sender.state = NSOnState);
    AutoDownload.setEnabled(Sender.state = NSOnState);
  end;
end;

procedure TSparkleSettingsTarget.automaticDownloadsChanged(Sender: NSButton);
begin
  setAutomaticDownloadsEnabled(Sender.state = NSOnState);
end;

procedure TSparkleSettingsTarget.checkNow(Sender: NSButton);
begin
  checkForUpdates;
end;

procedure TSparkleSettingsTarget.didFindUpdate(Updater: TSparkleUpdater; Item: TSparkleUpdateItem);
var
  Version: NSString;
begin
  Version := Item.displayVersionString;
  if Version <> nil then QueueUpdateDownload(StrPas(Version.UTF8String));
end;

function ShowSwiftSettings: Boolean;
var
  SettingsClass: TCelesteSettingsWindowClass;
begin
  if SwiftSettingsWindow = nil then
  begin
    // Native tools reuse these Pascal units without linking the Swift window.
    SettingsClass := TCelesteSettingsWindowClass(NSClassFromString(NSStr('CDCSettingsWindow')));
    if SettingsClass = nil then Exit(False);
    SwiftSettingsWindow := SettingsClass.makeWithActions(SettingsTarget,
      NSStr(rsAppearance), NSStr(rsCheckForUpdates));
    SwiftSettingsWindow.retain;
  end;
  // Settings > Data and the proxy read a Setup page, made and read again
  // from the running configuration each time the window opens.
  if Assigned(DataControlsHandler) then
    SwiftSettingsWindow.attachDataControls(NSObject(DataControlsHandler()));
  SwiftSettingsWindow.showSettings;
  Result := True;
end;

procedure ShowSparkleSettings;
var
  View: NSView;
  Updater: TSparkleUpdater;
  CheckNowButton: NSButton;
  AppearanceLabel: NSTextField;
  ChecksEnabled: Boolean;
begin
  StartSparkleUpdates;
  if SettingsTarget = nil then SettingsTarget := TSparkleSettingsTarget.alloc.init;
  if ShowSwiftSettings then Exit;
  if SettingsWindow = nil then
  begin
    SettingsWindow := NSWindow.alloc.initWithContentRect_styleMask_backing_defer(
      NSMakeRect(0, 0, 360, 177), NSTitledWindowMask or NSClosableWindowMask,
      NSBackingStoreBuffered, False
    );
    SettingsWindow.setTitle(NSStr('Settings'));
    SettingsWindow.setReleasedWhenClosed(False);
    View := NSView(SettingsWindow.contentView);
    AppearanceLabel := NSTextField.alloc.initWithFrame(NSMakeRect(20, 138, 100, 20));
    AppearanceLabel.setEditable(False);
    AppearanceLabel.setSelectable(False);
    AppearanceLabel.setBezeled(False);
    AppearanceLabel.setDrawsBackground(False);
    AppearanceLabel.setStringValue(NSStr(rsAppearance));
    View.addSubview(AppearanceLabel);
    AppearanceLabel.release;
    AppearanceControl := NSPopUpButton.alloc.initWithFrame_pullsDown(
      NSMakeRect(120, 134, 160, 28), False);
    AppearanceControl.addItemWithTitle(NSStr(rsAppearanceLight));
    AppearanceControl.addItemWithTitle(NSStr(rsAppearanceDark));
    AppearanceControl.addItemWithTitle(NSStr(rsAppearanceAuto));
    AppearanceControl.setAccessibilityLabel(NSStr(rsAppearance));
    AppearanceControl.setTarget(SettingsTarget);
    AppearanceControl.setAction(ObjCSelector('appearanceChanged:'));
    View.addSubview(AppearanceControl);
    AppearanceControl.release;
    AutoCheck := NSButton.alloc.initWithFrame(NSMakeRect(20, 106, 320, 20));
    AutoCheck.setButtonType(NSSwitchButton);
    AutoCheck.setTitle(NSStr('Automatically check for updates'));
    AutoCheck.setTarget(SettingsTarget);
    AutoCheck.setAction(ObjCSelector('automaticChecksChanged:'));
    View.addSubview(AutoCheck);
    AutoCheck.release;
    AutoDownload := NSButton.alloc.initWithFrame(NSMakeRect(20, 80, 320, 20));
    AutoDownload.setButtonType(NSSwitchButton);
    AutoDownload.setTitle(NSStr('Automatically download updates'));
    AutoDownload.setTarget(SettingsTarget);
    AutoDownload.setAction(ObjCSelector('automaticDownloadsChanged:'));
    View.addSubview(AutoDownload);
    AutoDownload.release;
    DownloadLocationLabel := NSTextField.alloc.initWithFrame(NSMakeRect(36, 56, 304, 18));
    DownloadLocationLabel.setEditable(False);
    DownloadLocationLabel.setSelectable(False);
    DownloadLocationLabel.setBordered(False);
    DownloadLocationLabel.setDrawsBackground(False);
    View.addSubview(DownloadLocationLabel);
    DownloadLocationLabel.release;
    CheckNowButton := NSButton.alloc.initWithFrame(NSMakeRect(16, 14, 160, 32));
    CheckNowButton.setBezelStyle(NSRoundedBezelStyle);
    CheckNowButton.setTitle(NSStr(rsCheckForUpdates));
    CheckNowButton.setTarget(SettingsTarget);
    CheckNowButton.setAction(ObjCSelector('checkNow:'));
    View.addSubview(CheckNowButton);
    CheckNowButton.release;
    SettingsWindow.center;
  end;
  Updater := nil;
  if Controller <> nil then Updater := Controller.updater;
  ChecksEnabled := (Updater <> nil) and Updater.automaticallyChecksForUpdates;
  AppearanceControl.selectItemAtIndex(Ord(GetMacAppearance));
  AutoCheck.setEnabled(Updater <> nil);
  AutoDownload.setEnabled(ChecksEnabled);
  if Updater <> nil then
    DownloadLocationLabel.setStringValue(NSStr('Disk images are saved to Downloads.'))
  else
    DownloadLocationLabel.setStringValue(NSStr('Automatic updates require macOS 12 or later.'));
  if ChecksEnabled then
    AutoCheck.setState(NSOnState)
  else
    AutoCheck.setState(NSOffState);
  if AutomaticUpdateDownloads then
    AutoDownload.setState(NSOnState)
  else
    AutoDownload.setState(NSOffState);
  SettingsWindow.makeKeyAndOrderFront(nil);
end;

function ShowSparkleSettingsPane(Pane: Integer): Boolean;
begin
  ShowSparkleSettings;
  Result := SwiftSettingsWindow <> nil;
  if Result then
    SwiftSettingsWindow.selectPane(Pane);
end;

finalization
  if SwiftSettingsWindow <> nil then SwiftSettingsWindow.release;
  if SettingsWindow <> nil then SettingsWindow.release;
  if SettingsTarget <> nil then SettingsTarget.release;
  if Controller <> nil then Controller.release;

end.
