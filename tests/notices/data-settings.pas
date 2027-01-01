// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program DataSettings;

{ Settings > Data and the proxy edit a copy of the configuration through the
  Chart > Update page. Copying the whole copy back, as Chart > Update's Apply
  did, would turn back settings changed in other panes since the copy was
  made, such as the TCP/IP server's port. These checks guard that only the
  fields these panes hold are copied, that every one of them is, and that
  they are written under the keys Celeste reads at startup. SAMP's choices
  are set by key, and asking first or keeping applies only to what is
  received. Settings > Appearance's chart switches and choices are named by
  key too, its theme list is the themes Chart > Display lists, and its menu
  bar icon is read from the configuration file. Settings > Advanced's
  recording and DSS archive refuse values Date, Time, & Calendar would not
  keep, and name the keys Celeste reads. }

{$mode objfpc}{$H+}

uses Interfaces, Classes, SysUtils, IniFiles, u_constant, cu_data_settings;

var
  Checks: Integer = 0;

procedure Require(Value: Boolean; const Description: string);
begin
  Inc(Checks);
  if not Value then
  begin
    WriteLn('FAIL: ', Description);
    Halt(1);
  end;
end;

var
  Page, Live, Read: Tconf_main;
  PageDss, LiveDss: Tconf_dss;
  Ini: TMemIniFile;
  Before, Key: string;
  Name, Themes, Section, ConfigKey, Stored: string;

