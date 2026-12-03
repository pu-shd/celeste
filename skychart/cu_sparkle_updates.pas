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

uses CocoaAll, SysUtils, cu_branding, cu_mac_appearance, cu_update_downloads;

resourcestring
  rsFollowMacAppearance = 'Follow macOS appearance';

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
  TSparkleUpdateItem = objcclass external name 'SUAppcastItem' (NSObject)
    function displayVersionString: NSString; message 'displayVersionString';
  end;
  TSparkleSettingsTarget = objcclass(NSObject)
    procedure appearanceChanged(Sender: NSButton); message 'appearanceChanged:';
    procedure automaticChecksChanged(Sender: NSButton); message 'automaticChecksChanged:';
    procedure automaticDownloadsChanged(Sender: NSButton); message 'automaticDownloadsChanged:';
    procedure checkNow(Sender: NSButton); message 'checkNow:';
    procedure didFindUpdate(Updater: TSparkleUpdater; Item: TSparkleUpdateItem);
      message 'updater:didFindValidUpdate:';
  end;

var
  Controller: TSparkleController;
  SettingsTarget: TSparkleSettingsTarget;
  SettingsWindow: NSWindow;
  FollowAppearance, AutoCheck, AutoDownload: NSButton;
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

procedure TSparkleSettingsTarget.appearanceChanged(Sender: NSButton);
begin
  SetFollowMacAppearance(Sender.state = NSOnState);
end;

procedure TSparkleSettingsTarget.automaticChecksChanged(Sender: NSButton);
begin
  if Controller <> nil then
  begin
    Controller.updater.setAutomaticallyChecksForUpdates(Sender.state = NSOnState);
    AutoDownload.setEnabled(Sender.state = NSOnState);
  end;
end;

procedure TSparkleSettingsTarget.automaticDownloadsChanged(Sender: NSButton);
begin
  SetAutomaticUpdateDownloads(Sender.state = NSOnState);
end;

procedure TSparkleSettingsTarget.checkNow(Sender: NSButton);
begin
  if not CheckForSparkleUpdates then
    NSWorkspace.sharedWorkspace.openURL(NSURL.URLWithString(NSStr(ProductReleasesURL)));
end;

procedure TSparkleSettingsTarget.didFindUpdate(Updater: TSparkleUpdater; Item: TSparkleUpdateItem);
var
  Version: NSString;
begin
  Version := Item.displayVersionString;
  if Version <> nil then QueueUpdateDownload(StrPas(Version.UTF8String));
end;

procedure ShowSparkleSettings;
var
  View: NSView;
  Updater: TSparkleUpdater;
  CheckNowButton: NSButton;
  ChecksEnabled: Boolean;
begin
  StartSparkleUpdates;
  if SettingsWindow = nil then
  begin
    SettingsWindow := NSWindow.alloc.initWithContentRect_styleMask_backing_defer(
      NSMakeRect(0, 0, 360, 177), NSTitledWindowMask or NSClosableWindowMask,
      NSBackingStoreBuffered, False
    );
    SettingsWindow.setTitle(NSStr('Settings'));
    SettingsWindow.setReleasedWhenClosed(False);
    View := NSView(SettingsWindow.contentView);
    if SettingsTarget = nil then SettingsTarget := TSparkleSettingsTarget.alloc.init;
    FollowAppearance := NSButton.alloc.initWithFrame(NSMakeRect(20, 140, 320, 20));
    FollowAppearance.setButtonType(NSSwitchButton);
    FollowAppearance.setTitle(NSStr(rsFollowMacAppearance));
    FollowAppearance.setTarget(SettingsTarget);
    FollowAppearance.setAction(ObjCSelector('appearanceChanged:'));
    View.addSubview(FollowAppearance);
    FollowAppearance.release;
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
  if FollowMacAppearance then
    FollowAppearance.setState(NSOnState)
  else
    FollowAppearance.setState(NSOffState);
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

finalization
  if SettingsWindow <> nil then SettingsWindow.release;
  if SettingsTarget <> nil then SettingsTarget.release;
  if Controller <> nil then Controller.release;

end.
