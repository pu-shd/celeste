// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program MacAppearance;

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

uses Interfaces, Forms, SysUtils, CocoaAll, Cocoa_extra, cu_mac_appearance, cu_sparkle_updates,
  cu_swift_settings, cu_update_downloads, cu_general_settings, cu_advanced_settings,
  cu_language_settings, cu_network_settings, Classes;

type
  TAppearanceChanges = class
    Count: Integer;
    LastDark: Boolean;
    procedure AppearanceChanged(Sender: TObject);
  end;

  TGeneralChanges = class
    Count: Integer;
    procedure Changed;
  end;

  { Stands in for the main form behind Settings > Advanced. }
  TAdvancedMain = class
    Database, Folder, UsedDatabase, UsedFolder: string;
    Scaling: Boolean;
    ScalingChanges: Integer;
    function GetDatabase: string;
    procedure UseDatabase(const Path: string);
    function Check: string;
    function GetFolder: string;
    procedure UseFolder(const Path: string);
    function GetScaling: Boolean;
    procedure SetScaling(Value: Boolean);
  end;

  { Stands in for the main form behind the language choice on General. }
  TLanguageMain = class
    Folder, Language: string;
    Uses_: Integer;
    function GetFolder: string;
    function GetSystem: string;
    function GetLanguage: string;
    procedure UseLanguage(const Code: string);
  end;

  { Stands in for the main form behind Settings > Network. }
  TNetworkMain = class
    Mirror, Coordinates, Changes: Integer;
    Enabled: Boolean;
    Address, Port: string;
    function GetMirrorNames: string;
    function GetMirror: Integer;
    procedure SetMirror(Value: Integer);
    function GetEnabled: Boolean;
    procedure SetEnabled(Value: Boolean);
    function GetAddress: string;
    procedure SetAddress(const Value: string);
    function GetPort: string;
    procedure SetPort(const Value: string);
    function GetCoordinates: Integer;
    procedure SetCoordinates(Value: Integer);
  end;

var
  Checks: Integer;

function TLanguageMain.GetFolder: string;
begin
  Result := Folder;
end;

function TLanguageMain.GetSystem: string;
begin
  Result := 'en_US';
end;

function TLanguageMain.GetLanguage: string;
begin
  Result := Language;
end;

procedure TLanguageMain.UseLanguage(const Code: string);
begin
  Language := Code;
  Inc(Uses_);
end;

function TNetworkMain.GetMirrorNames: string;
begin
  Result := 'CDS - Strasbourg, France'#10'CFA Harvard - USA'#10'IDIA - South Africa';
end;

function TNetworkMain.GetMirror: Integer;
begin
  Result := Mirror;
end;

procedure TNetworkMain.SetMirror(Value: Integer);
begin
  Mirror := Value;
  Inc(Changes);
end;

function TNetworkMain.GetEnabled: Boolean;
begin
  Result := Enabled;
end;

procedure TNetworkMain.SetEnabled(Value: Boolean);
begin
  Enabled := Value;
  Inc(Changes);
end;

function TNetworkMain.GetAddress: string;
begin
  Result := Address;
end;

procedure TNetworkMain.SetAddress(const Value: string);
begin
  Address := Value;
  Inc(Changes);
end;

function TNetworkMain.GetPort: string;
begin
  Result := Port;
end;

procedure TNetworkMain.SetPort(const Value: string);
begin
  Port := Value;
  Inc(Changes);
end;

function TNetworkMain.GetCoordinates: Integer;
begin
  Result := Coordinates;
end;

procedure TNetworkMain.SetCoordinates(Value: Integer);
begin
  Coordinates := Value;
  Inc(Changes);
end;

function NS(const Value: string): NSString;
begin
  Result := NSString.stringWithUTF8String(PChar(Value));
end;

procedure TAppearanceChanges.AppearanceChanged(Sender: TObject);
begin
  Inc(Count);
  LastDark := MacAppearanceIsDark;
end;

procedure TGeneralChanges.Changed;
begin
  Inc(Count);
end;

function TAdvancedMain.GetDatabase: string;
begin
  Result := Database;
end;

procedure TAdvancedMain.UseDatabase(const Path: string);
begin
  UsedDatabase := Path;
  Database := Path;
end;

function TAdvancedMain.Check: string;
begin
  Result := 'All tables exist in ' + Database;
end;

function TAdvancedMain.GetFolder: string;
begin
  Result := Folder;
end;

