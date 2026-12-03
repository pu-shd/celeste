// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_mac_appearance;

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

interface

uses Classes;

function FollowMacAppearance: Boolean;
procedure SetFollowMacAppearance(Follow: Boolean);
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
  FollowAppearanceKey = 'FollowMacOSAppearance';
  EffectiveAppearanceKey = 'effectiveAppearance';

var
  Observer: TMacAppearanceObserver;

function FollowMacAppearance: Boolean;
begin
  Result := NSUserDefaults.standardUserDefaults.boolForKey(NSStr(FollowAppearanceKey));
end;

procedure SetFollowMacAppearance(Follow: Boolean);
begin
  NSUserDefaults.standardUserDefaults.setBool_forKey(Follow, NSStr(FollowAppearanceKey));
  ApplyMacAppearance;
end;

procedure ApplyMacAppearance;
begin
  if FollowMacAppearance then
    NSApp.setAppearance(nil)
  else
    NSApp.setAppearance(NSAppearance.appearanceNamed(NSAppearanceNameAqua));
  NSAppearance.setCurrentAppearance(NSApp.effectiveAppearance);
end;

function MacAppearanceIsDark: Boolean;
var
  Name: NSString;
begin
  Name := NSApp.effectiveAppearance.name;
  Result := Name.isEqualToString(NSStr('NSAppearanceNameDarkAqua')) or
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
