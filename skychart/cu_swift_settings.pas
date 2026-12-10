// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_swift_settings;

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

interface

uses CocoaAll;

type
  TCelesteSettingsActions = objcprotocol external name 'CDCSettingsActions' (NSObjectProtocol)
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
    procedure checkForUpdates; message 'checkForUpdates';
  end;

  TCelesteSettingsModel = objcclass external name 'CDCSettingsModel' (NSObject)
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
  end;

  TCelesteSettingsWindow = objcclass external name 'CDCSettingsWindow' (NSWindow)
    class function makeWithActions(Actions: TCelesteSettingsActions; AppearanceLabel,
      CheckForUpdatesLabel: NSString): TCelesteSettingsWindow;
      message 'makeWithActions:appearanceLabel:checkForUpdatesLabel:';
    function settingsModel: TCelesteSettingsModel; message 'settingsModel';
    procedure showSettings; message 'showSettings';
    function tabViewController: NSTabViewController; message 'tabViewController';
    procedure selectPane(Index: NSInteger); message 'selectPane:';
  end;

implementation

end.
