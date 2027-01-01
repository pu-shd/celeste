// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_data_settings;

{ The app-wide settings that the macOS Settings window holds in place of
  Chart > Update and the SAMP page of Telescope Settings: where Celeste
  downloads orbital elements, satellite elements and DSS pictures, whether
  it asks first, the proxy, and SAMP.

  Settings > Data and the proxy part of Settings > Network edit a copy of
  the configuration through the Chart > Update page. Only these fields are
  copied back to the running configuration, so the copy never turns back a
  setting changed elsewhere, and each change is written to the
  configuration file at once, as the other Settings panes do. The keys are
  the ones Celeste reads at startup.

  Settings > Appearance likewise holds the app-wide choices of Chart >
  Display: the icon theme, night vision's colour, the chart information in
  the menu bar, the position in the title bar, and text-only object
  details. Settings > Advanced holds where and how animations are recorded
  to a movie and where DSS pictures are kept, from Date, Time, & Calendar
  and Pictures. }

{$mode objfpc}{$H+}

interface

uses Classes, IniFiles, u_constant;

const
  { The SAMP choices by key, as Settings > Sharing names them. }
  SampKeys: array[0..8] of string = ('autoconnect', 'subscribeCoord', 'confirmCoord',
    'subscribeImage', 'confirmImage', 'keepImages', 'subscribeTable', 'confirmTable',
    'keepTables');

