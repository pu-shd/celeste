// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program MacAppearance;

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

uses Interfaces, Forms, CocoaAll, Cocoa_extra, cu_mac_appearance, cu_sparkle_updates;

type
  TAppearanceChanges = class
    Count: Integer;
    LastDark: Boolean;
    procedure AppearanceChanged(Sender: TObject);
  end;

var
  Checks: Integer;

procedure TAppearanceChanges.AppearanceChanged(Sender: TObject);
begin
  Inc(Count);
  LastDark := MacAppearanceIsDark;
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

function AppearanceSelector: NSPopUpButton;
var
  Windows, Views: NSArray;
  Window: NSWindow;
  View: NSView;
  I, J: NSInteger;
begin
  Result := nil;
  Windows := NSApp.windows;
  for I := 0 to NSInteger(Windows.count) - 1 do
  begin
    Window := NSWindow(Windows.objectAtIndex(I));
    if not Window.title.isEqualToString(NSStr('Settings')) then Continue;
    Views := NSView(Window.contentView).subviews;
    for J := 0 to NSInteger(Views.count) - 1 do
    begin
      View := NSView(Views.objectAtIndex(J));
      if View.isKindOfClass(NSPopUpButton) then
        Exit(NSPopUpButton(View));
    end;
  end;
end;

var
  Defaults: NSUserDefaults;
  Key, LegacyKey: NSString;
  Selector: NSPopUpButton;
  Changes: TAppearanceChanges;
  SystemIsDark: Boolean;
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
  Selector := AppearanceSelector;
  Check((Selector <> nil) and not Selector.pullsDown, 'Settings has an appearance dropdown');
  Check(Selector.numberOfItems = 3, 'there are three appearance choices');
  Check(Selector.itemTitleAtIndex(0).isEqualToString(NSStr('Light')) and
    Selector.itemTitleAtIndex(1).isEqualToString(NSStr('Dark')) and
    Selector.itemTitleAtIndex(2).isEqualToString(NSStr('Auto')), 'appearance choices match macOS');
  Check(Selector.indexOfSelectedItem = Ord(maAuto), 'Settings selects Auto by default');

  Changes := TAppearanceChanges.Create;
  try
    SetMacAppearanceChangeHandler(@Changes.AppearanceChanged);
    Selector.selectItemAtIndex(Ord(maLight));
    Check(Selector.sendAction_to(Selector.action, Selector.target), 'Light activates the selector');
    Check(GetMacAppearance = maLight, 'choosing Light saves the preference');
    Check(NSApp.appearance.name.isEqualToString(NSAppearanceNameAqua) and
      not MacAppearanceIsDark, 'Light applies Aqua and the daylight icons');

    Selector.selectItemAtIndex(Ord(maDark));
    Check(Selector.sendAction_to(Selector.action, Selector.target), 'Dark activates the selector');
    Check(GetMacAppearance = maDark, 'choosing Dark saves the preference');
    Check(NSApp.appearance.name.isEqualToString(NSStr('NSAppearanceNameDarkAqua')) and
      MacAppearanceIsDark, 'Dark applies Dark Aqua and the dark icons');
    Check((Changes.Count > 0) and Changes.LastDark, 'Dark notifies Celeste');
    ShowSparkleSettings;
    Check(Selector.indexOfSelectedItem = Ord(maDark), 'reopening Settings shows the saved choice');
    NSApp.setAppearance(nil);
    ApplyMacAppearance;
    Check(NSApp.appearance.name.isEqualToString(NSStr('NSAppearanceNameDarkAqua')),
      'startup restores a saved Dark choice');

    Selector.selectItemAtIndex(Ord(maAuto));
    Check(Selector.sendAction_to(Selector.action, Selector.target), 'Auto activates the selector');
    Check(GetMacAppearance = maAuto, 'choosing Auto saves the preference');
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