procedure TAdvancedMain.UseFolder(const Path: string);
begin
  UsedFolder := Path;
end;

function TAdvancedMain.GetScaling: Boolean;
begin
  Result := Scaling;
end;

procedure TAdvancedMain.SetScaling(Value: Boolean);
begin
  Scaling := Value;
  Inc(ScalingChanges);
end;

procedure WriteFile(const Path, Contents: string);
var
  Stream: TFileStream;
begin
  Stream := TFileStream.Create(Path, fmCreate);
  try
    if Contents <> '' then Stream.WriteBuffer(Contents[1], Length(Contents));
  finally
    Stream.Free;
  end;
end;

function Str(Value: NSString): string;
begin
  if Value = nil then Result := '' else Result := StrPas(Value.UTF8String);
end;

function PaneTitle(Window: TCelesteSettingsWindow; Index: Integer): String;
begin
  Result := StrPas(NSTabViewItem(Window.tabViewController.tabViewItems.objectAtIndex(Index))
    .label_.UTF8String);
end;

function FitsSelectedPane(Window: TCelesteSettingsWindow): Boolean;
var Pane: NSSize; Content: NSRect;
begin
  Pane := NSTabViewItem(Window.tabViewController.tabViewItems.objectAtIndex(
    Window.tabViewController.selectedTabViewItemIndex)).viewController.view.fittingSize;
  Content := Window.contentRectForFrameRect(Window.frame);
  Result := (Abs(Content.size.height - Pane.height) < 1) and (Abs(Content.size.width - Pane.width) < 1);
end;

function PaneIdentifier(Window: TCelesteSettingsWindow; Index: Integer): String;
begin
  Result := StrPas(NSString(NSTabViewItem(Window.tabViewController.tabViewItems.objectAtIndex(Index))
    .identifier).UTF8String);
end;

procedure Check(Condition: Boolean; const Description: String);
begin
  if not Condition then
  begin
    WriteLn(StdErr, 'FAIL: ', Description);
    Halt(1);
  end;
  Inc(Checks);
end;

function FindSettingsWindow: TCelesteSettingsWindow;
var
  Windows: NSArray;
  Window: NSWindow;
  I: NSInteger;
begin
  Result := nil;
  Windows := NSApp.windows;
  for I := 0 to NSInteger(Windows.count) - 1 do
  begin
    Window := NSWindow(Windows.objectAtIndex(I));
    if Window.isKindOfClass(TCelesteSettingsWindow) then
      Exit(TCelesteSettingsWindow(Window));
  end;
end;

var
  Defaults: NSUserDefaults;
  Key, LegacyKey: NSString;
  Window: TCelesteSettingsWindow;
  Model: TCelesteSettingsModel;
  SavedDownloads: Boolean;
  Changes: TAppearanceChanges;
  SystemIsDark: Boolean;
  General: TGeneralChanges;
  Advanced: TAdvancedMain;
  Languages: TLanguageMain;
  Network: TNetworkMain;
  Changes0: Integer;
  Scratch, SQLiteFile, OtherFile: string;
  I: Integer;