const
  { Appearance's switches held in the configuration, by key, as Settings
    names them. Show chart information is not one on macOS: its menu bar
    icon (menuBarIcon) shows the chart's details instead. }
  DisplayFlagKeys: array[0..1] of string = ('titlePosition', 'textOnlyDetail');
  { The [main] key of Appearance's menu bar icon, off by default. }
  MenuBarIconConfigKey = 'MenuBarIcon';
  { Night vision's colours, in the order of NightColor. }
  NightColorCount = 2;

{ The configuration key for one of Appearance's switches, such as
  'ShowTitlePos', or '' for a key that is not one. }
function DisplayConfigKey(const Key: string): string;
function DisplayFlagOf(Main: Tconf_main; const Key: string): Boolean;
{ Returns False, changing nothing, for a key that is not one. }
function SetDisplayFlagOf(Main: Tconf_main; const Key: string; Value: Boolean): Boolean;
{ The icon themes in Themes, a folder holding one folder per theme with a
  daylight folder, sorted, one per line. }
function ThemeNamesIn(const Themes: string): string;
{ The line of Name in Lines, one choice per line, or -1. }
function LineIndex(const Lines, Name: string): Integer;
{ Line Index of Lines, or ''. }
function LineAt(const Lines: string; Index: Integer): string;

resourcestring
  rsRecordingFpsInvalid = 'Enter a number of frames a second from 1 to 100.';
  rsRecordingSizeInvalid = 'Enter a number of pixels from 16 to 10000.';
  rsRecordingFormatInvalid = 'Enter a file name extension, such as .avi or .mp4.';
  rsSettingUnknown = 'This setting is not available.';

const
  { Recording's and the archive's texts by key. }
  SettingTextKeys: array[0..8] of string = ('animFolder', 'animPrefix', 'animFormat',
    'animFps', 'animWidth', 'animHeight', 'animOptions', 'ffmpeg', 'archiveFolder');
  { The archive's switches by key. }
  ArchiveFlagKeys: array[0..1] of string = ('archive', 'archivePrompt');
  { A movie's size choices, in the order of AnimSize; the last is AnimSx by
    AnimSy. }
  AnimSizeCount = 6;
  AnimFreeSize = 5;

{ A recording or archive text. }
function SettingTextOf(Main: Tconf_main; Dss: Tconf_dss; const Key: string): string;
{ Sets a recording or archive text; returns '' or why Value was refused,
  changing nothing. Section, ConfigKey and Stored name what to save. An
  empty ffmpeg option list takes the default. }
function UseSettingTextOf(Main: Tconf_main; Dss: Tconf_dss; const Key, Value: string;
  out Section, ConfigKey, Stored: string): string;
{ An archive switch; False for a key that is not one. }
function ArchiveFlagOf(Dss: Tconf_dss; const Key: string): Boolean;
{ Returns False, changing nothing, for a key that is not one. }
function SetArchiveFlagOf(Dss: Tconf_dss; const Key: string; Value: Boolean): Boolean;

{ A text that changes when a field Settings > Data or the proxy holds
  changes. }
function DataSettingsState(Main: Tconf_main; Dss: Tconf_dss): string;
{ Copies those fields, and no others, from Source to Target. }
procedure CopyDataSettings(Source, Target: Tconf_main; SourceDss, TargetDss: Tconf_dss);
{ Writes those fields to Ini under the keys Celeste reads at startup. }
procedure WriteDataSettings(Ini: TCustomIniFile; Main: Tconf_main; Dss: Tconf_dss);
{ Whether Ini turns the menu bar icon on. }
function MenuBarIconIn(Ini: TCustomIniFile): Boolean;

{ The configuration key for a SAMP choice, such as 'SampAutoconnect', or ''
  for a key that is not one. }
function SampConfigKey(const Key: string): string;
{ A SAMP choice; False for a key that is not one. }
function SampFlagOf(Main: Tconf_main; const Key: string): Boolean;
{ Sets a SAMP choice; returns False, changing nothing, for a key that is not
  one. }
function SetSampFlagOf(Main: Tconf_main; const Key: string; Value: Boolean): Boolean;
{ Whether a SAMP choice can be changed: asking first and keeping apply only
  to what is received. }
function SampFlagEnabled(Main: Tconf_main; const Key: string): Boolean;

implementation

uses SysUtils;

function ListState(List: TStrings): string;
begin
  Result := IntToStr(List.Count) + #1 + List.Text;
end;

function DataSettingsState(Main: Tconf_main; Dss: Tconf_dss): string;
var
  i: Integer;
begin
  Result := ListState(Main.CometUrlList) + #2 + ListState(Main.AsteroidUrlList) + #2 +
    ListState(Main.TleUrlList) + #2 + BoolToStr(Main.ConfirmDownload, '1', '0') +
    BoolToStr(Main.HttpProxy, '1', '0') + BoolToStr(Main.SocksProxy, '1', '0') +
    BoolToStr(Main.FtpPassive, '1', '0') + #2 + Main.SocksType + #2 + Main.ProxyHost +
    #2 + Main.ProxyPort + #2 + Main.ProxyUser + #2 + Main.ProxyPass + #2 + Main.AnonPass;
  for i := 1 to MaxDSSurl do
    Result := Result + #2 + Dss.DSSurl[i, 0] + #1 + Dss.DSSurl[i, 1];
end;

procedure CopyDataSettings(Source, Target: Tconf_main; SourceDss, TargetDss: Tconf_dss);
var
  i: Integer;
begin
  Target.CometUrlList.Assign(Source.CometUrlList);
  Target.AsteroidUrlList.Assign(Source.AsteroidUrlList);
  Target.TleUrlList.Assign(Source.TleUrlList);
  Target.ConfirmDownload := Source.ConfirmDownload;
  Target.HttpProxy := Source.HttpProxy;
  Target.SocksProxy := Source.SocksProxy;
  Target.SocksType := Source.SocksType;
  Target.FtpPassive := Source.FtpPassive;
  Target.ProxyHost := Source.ProxyHost;
  Target.ProxyPort := Source.ProxyPort;
  Target.ProxyUser := Source.ProxyUser;
  Target.ProxyPass := Source.ProxyPass;
  Target.AnonPass := Source.AnonPass;
  for i := 1 to MaxDSSurl do
  begin
    TargetDss.DSSurl[i, 0] := SourceDss.DSSurl[i, 0];
    TargetDss.DSSurl[i, 1] := SourceDss.DSSurl[i, 1];
  end;
end;

procedure WriteList(Ini: TCustomIniFile; const Name: string; List: TStrings);
var
  i: Integer;
begin
  Ini.WriteInteger('main', Name + 'Count', List.Count);
  for i := 1 to List.Count do
    Ini.WriteString('main', Name + IntToStr(i), List[i - 1]);
end;

function MenuBarIconIn(Ini: TCustomIniFile): Boolean;
begin
  Result := Ini.ReadBool('main', MenuBarIconConfigKey, False);
end;

procedure WriteDataSettings(Ini: TCustomIniFile; Main: Tconf_main; Dss: Tconf_dss);
var
  i: Integer;
begin
  Ini.WriteBool('main', 'HttpProxy', Main.HttpProxy);
  Ini.WriteBool('main', 'SocksProxy', Main.SocksProxy);
  Ini.WriteString('main', 'SocksType', Main.SocksType);
  Ini.WriteBool('main', 'FtpPassive', Main.FtpPassive);
  Ini.WriteBool('main', 'ConfirmDownload', Main.ConfirmDownload);
  Ini.WriteString('main', 'ProxyHost', Main.ProxyHost);
  Ini.WriteString('main', 'ProxyPort', Main.ProxyPort);
  Ini.WriteString('main', 'ProxyUser', Main.ProxyUser);
  Ini.WriteString('main', 'ProxyPass', Main.ProxyPass);
  Ini.WriteString('main', 'AnonPass', Main.AnonPass);
  WriteList(Ini, 'CometUrl', Main.CometUrlList);
  WriteList(Ini, 'AsteroidUrl', Main.AsteroidUrlList);
  WriteList(Ini, 'TleUrl', Main.TleUrlList);
  for i := 1 to MaxDSSurl do
  begin
    Ini.WriteString('dss', 'DSSurlName' + IntToStr(i), Dss.DSSurl[i, 0]);
    Ini.WriteString('dss', 'DSSurl' + IntToStr(i), Dss.DSSurl[i, 1]);
  end;
end;

function DisplayConfigKey(const Key: string): string;
begin
  if Key = 'titlePosition' then
    Result := 'ShowTitlePos'
  else if Key = 'textOnlyDetail' then
    Result := 'TextOnlyDetail'
  else
    Result := '';
end;

function DisplayFlagOf(Main: Tconf_main; const Key: string): Boolean;
begin
  case DisplayConfigKey(Key) of
    'ShowTitlePos': Result := Main.ShowTitlePos;
    'TextOnlyDetail': Result := Main.TextOnlyDetail;
  else
    Result := False;
  end;
end;

function SetDisplayFlagOf(Main: Tconf_main; const Key: string; Value: Boolean): Boolean;
begin
  Result := True;
  case DisplayConfigKey(Key) of
    'ShowTitlePos': Main.ShowTitlePos := Value;
    'TextOnlyDetail': Main.TextOnlyDetail := Value;
  else
    Result := False;
  end;
end;

function ThemeNamesIn(const Themes: string): string;
var
  Found: TSearchRec;
  Names: TStringList;
  Folder: string;
begin
  Names := TStringList.Create;
  try
    Names.Sorted := True;
    Folder := IncludeTrailingPathDelimiter(Themes);
    // As Chart > Display lists them: a theme has a daylight folder.
    if FindFirst(Folder + '*', faDirectory, Found) = 0 then
    try
      repeat
        if ((Found.Attr and faDirectory) <> 0) and (Found.Name <> '.') and
          (Found.Name <> '..') and DirectoryExists(Folder + Found.Name +
          PathDelim + 'daylight') then
          Names.Add(Found.Name);
      until FindNext(Found) <> 0;
    finally
      FindClose(Found);
    end;
    Result := '';
    for Folder in Names do
    begin
      if Result <> '' then
        Result := Result + #10;
      Result := Result + Folder;
    end;
  finally
    Names.Free;
  end;
end;

function LineIndex(const Lines, Name: string): Integer;
var
  Rest, Line: string;
  Cut: Integer;
begin
  Result := -1;
  if Lines = '' then
    Exit;
  Rest := Lines;
  Result := 0;
  repeat
    Cut := Pos(#10, Rest);
    if Cut = 0 then
    begin
      Line := Rest;
      Rest := '';
    end
    else
    begin
      Line := Copy(Rest, 1, Cut - 1);
      Rest := Copy(Rest, Cut + 1, MaxInt);
    end;
    if Line = Name then
      Exit;
    Inc(Result);
  until Cut = 0;
  Result := -1;
end;

function LineAt(const Lines: string; Index: Integer): string;
var
  Rest: string;
  Cut, i: Integer;
begin
  Result := '';
  if Index < 0 then
    Exit;
  Rest := Lines;
  for i := 0 to Index do
  begin
    if Rest = '' then
      Exit('');
    Cut := Pos(#10, Rest);
    if Cut = 0 then
    begin
      Result := Rest;
      Rest := '';
    end
    else
    begin
      Result := Copy(Rest, 1, Cut - 1);
      Rest := Copy(Rest, Cut + 1, MaxInt);
    end;
  end;
end;

function SettingTextOf(Main: Tconf_main; Dss: Tconf_dss; const Key: string): string;
begin
  case Key of
    'animFolder': Result := Main.AnimRecDir;
    'animPrefix': Result := Main.AnimRecPrefix;
    'animFormat': Result := Main.AnimRecExt;
    'animFps': Result := IntToStr(Round(Main.AnimFps));
    'animWidth': Result := IntToStr(Main.AnimSx);
    'animHeight': Result := IntToStr(Main.AnimSy);
    'animOptions': Result := Main.AnimOpt;
    'ffmpeg': Result := Main.Animffmpeg;
    'archiveFolder': Result := Dss.dssarchivedir;
  else
    Result := '';
  end;
end;

function UseSettingTextOf(Main: Tconf_main; Dss: Tconf_dss; const Key, Value: string;
  out Section, ConfigKey, Stored: string): string;
var
  Text: string;
  Number: Integer;
begin
  Result := '';
  Section := 'main';
  ConfigKey := '';
  Text := Trim(Value);
  Stored := Text;
  case Key of
    'animFolder':
      begin
        ConfigKey := 'AnimRecDir';
        Main.AnimRecDir := Text;
      end;
    'animPrefix':
      begin
        ConfigKey := 'AnimRecPrefix';
        Main.AnimRecPrefix := Text;
      end;
    'animFormat':
      begin
        // As Date, Time, & Calendar keeps it: with its dot.
        if (Text <> '') and (Text[1] <> '.') then
          Text := '.' + Text;
        if (Length(Text) < 2) or (Pos(' ', Text) > 0) or (Pos('/', Text) > 0) then
          Exit(rsRecordingFormatInvalid);
        ConfigKey := 'AnimRecExt';
        Stored := Text;
        Main.AnimRecExt := Text;
      end;
    'animFps':
      begin
        if not TryStrToInt(Text, Number) or (Number < 1) or (Number > 100) then
          Exit(rsRecordingFpsInvalid);
        ConfigKey := 'AnimFps';
        Stored := IntToStr(Number);
        Main.AnimFps := Number;
      end;
    'animWidth', 'animHeight':
      begin
        if not TryStrToInt(Text, Number) or (Number < 16) or (Number > 10000) then
          Exit(rsRecordingSizeInvalid);
        Stored := IntToStr(Number);
        if Key = 'animWidth' then
        begin
          ConfigKey := 'AnimSx';
          Main.AnimSx := Number;
        end
        else
        begin
          ConfigKey := 'AnimSy';
          Main.AnimSy := Number;
        end;
      end;
    'animOptions':
      begin
        if Text = '' then
          Text := DefaultffmpegOptions;
        ConfigKey := 'AnimOpt';
        Stored := Text;
        Main.AnimOpt := Text;
      end;
    'ffmpeg':
      begin
        ConfigKey := 'Animffmpeg';
        Main.Animffmpeg := Text;
      end;
    'archiveFolder':
      begin
        Section := 'dss';
        ConfigKey := 'dssarchivedir';
        Dss.dssarchivedir := Text;
      end;
  else
    begin
      ConfigKey := '';
      Result := rsSettingUnknown;
    end;
  end;
end;

function ArchiveFlagOf(Dss: Tconf_dss; const Key: string): Boolean;
begin
  if Key = 'archive' then
    Result := Dss.dssarchive
  else if Key = 'archivePrompt' then
    Result := Dss.dssarchiveprompt
  else
    Result := False;
end;

function SetArchiveFlagOf(Dss: Tconf_dss; const Key: string; Value: Boolean): Boolean;
begin
  Result := True;
  if Key = 'archive' then
    Dss.dssarchive := Value
  else if Key = 'archivePrompt' then
    Dss.dssarchiveprompt := Value
  else
    Result := False;
end;

function SampConfigKey(const Key: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := Low(SampKeys) to High(SampKeys) do
    if SampKeys[i] = Key then
      Exit('Samp' + UpCase(Key[1]) + Copy(Key, 2, MaxInt));
end;

function SampFlagOf(Main: Tconf_main; const Key: string): Boolean;
begin
  case SampConfigKey(Key) of
    'SampAutoconnect': Result := Main.SampAutoconnect;
    'SampSubscribeCoord': Result := Main.SampSubscribeCoord;
    'SampConfirmCoord': Result := Main.SampConfirmCoord;
    'SampSubscribeImage': Result := Main.SampSubscribeImage;
    'SampConfirmImage': Result := Main.SampConfirmImage;
    'SampKeepImages': Result := Main.SampKeepImages;
    'SampSubscribeTable': Result := Main.SampSubscribeTable;
    'SampConfirmTable': Result := Main.SampConfirmTable;
    'SampKeepTables': Result := Main.SampKeepTables;
  else
    Result := False;
  end;
end;

function SetSampFlagOf(Main: Tconf_main; const Key: string; Value: Boolean): Boolean;
begin
  Result := True;
  case SampConfigKey(Key) of
    'SampAutoconnect': Main.SampAutoconnect := Value;
    'SampSubscribeCoord': Main.SampSubscribeCoord := Value;
    'SampConfirmCoord': Main.SampConfirmCoord := Value;
    'SampSubscribeImage': Main.SampSubscribeImage := Value;
    'SampConfirmImage': Main.SampConfirmImage := Value;
    'SampKeepImages': Main.SampKeepImages := Value;
    'SampSubscribeTable': Main.SampSubscribeTable := Value;
    'SampConfirmTable': Main.SampConfirmTable := Value;
    'SampKeepTables': Main.SampKeepTables := Value;
  else
    Result := False;
  end;
end;

function SampFlagEnabled(Main: Tconf_main; const Key: string): Boolean;
begin
  if Key = 'confirmCoord' then
    Result := Main.SampSubscribeCoord
  else if (Key = 'confirmImage') or (Key = 'keepImages') then
    Result := Main.SampSubscribeImage
  else if (Key = 'confirmTable') or (Key = 'keepTables') then
    Result := Main.SampSubscribeTable
  else
    Result := SampConfigKey(Key) <> '';
end;

end.
