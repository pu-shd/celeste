// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_mac_appearance;

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

interface

uses Classes;

type
  TMacAppearance = (maLight, maDark, maAuto);

function GetMacAppearance: TMacAppearance;
procedure SetMacAppearance(Appearance: TMacAppearance);
procedure ApplyMacAppearance;
function MacAppearanceIsDark: Boolean;
procedure SetMacAppearanceChangeHandler(Handler: TNotifyEvent);

implementation

uses CocoaAll, Cocoa_extra, CocoaThemes;

type
  TMacAppearanceObserver = objcclass(NSObject)
    Handler: TNotifyEvent;
    procedure observeValueForKeyPath_ofObject_change_context(KeyPath: NSString;
      Target: id; Change: NSDictionary; Context: Pointer); override;
  end;

const
  AppearanceKey = 'MacOSAppearance';
  LegacyFollowAppearanceKey = 'FollowMacOSAppearance';
  EffectiveAppearanceKey = 'effectiveAppearance';
  AppearanceValues: array[TMacAppearance] of String = ('light', 'dark', 'auto');
  DarkAppearanceName = 'NSAppearanceNameDarkAqua';

var
  Observer: TMacAppearanceObserver;

function GetMacAppearance: TMacAppearance;
var
  Defaults: NSUserDefaults;
  Value: NSString;
  Appearance: TMacAppearance;
begin
  Defaults := NSUserDefaults.standardUserDefaults;
  Value := Defaults.stringForKey(NSStr(AppearanceKey));
  if Value <> nil then
  begin
    for Appearance := Low(TMacAppearance) to High(TMacAppearance) do
      if Value.isEqualToString(NSStr(AppearanceValues[Appearance])) then
        Exit(Appearance);
  end
  else if (Defaults.objectForKey(NSStr(LegacyFollowAppearanceKey)) <> nil) and
    not Defaults.boolForKey(NSStr(LegacyFollowAppearanceKey)) then
    Exit(maLight);
  Result := maAuto;
end;

procedure SetMacAppearance(Appearance: TMacAppearance);
begin
  NSUserDefaults.standardUserDefaults.setObject_forKey(
    NSStr(AppearanceValues[Appearance]), NSStr(AppearanceKey));
  ApplyMacAppearance;
end;

procedure ApplyMacAppearance;
begin
  case GetMacAppearance of
    maLight: NSApp.setAppearance(NSAppearance.appearanceNamed(NSAppearanceNameAqua));
    maDark: NSApp.setAppearance(NSAppearance.appearanceNamed(NSStr(DarkAppearanceName)));
    maAuto: NSApp.setAppearance(nil);
  end;
  NSAppearance.setCurrentAppearance(NSApp.effectiveAppearance);
end;

function MacAppearanceIsDark: Boolean;
var
  Name: NSString;
begin
  Name := NSApp.effectiveAppearance.name;
  Result := Name.isEqualToString(NSStr(DarkAppearanceName)) or
    Name.isEqualToString(NSAppearanceNameVibrantDark) or
    Name.isEqualToString(NSStr('NSAppearanceNameAccessibilityHighContrastDarkAqua')) or
    Name.isEqualToString(NSStr('NSAppearanceNameAccessibilityHighContrastVibrantDark'));
end;

procedure SetMacAppearanceChangeHandler(Handler: TNotifyEvent);
begin
  if Assigned(Handler) then
  begin
    if Observer = nil then
    begin
      Observer := TMacAppearanceObserver.alloc.init;
      Observer.Handler := Handler;
      NSApp.addObserver_forKeyPath_options_context(Observer,
        NSStr(EffectiveAppearanceKey), 0, nil);
    end
    else
      Observer.Handler := Handler;
  end
  else if Observer <> nil then
  begin
    NSApp.removeObserver_forKeyPath_context(Observer, NSStr(EffectiveAppearanceKey), nil);
    Observer.release;
    Observer := nil;
  end;
end;

procedure TMacAppearanceObserver.observeValueForKeyPath_ofObject_change_context(
  KeyPath: NSString; Target: id; Change: NSDictionary; Context: Pointer);
begin
  // Refresh Lazarus colors and themed controls along with Celeste's icon lists.
  NSAppearance.setCurrentAppearance(NSApp.effectiveAppearance);
  TCocoaThemeServices.darwinThemeChangedNotify;
  Handler(nil);
end;

end.