begin
  Application.Initialize;
  Defaults := NSUserDefaults.standardUserDefaults;
  Key := NSStr('MacOSAppearance');
  LegacyKey := NSStr('FollowMacOSAppearance');
  Defaults.removeObjectForKey(Key);
  Defaults.removeObjectForKey(LegacyKey);
  ApplyMacAppearance;
  Check(NSApp.appearance = nil, 'a missing preference follows macOS');
  SystemIsDark := MacAppearanceIsDark;

  ShowSparkleSettings;
  Window := FindSettingsWindow;
  Check(Window <> nil, 'Settings has a Swift-hosted window');
  Check(Window.contentViewController = Window.tabViewController,
    'Settings is a tab view controller');
  Check(Window.tabViewController.tabStyle = NSTabViewControllerTabStyleToolbar,
    'Settings panes are toolbar items, as in Safari');
  Check(Window.tabViewController.tabViewItems.count = 7, 'Settings has seven panes');
  Check((PaneTitle(Window, 0) = 'General') and (PaneTitle(Window, 1) = 'Appearance') and
    (PaneTitle(Window, 2) = 'Data') and (PaneTitle(Window, 3) = 'Network') and
    (PaneTitle(Window, 4) = 'Sharing') and (PaneTitle(Window, 5) = 'Updates') and
    (PaneTitle(Window, 6) = 'Advanced'),
    'the panes are General, Appearance, Data, Network, Sharing, Updates and Advanced');
  Check((PaneIdentifier(Window, 0) = 'settings.pane.general') and
    (PaneIdentifier(Window, 2) = 'settings.pane.data') and
    (PaneIdentifier(Window, 3) = 'settings.pane.network') and
    (PaneIdentifier(Window, 4) = 'settings.pane.sharing') and
    (PaneIdentifier(Window, 5) = 'settings.pane.updates') and
    (PaneIdentifier(Window, 6) = 'settings.pane.advanced'), 'the panes have stable identifiers');
  for I := 0 to 6 do begin
    Check(NSTabViewItem(Window.tabViewController.tabViewItems.objectAtIndex(I)).image <> nil,
      'each pane has an SF Symbols icon');
    Check(Pos('NSHostingController', StrPas(NSStringFromClass(NSTabViewItem(
      Window.tabViewController.tabViewItems.objectAtIndex(I)).viewController.classClass)
      .UTF8String)) > 0, 'each pane hosts a SwiftUI view');
  end;
  Application.ProcessMessages;
  Check((Window.toolbar <> nil) and (Window.toolbar.items.count >= 3),
    'the panes appear in the window toolbar');
  Check(StrPas(Window.title.UTF8String) = 'General', 'Settings opens on General');
  Check(FitsSelectedPane(Window), 'the window opens at the size of the General pane');
  Window.selectPane(5);
  Application.ProcessMessages;
  Check(Window.tabViewController.selectedTabViewItemIndex = 5, 'choosing Updates shows it');
  Check(StrPas(Window.title.UTF8String) = 'Updates', 'the title names the chosen pane');
  Check(FitsSelectedPane(Window), 'the window resizes to the chosen pane');
  Window.selectPane(3);
  Application.ProcessMessages;
  Check(StrPas(Window.title.UTF8String) = 'Network', 'choosing Network shows it');
  Check(FitsSelectedPane(Window), 'the window resizes to the Network pane');
  Window.selectPane(4);
  Application.ProcessMessages;
  Check(StrPas(Window.title.UTF8String) = 'Sharing', 'choosing Sharing shows it');
  Check(FitsSelectedPane(Window), 'the window resizes to the Sharing pane');
  Window.selectPane(6);
  Application.ProcessMessages;
  Check(StrPas(Window.title.UTF8String) = 'Advanced', 'choosing Advanced shows it');
  Check(FitsSelectedPane(Window), 'the window resizes to the Advanced pane');
  Window.selectPane(0);
  Model := Window.settingsModel;
  General := TGeneralChanges.Create;
  OnGeneralSettingsChange := @General.Changed;
  Check(Model.nativeKeyboardShortcuts and not Model.promptsToSaveOnExit,
    'General defaults to native shortcuts and saving without a prompt');
  Model.setNativeKeyboardShortcuts(False);
  Check(not NativeKeyboardShortcuts and (General.Count = 1),
    'turning off native shortcuts reaches Celeste once');
  Model.setPromptsToSaveOnExit(True);
  Check(PromptSaveOnExit and (General.Count = 2), 'turning on the save prompt reaches Celeste');
  Model.setPromptsToSaveOnExit(True);
  Check(General.Count = 2, 'setting the same value again does not notify');
  Model.setNativeKeyboardShortcuts(True);
  Model.setPromptsToSaveOnExit(False);
  Check(NativeKeyboardShortcuts and not PromptSaveOnExit and (General.Count = 4),
    'General choices can be turned back');
  Check(Model.promptsToSaveOnChartClose and PromptSaveOnChartClose,
    'General asks to save a closing chart by default');
  Model.setPromptsToSaveOnChartClose(False);
  Check(not PromptSaveOnChartClose and (General.Count = 5),
    'turning off the chart close prompt reaches Celeste');
  Model.setPromptsToSaveOnChartClose(True);
  Check(PromptSaveOnChartClose and (General.Count = 6), 'the chart close prompt can be turned back on');
  OnGeneralSettingsChange := nil;
  General.Free;

  // The language choice on General lists what Setup lists and reaches the
  // main form only when it changes.
  Check(Str(Model.languageNames) = 'System Default',
    'without the main form only the system default is offered');
  Languages := TLanguageMain.Create;
  Languages.Folder := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'celeste-languages-' +
    IntToStr(GetProcessID);
  ForceDirectories(Languages.Folder);
  WriteFile(Languages.Folder + '/skychart.lang',
    'en English'#10'fr Fran'#$C3#$A7'ais'#10'xx Missing'#10'zh_CN '#$E4#$B8#$AD#$E6#$96#$87#10);
  WriteFile(Languages.Folder + '/skychart.en.po', '');
  WriteFile(Languages.Folder + '/skychart.fr.po', '');
  WriteFile(Languages.Folder + '/skychart.zh_CN.po', '');
  LanguageSettings.Folder := @Languages.GetFolder;
  LanguageSettings.SystemLanguage := @Languages.GetSystem;
  LanguageSettings.Language := @Languages.GetLanguage;
  LanguageSettings.UseLanguage := @Languages.UseLanguage;
  try
    Check(Str(Model.languageNames) = 'System Default (en_US)'#10'English (en)'#10 +
      'Fran'#$C3#$A7'ais (fr)'#10#$E4#$B8#$AD#$E6#$96#$87' (zh_CN)',
      'the languages are the system default and each installed translation');
    Check(Model.languageSelection = 0, 'no chosen language selects the system default');
    Model.setLanguageSelection(2);
    Check((Languages.Language = 'fr') and (Languages.Uses_ = 1) and
      (Model.languageSelection = 2), 'choosing French reaches Celeste once');
    Model.setLanguageSelection(2);
    Model.setLanguageSelection(9);
    Check(Languages.Uses_ = 1, 'the same or an unknown choice does not reach Celeste');
    Model.setLanguageSelection(0);
    Check((Languages.Language = '') and (Model.languageSelection = 0),
      'the system default can be chosen again');
  finally
    ClearLanguageSettings;
    DeleteFile(Languages.Folder + '/skychart.lang');
    DeleteFile(Languages.Folder + '/skychart.en.po');
    DeleteFile(Languages.Folder + '/skychart.fr.po');
    DeleteFile(Languages.Folder + '/skychart.zh_CN.po');
    RemoveDir(Languages.Folder);
    Languages.Free;
  end;

  // Settings > Network's mirror and Sharing's TCP/IP server reach the main form
  // only with an address and a port the server can listen on.
  Network := TNetworkMain.Create;
  Network.Address := '127.0.0.1';
  Network.Port := '3292';
  Network.Coordinates := 1;
  NetworkSettings.MirrorNames := @Network.GetMirrorNames;
  NetworkSettings.Mirror := @Network.GetMirror;
  NetworkSettings.SetMirror := @Network.SetMirror;
  NetworkSettings.ServerEnabled := @Network.GetEnabled;
  NetworkSettings.SetServerEnabled := @Network.SetEnabled;
  NetworkSettings.ServerAddress := @Network.GetAddress;
  NetworkSettings.SetServerAddress := @Network.SetAddress;
  NetworkSettings.ServerPort := @Network.GetPort;
  NetworkSettings.SetServerPort := @Network.SetPort;
  NetworkSettings.ServerCoordinates := @Network.GetCoordinates;
  NetworkSettings.SetServerCoordinates := @Network.SetCoordinates;
  try
    Check(Str(Model.mirrorNames) = Network.GetMirrorNames, 'Network lists the mirrors');
    Model.setMirrorSelection(2);
    Check((Network.Mirror = 2) and (Model.mirrorSelection = 2), 'a mirror can be chosen');
    Changes0 := Network.Changes;
    Model.setMirrorSelection(3);
    Model.setMirrorSelection(-1);
    Check(Network.Changes = Changes0, 'a mirror that is not listed is ignored');
    Model.setServerEnabled(True);
    Check(Network.Enabled and Model.serverEnabled, 'the server can be turned on');
    Changes0 := Network.Changes;
    Check(Str(Model.useServerAddress(NS('localhost'))) = rsServerAddressInvalid,
      'a host name is refused with the reason');
    Check(Str(Model.useServerAddress(NS('192.168.1.256'))) = rsServerAddressInvalid,
      'an address part above 255 is refused');
    Check(Str(Model.useServerAddress(NS('10.0.0.'))) = rsServerAddressInvalid,
      'an incomplete address is refused');
    Check(Str(Model.useServerAddress(NS('1.2.3.4.5'))) = rsServerAddressInvalid,
      'an address with five parts is refused');
    Check(Str(Model.useServerPort(NS('0'))) = rsServerPortInvalid, 'port 0 is refused');
    Check(Str(Model.useServerPort(NS('65536'))) = rsServerPortInvalid,
      'a port above 65535 is refused');
    Check(Str(Model.useServerPort(NS('32a'))) = rsServerPortInvalid,
      'a port with letters is refused');
    Check(Network.Changes = Changes0, 'refused values do not reach Celeste');
    Check((Str(Model.useServerAddress(NS(' 0.0.0.0 '))) = '') and
      (Str(Model.serverAddress) = '0.0.0.0'), 'an IPv4 address is accepted and trimmed');
    Check((Str(Model.useServerPort(NS('04000'))) = '') and (Str(Model.serverPort) = '4000'),
      'a port is accepted and saved as Setup writes it');
    Model.setServerCoordinates(0);
    Check(Model.serverCoordinates = 0, 'the clients can be sent J2000 coordinates');
    Changes0 := Network.Changes;
    Model.setServerCoordinates(2);
    Check(Network.Changes = Changes0, 'an unknown coordinate choice is ignored');
  finally
    ClearNetworkSettings;
    Network.Free;
  end;

  // Settings > Advanced and the screen resolution on Appearance reach the
  // main form only with a usable file or folder.
  Model := Window.settingsModel;
  Check((Str(Model.databaseFile) = '') and not Model.screenScaling,
    'without the main form Advanced shows nothing');
  Scratch := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'celeste-advanced-' +
    IntToStr(GetProcessID);
  ForceDirectories(Scratch + '/data');
  SQLiteFile := Scratch + '/other.db';
  OtherFile := Scratch + '/notes.txt';
  WriteFile(SQLiteFile, 'SQLite format 3'#0'rest of the header');
  WriteFile(OtherFile, 'not a database');
  Advanced := TAdvancedMain.Create;
  Advanced.Database := Scratch + '/cdc.db';
  Advanced.Folder := Scratch;
  AdvancedSettings.DatabaseFile := @Advanced.GetDatabase;
  AdvancedSettings.UseDatabaseFile := @Advanced.UseDatabase;
  AdvancedSettings.CheckDatabase := @Advanced.Check;
  AdvancedSettings.PersonalDataFolder := @Advanced.GetFolder;
  AdvancedSettings.UsePersonalDataFolder := @Advanced.UseFolder;
  AdvancedSettings.ScreenScaling := @Advanced.GetScaling;
  AdvancedSettings.SetScreenScaling := @Advanced.SetScaling;
  try
    Check(Str(Model.databaseFile) = Scratch + '/cdc.db', 'Advanced shows the database file');
    Check(Str(Model.personalDataFolder) = Scratch, 'Advanced shows the personal data folder');
    Check(Str(Model.useDatabaseFile(NSString.stringWithUTF8String(PChar(OtherFile)))) =
      rsNotSQLiteDatabase, 'a file that is not SQLite is refused with the reason');
    Check(Advanced.UsedDatabase = '', 'a refused file does not reach Celeste');
    Check(Str(Model.useDatabaseFile(NSString.stringWithUTF8String(PChar(Scratch + '/none.db')))) =
      rsDatabaseFileMissing, 'a missing file is refused');
    Check(Str(Model.useDatabaseFile(NSString.stringWithUTF8String(PChar(SQLiteFile)))) = '',
      'an SQLite file is accepted');
    Check((Advanced.UsedDatabase = SQLiteFile) and (Str(Model.databaseFile) = SQLiteFile),
      'the chosen database reaches Celeste and is shown');
    Check(Str(Model.checkDatabase) = 'All tables exist in ' + SQLiteFile,
      'Check Database reports Celeste''s check of the current database');
    Check(Str(Model.usePersonalDataFolder(NSString.stringWithUTF8String(
      PChar(Scratch + '/missing')))) = rsFolderMissing, 'a missing folder is refused');
    Check(Advanced.UsedFolder = '', 'a refused folder does not reach Celeste');
    Check(Str(Model.usePersonalDataFolder(NSString.stringWithUTF8String(
      PChar(Scratch + '/data/')))) = '', 'a writable folder is accepted');
    Check(Advanced.UsedFolder = Scratch + '/data',
      'the chosen folder reaches Celeste without a trailing slash');
    Model.setScreenScaling(True);
    Check(Model.screenScaling and (Advanced.ScalingChanges = 1),
      'the screen resolution choice reaches Celeste');
    Model.setScreenScaling(True);
    Check(Advanced.ScalingChanges = 1, 'the same choice does not restart Celeste again');
  finally
    ClearAdvancedSettings;
    Advanced.Free;
    DeleteFile(SQLiteFile);
    DeleteFile(OtherFile);
    RemoveDir(Scratch + '/data');
    RemoveDir(Scratch);
  end;
  Check(Model.appearanceSelection = Ord(maAuto), 'Settings selects Auto by default');
  Check(not Model.updatesAvailable and not Model.automaticChecksEnabled,
    'Settings disables automatic checks when Sparkle is unavailable');
  Model.setAutomaticChecksEnabled(True);
  Check(not Model.automaticChecksEnabled, 'unavailable automatic checks stay off');
  SavedDownloads := AutomaticUpdateDownloads;
  try
    Model.setAutomaticDownloadsEnabled(not SavedDownloads);
    Check(Model.automaticDownloadsEnabled = not SavedDownloads,
      'Settings reads and writes the existing download preference');
  finally
    SetAutomaticUpdateDownloads(SavedDownloads);
  end;

  Changes := TAppearanceChanges.Create;
  try
    SetMacAppearanceChangeHandler(@Changes.AppearanceChanged);
    Model.setAppearanceSelection(Ord(maLight));
    Check(GetMacAppearance = maLight, 'choosing Light saves the preference');
    Check(NSApp.appearance.name.isEqualToString(NSAppearanceNameAqua) and
      not MacAppearanceIsDark, 'Light applies Aqua and the daylight icons');

    Model.setAppearanceSelection(Ord(maDark));
    Check(GetMacAppearance = maDark, 'choosing Dark saves the preference');
    Check(NSApp.appearance.name.isEqualToString(NSStr('NSAppearanceNameDarkAqua')) and
      MacAppearanceIsDark, 'Dark applies Dark Aqua and the dark icons');
    Check((Changes.Count > 0) and Changes.LastDark, 'Dark notifies Celeste');
    Window.close;
    ShowSparkleSettings;
    Check(FindSettingsWindow = Window, 'reopening Settings reuses the window');
    Check(Model.appearanceSelection = Ord(maDark), 'reopening Settings shows the saved choice');
    NSApp.setAppearance(nil);
    ApplyMacAppearance;
    Check(NSApp.appearance.name.isEqualToString(NSStr('NSAppearanceNameDarkAqua')),
      'startup restores a saved Dark choice');

    Model.setAppearanceSelection(Ord(maAuto));
    Check(GetMacAppearance = maAuto, 'choosing Auto saves the preference');
    Model.setAppearanceSelection(-1);
    Check(Model.appearanceSelection = Ord(maAuto), 'invalid selections leave the saved setting intact');
    Check((NSApp.appearance = nil) and (MacAppearanceIsDark = SystemIsDark),
      'Auto returns to the system appearance');

    NSApp.setAppearance(NSAppearance.appearanceNamed(
      NSStr('NSAppearanceNameAccessibilityHighContrastDarkAqua')));
    Check(MacAppearanceIsDark, 'high-contrast Dark Aqua also selects the dark icons');
    SetMacAppearance(maLight);
    Check(not Changes.LastDark, 'switching to Light notifies Celeste');
    SetMacAppearanceChangeHandler(nil);
    Changes.Count := 0;
    NSApp.setAppearance(NSAppearance.appearanceNamed(NSStr('NSAppearanceNameDarkAqua')));
    Check(Changes.Count = 0, 'removing the observer stops notifications');
  finally
    SetMacAppearanceChangeHandler(nil);
    Changes.Free;
  end;

  Defaults.setObject_forKey(NSStr('invalid'), Key);
  Check(GetMacAppearance = maAuto, 'an unrecognized preference falls back to Auto');
  Defaults.removeObjectForKey(Key);
  Defaults.setBool_forKey(False, LegacyKey);
  Check(GetMacAppearance = maLight, 'an explicitly saved legacy Light preference is preserved');
  Defaults.setBool_forKey(True, LegacyKey);
  Check(GetMacAppearance = maAuto, 'a legacy system preference becomes Auto');
  Defaults.setBool_forKey(False, LegacyKey);
  SetMacAppearance(maAuto);
  Check(GetMacAppearance = maAuto, 'a new Auto choice overrides a legacy Light preference');
  Defaults.removeObjectForKey(LegacyKey);
  Defaults.removeObjectForKey(Key);
  WriteLn('PASS: ', Checks, ' macOS appearance settings checks');
end.