begin
  Page := Tconf_main.Create;
  Live := Tconf_main.Create;
  Read := Tconf_main.Create;
  PageDss := Tconf_dss.Create;
  LiveDss := Tconf_dss.Create;
  Name := GetTempFileName('', 'data-settings');
  try
    Live.ServerIPport := '3292';
    Live.ProxyHost := 'old.example';
    Live.CometUrlList.Text := 'https://comets.example/old';
    LiveDss.DSSurl[1, 0] := 'Old';
    LiveDss.OnlineDSSid := 1;
    Page.Assign(Live);
    PageDss.Assign(LiveDss);
    Before := DataSettingsState(Page, PageDss);
    Require(Before = DataSettingsState(Live, LiveDss), 'a fresh copy matches its source');

    // Another pane changes the server port after the copy was made.
    Live.ServerIPport := '4000';
    Page.AsteroidUrlList.Text := 'https://a.example/1' + LineEnding + 'https://a.example/2';
    Page.TleUrlList.Text := 'https://tle.example/1';
    Page.CometUrlList.Text := 'https://comets.example/new';
    Page.ConfirmDownload := not Live.ConfirmDownload;
    Page.HttpProxy := True;
    Page.SocksProxy := True;
    Page.SocksType := 'Socks4';
    Page.FtpPassive := not Live.FtpPassive;
    Page.ProxyHost := 'proxy.example';
    Page.ProxyPort := '8080';
    Page.ProxyUser := 'user';
    Page.ProxyPass := 'synthetic-password';
    Page.AnonPass := 'anon@example.com';
    PageDss.DSSurl[1, 0] := 'New';
    PageDss.DSSurl[MaxDSSurl, 1] := 'https://dss.example/last';
    PageDss.OnlineDSSid := 7;
    Require(DataSettingsState(Page, PageDss) <> Before, 'a change on the page is seen');

    CopyDataSettings(Page, Live, PageDss, LiveDss);
    Require(Live.ServerIPport = '4000', 'a setting of another pane is not turned back');
    Require(LiveDss.OnlineDSSid = 1, 'the picture server chosen in Pictures is kept');
    Require(DataSettingsState(Live, LiveDss) = DataSettingsState(Page, PageDss),
      'every field the panes hold is copied');
    Require(Live.AsteroidUrlList.Count = 2, 'the asteroid list is copied');
    Require(Live.ProxyPass = 'synthetic-password', 'the proxy password is copied');

    Ini := TMemIniFile.Create(Name);
    try
      Ini.WriteString('main', 'AsteroidUrl3', 'https://stale.example');
      WriteDataSettings(Ini, Live, LiveDss);
      Ini.UpdateFile;
    finally
      Ini.Free;
    end;
    Ini := TMemIniFile.Create(Name);
    try
      Require(Ini.ReadInteger('main', 'AsteroidUrlCount', 0) = 2,
        'the asteroid list is written with its count');
      Require(Ini.ReadString('main', 'AsteroidUrl2', '') = 'https://a.example/2',
        'each asteroid address is written under its number');
      Require(Ini.ReadString('main', 'CometUrl1', '') = 'https://comets.example/new',
        'the comet list is written');
      Require(Ini.ReadString('main', 'TleUrl1', '') = 'https://tle.example/1',
        'the satellite list is written');
      Require(Ini.ReadBool('main', 'HttpProxy', False) and
        Ini.ReadBool('main', 'SocksProxy', False), 'the proxy switches are written');
      Require((Ini.ReadString('main', 'SocksType', '') = 'Socks4') and
        (Ini.ReadString('main', 'ProxyHost', '') = 'proxy.example') and
        (Ini.ReadString('main', 'ProxyPort', '') = '8080') and
        (Ini.ReadString('main', 'ProxyUser', '') = 'user') and
        (Ini.ReadString('main', 'AnonPass', '') = 'anon@example.com'),
        'the proxy server and FTP password are written');
      Require(Ini.ReadBool('main', 'ConfirmDownload', Live.ConfirmDownload) =
        Live.ConfirmDownload, 'asking before downloading is written');
      Require(Ini.ReadBool('main', 'FtpPassive', not Live.FtpPassive) = Live.FtpPassive,
        'FTP passive mode is written');
      Require((Ini.ReadString('dss', 'DSSurlName1', '') = 'New') and
        (Ini.ReadString('dss', 'DSSurl' + IntToStr(MaxDSSurl), '') =
        'https://dss.example/last'), 'the DSS servers are written');
      Require(not Ini.ValueExists('main', 'ServerIPport'),
        'only the fields these panes hold are written');
    finally
      Ini.Free;
    end;

    for Key in SampKeys do
    begin
      Require(SampConfigKey(Key) <> '', 'SAMP key ' + Key + ' has a configuration key');
      Require(SetSampFlagOf(Live, Key, True) and SampFlagOf(Live, Key),
        'SAMP ' + Key + ' turns on');
      Require(SetSampFlagOf(Live, Key, False) and not SampFlagOf(Live, Key),
        'SAMP ' + Key + ' turns off');
    end;
    Require(SampConfigKey('keepTables') = 'SampKeepTables',
      'SAMP keys name the configuration keys Celeste reads');
    Require(SampConfigKey('ServerIPport') = '', 'an unknown key is refused');
    Require(not SetSampFlagOf(Live, 'nothing', True), 'an unknown key changes nothing');
    Live.SampSubscribeTable := False;
    Require(not SampFlagEnabled(Live, 'keepTables') and
      not SampFlagEnabled(Live, 'confirmTable'),
      'keeping and asking apply only to tables received');
    Live.SampSubscribeTable := True;
    Require(SampFlagEnabled(Live, 'keepTables'), 'they apply once tables are received');
    Require(SampFlagEnabled(Live, 'autoconnect'), 'connecting at startup always applies');

    for Key in DisplayFlagKeys do
    begin
      Require(DisplayConfigKey(Key) <> '', 'display key ' + Key + ' has a configuration key');
      Require(SetDisplayFlagOf(Live, Key, True) and DisplayFlagOf(Live, Key),
        'display ' + Key + ' turns on');
      Require(SetDisplayFlagOf(Live, Key, False) and not DisplayFlagOf(Live, Key),
        'display ' + Key + ' turns off');
    end;
    Require((DisplayConfigKey('titlePosition') = 'ShowTitlePos') and
      (DisplayConfigKey('textOnlyDetail') = 'TextOnlyDetail'),
      'display keys name the configuration keys Celeste reads');
    Require(not SetDisplayFlagOf(Live, 'ShowTitlePos', True),
      'a configuration key is not a display key');
    // On macOS the menu bar icon replaces the chart information as text,
    // which crowded the menu bar: it is no switch of the configuration.
    Require((DisplayConfigKey('chartInfo') = '') and
      not SetDisplayFlagOf(Live, 'chartInfo', True),
      'the chart information in the menu bar is not offered');
    Ini := TMemIniFile.Create('');
    try
      Require(not MenuBarIconIn(Ini), 'the menu bar icon is off by default');
      Ini.WriteString('main', MenuBarIconConfigKey, '1');
      Require(MenuBarIconIn(Ini), 'the menu bar icon is read from [main] MenuBarIcon');
      Ini.WriteString('main', MenuBarIconConfigKey, '0');
      Require(not MenuBarIconIn(Ini), 'and turned off there');
    finally
      Ini.Free;
    end;

    Themes := IncludeTrailingPathDelimiter(GetTempDir) + 'data-settings-themes';
    ForceDirectories(Themes + '/zeta/daylight');
    ForceDirectories(Themes + '/default/daylight');
    ForceDirectories(Themes + '/broken');
    Require(ThemeNamesIn(Themes) = 'default' + #10 + 'zeta',
      'themes with a daylight folder are listed, sorted');
    Require(ThemeNamesIn(Themes + '/missing') = '', 'a missing folder lists no themes');
    RemoveDir(Themes + '/zeta/daylight');
    RemoveDir(Themes + '/zeta');
    RemoveDir(Themes + '/default/daylight');
    RemoveDir(Themes + '/default');
    RemoveDir(Themes + '/broken');
    RemoveDir(Themes);
    Require((LineIndex('a' + #10 + 'b' + #10 + 'c', 'c') = 2) and
      (LineIndex('a' + #10 + 'b', 'x') = -1) and (LineIndex('', 'a') = -1),
      'a name is found by its line');
    Require((LineAt('a' + #10 + 'b', 1) = 'b') and (LineAt('a' + #10 + 'b', 2) = '') and
      (LineAt('a', -1) = ''), 'a line is read by its index');

    Require((UseSettingTextOf(Live, LiveDss, 'animFormat', 'mp4', Section, ConfigKey,
      Stored) = '') and (Live.AnimRecExt = '.mp4') and (Stored = '.mp4') and
      (ConfigKey = 'AnimRecExt') and (Section = 'main'),
      'a movie format gains its dot, as Date, Time, & Calendar keeps it');
    Require((UseSettingTextOf(Live, LiveDss, 'animFormat', '.', Section, ConfigKey,
      Stored) <> '') and (Live.AnimRecExt = '.mp4'), 'an empty format is refused');
    Require((UseSettingTextOf(Live, LiveDss, 'animFps', '25', Section, ConfigKey,
      Stored) = '') and (Round(Live.AnimFps) = 25) and (ConfigKey = 'AnimFps'),
      'frames a second are kept');
    Require((UseSettingTextOf(Live, LiveDss, 'animFps', '0', Section, ConfigKey,
      Stored) <> '') and (UseSettingTextOf(Live, LiveDss, 'animFps', 'fast', Section,
      ConfigKey, Stored) <> '') and (Round(Live.AnimFps) = 25),
      'frames a second outside 1 to 100 are refused');
    Require((UseSettingTextOf(Live, LiveDss, 'animWidth', '1280', Section, ConfigKey,
      Stored) = '') and (Live.AnimSx = 1280) and (ConfigKey = 'AnimSx') and
      (UseSettingTextOf(Live, LiveDss, 'animHeight', '8', Section, ConfigKey,
      Stored) <> ''), 'a movie size is kept, and a tiny one refused');
    Require((UseSettingTextOf(Live, LiveDss, 'animOptions', ' ', Section, ConfigKey,
      Stored) = '') and (Live.AnimOpt = DefaultffmpegOptions),
      'empty ffmpeg options take the default');
    Require((UseSettingTextOf(Live, LiveDss, 'archiveFolder', '/tmp/dss', Section,
      ConfigKey, Stored) = '') and (Section = 'dss') and (ConfigKey = 'dssarchivedir') and
      (LiveDss.dssarchivedir = '/tmp/dss') and
      (SettingTextOf(Live, LiveDss, 'archiveFolder') = '/tmp/dss'),
      'the DSS archive folder is kept in the dss section');
    Live.AnimSy := 720;
    for Key in SettingTextKeys do
      Require(UseSettingTextOf(Live, LiveDss, Key, SettingTextOf(Live, LiveDss, Key),
        Section, ConfigKey, Stored) = '', 'text ' + Key + ' takes back its own value');
    Require(UseSettingTextOf(Live, LiveDss, 'ServerIPport', '1', Section, ConfigKey,
      Stored) <> '', 'an unknown text key is refused');
    for Key in ArchiveFlagKeys do
      Require(SetArchiveFlagOf(LiveDss, Key, True) and ArchiveFlagOf(LiveDss, Key) and
        SetArchiveFlagOf(LiveDss, Key, False) and not ArchiveFlagOf(LiveDss, Key),
        'archive ' + Key + ' turns on and off');
    Require(not SetArchiveFlagOf(LiveDss, 'nothing', True), 'an unknown archive key is refused');
  finally
    DeleteFile(Name);
    Page.Free;
    Live.Free;
    Read.Free;
    PageDss.Free;
    LiveDss.Free;
  end;
  WriteLn('PASS: ', Checks, ' data settings checks');
end.
