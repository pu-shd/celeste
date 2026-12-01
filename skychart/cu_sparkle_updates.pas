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

implementation

uses CocoaAll;

type
  NSObjectClass = class of NSObject;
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
  TSparkleSettingsTarget = objcclass(NSObject)
    procedure automaticChecksChanged(Sender: NSButton); message 'automaticChecksChanged:';
  end;

var
  Controller: TSparkleController;
  SettingsTarget: TSparkleSettingsTarget;
  SettingsWindow: NSWindow;
  AutoCheck: NSButton;
  UnavailableLabel: NSTextField;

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
    Controller := TSparkleController(
      TSparkleController(ControllerClass.alloc).initWithStartingUpdater(True, nil, nil)
    );
end;

function CheckForSparkleUpdates: Boolean;
begin
  StartSparkleUpdates;
  Result := Controller <> nil;
  if Result then Controller.checkForUpdates(nil);
end;

procedure TSparkleSettingsTarget.automaticChecksChanged(Sender: NSButton);
begin
  if Controller <> nil then
    Controller.updater.setAutomaticallyChecksForUpdates(Sender.state = NSOnState);
end;

procedure ShowSparkleSettings;
var
  View: NSView;
  Updater: TSparkleUpdater;
begin
  StartSparkleUpdates;
  if SettingsWindow = nil then
  begin
    SettingsWindow := NSWindow.alloc.initWithContentRect_styleMask_backing_defer(
      NSMakeRect(0, 0, 350, 88), NSTitledWindowMask or NSClosableWindowMask,
      NSBackingStoreBuffered, False
    );
    SettingsWindow.setTitle(NSStr('Settings'));
    SettingsWindow.setReleasedWhenClosed(False);
    View := NSView(SettingsWindow.contentView);
    SettingsTarget := TSparkleSettingsTarget.alloc.init;
    AutoCheck := NSButton.alloc.initWithFrame(NSMakeRect(20, 48, 310, 20));
    AutoCheck.setButtonType(NSSwitchButton);
    AutoCheck.setTitle(NSStr('Automatically check for updates'));
    AutoCheck.setTarget(SettingsTarget);
    AutoCheck.setAction(ObjCSelector('automaticChecksChanged:'));
    View.addSubview(AutoCheck);
    AutoCheck.release;
    UnavailableLabel := NSTextField.alloc.initWithFrame(NSMakeRect(20, 18, 310, 20));
    UnavailableLabel.setStringValue(NSStr('Automatic update checks are unavailable.'));
    UnavailableLabel.setEditable(False);
    UnavailableLabel.setBordered(False);
    UnavailableLabel.setDrawsBackground(False);
    View.addSubview(UnavailableLabel);
    UnavailableLabel.release;
    SettingsWindow.center;
  end;
  Updater := nil;
  if Controller <> nil then Updater := Controller.updater;
  AutoCheck.setEnabled(Updater <> nil);
  UnavailableLabel.setHidden(Updater <> nil);
  if (Updater <> nil) and Updater.automaticallyChecksForUpdates then
    AutoCheck.setState(NSOnState)
  else
    AutoCheck.setState(NSOffState);
  SettingsWindow.makeKeyAndOrderFront(nil);
end;

finalization
  if SettingsWindow <> nil then SettingsWindow.release;
  if SettingsTarget <> nil then SettingsTarget.release;
  if Controller <> nil then Controller.release;

end.
