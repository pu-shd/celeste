// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program MacAppearance;

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

uses Interfaces, Forms, SysUtils, CocoaAll, Cocoa_extra, cu_mac_appearance, cu_sparkle_updates,
  cu_swift_settings, cu_update_downloads, cu_general_settings;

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

var
  Checks: Integer;

procedure TAppearanceChanges.AppearanceChanged(Sender: TObject);
begin
  Inc(Count);
  LastDark := MacAppearanceIsDark;
end;

procedure TGeneralChanges.Changed;
begin
  Inc(Count);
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
  Check(Window.tabViewController.tabViewItems.count = 3, 'Settings has three panes');
  Check((PaneTitle(Window, 0) = 'General') and (PaneTitle(Window, 1) = 'Appearance') and
    (PaneTitle(Window, 2) = 'Updates'), 'the panes are General, Appearance and Updates');
  Check((PaneIdentifier(Window, 0) = 'settings.pane.general') and
    (PaneIdentifier(Window, 2) = 'settings.pane.updates'), 'the panes have stable identifiers');
  for I := 0 to 2 do begin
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
  Window.selectPane(2);
  Application.ProcessMessages;
  Check(Window.tabViewController.selectedTabViewItemIndex = 2, 'choosing Updates shows it');
  Check(StrPas(Window.title.UTF8String) = 'Updates', 'the title names the chosen pane');
  Check(FitsSelectedPane(Window), 'the window resizes to the chosen pane');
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
  OnGeneralSettingsChange := nil;
  General.Free;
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
