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

function FollowSystemCheckbox: NSButton;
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
      if View.isKindOfClass(NSButton) and
        NSButton(View).title.isEqualToString(NSStr('Follow macOS appearance')) then
        Exit(NSButton(View));
    end;
  end;
end;

var
  Defaults: NSUserDefaults;
  Key: NSString;
  Checkbox: NSButton;
  Changes: TAppearanceChanges;
begin
  Application.Initialize;
  Defaults := NSUserDefaults.standardUserDefaults;
  Key := NSStr('FollowMacOSAppearance');
  Defaults.removeObjectForKey(Key);
  ApplyMacAppearance;
  Check(NSApp.appearance.name.isEqualToString(NSAppearanceNameAqua),
    'a missing preference starts in Light');
  Check(not MacAppearanceIsDark, 'Aqua selects the daylight icons');

  ShowSparkleSettings;
  Checkbox := FollowSystemCheckbox;
  Check(Checkbox <> nil, 'Settings has an appearance checkbox');
  Check(Checkbox.state = NSOffState, 'the default is Light');

  Checkbox.performClick(nil);
  Check(Defaults.boolForKey(Key), 'choosing System saves the preference');
  Check(NSApp.appearance = nil, 'System removes the app appearance override');
  NSApp.setAppearance(NSAppearance.appearanceNamed(NSAppearanceNameAqua));
  ApplyMacAppearance;
  Check(NSApp.appearance = nil, 'startup restores a saved System choice');

  ShowSparkleSettings;
  Check(Checkbox.state = NSOnState, 'reopening Settings shows the saved choice');
  Checkbox.performClick(nil);
  Check(not Defaults.boolForKey(Key), 'choosing Light saves the preference');
  Check(NSApp.appearance.name.isEqualToString(NSAppearanceNameAqua),
    'Light sets the native Aqua appearance');
  Changes := TAppearanceChanges.Create;
  try
    SetMacAppearanceChangeHandler(@Changes.AppearanceChanged);
    NSApp.setAppearance(NSAppearance.appearanceNamed(NSStr('NSAppearanceNameDarkAqua')));
    Check((Changes.Count > 0) and Changes.LastDark, 'switching to Dark notifies Celeste');
    NSApp.setAppearance(NSAppearance.appearanceNamed(
      NSStr('NSAppearanceNameAccessibilityHighContrastDarkAqua')));
    Check(MacAppearanceIsDark, 'high-contrast Dark Aqua also selects the dark icons');
    ApplyMacAppearance;
    Check(not Changes.LastDark, 'switching to Light notifies Celeste');
    SetMacAppearanceChangeHandler(nil);
    Changes.Count := 0;
    NSApp.setAppearance(NSAppearance.appearanceNamed(NSStr('NSAppearanceNameDarkAqua')));
    Check(Changes.Count = 0, 'removing the observer stops notifications');
  finally
    SetMacAppearanceChangeHandler(nil);
    Changes.Free;
  end;
  Defaults.removeObjectForKey(Key);
  WriteLn('PASS: ', Checks, ' macOS appearance settings checks');
end.
