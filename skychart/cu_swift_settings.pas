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
    function promptsToSaveOnChartClose: ObjCBOOL; message 'promptsToSaveOnChartClose';
    procedure setPromptsToSaveOnChartClose(Value: ObjCBOOL); message 'setPromptsToSaveOnChartClose:';
    function telescopeAutoconnectAvailable: ObjCBOOL; message 'telescopeAutoconnectAvailable';
    function telescopeAutoconnect: ObjCBOOL; message 'telescopeAutoconnect';
    procedure setTelescopeAutoconnect(Value: ObjCBOOL); message 'setTelescopeAutoconnect:';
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
  end;

  TCelesteSettingsWindow = objcclass external name 'CDCSettingsWindow' (NSWindow)
    class function makeWithActions(Actions: TCelesteSettingsActions; AppearanceLabel,
      CheckForUpdatesLabel: NSString): TCelesteSettingsWindow;
      message 'makeWithActions:appearanceLabel:checkForUpdatesLabel:';
    function settingsModel: TCelesteSettingsModel; message 'settingsModel';
    procedure showSettings; message 'showSettings';
    function tabViewController: NSTabViewController; message 'tabViewController';
    procedure selectPane(Index: NSInteger); message 'selectPane:';
    { Settings > Data and the proxy in Settings > Network show the Setup
      page these CDCSetupControls reach; nil leaves them unavailable. }
    procedure attachDataControls(Controls: NSObject); message 'attachDataControls:';
  end;

implementation

end.
