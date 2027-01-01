// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_update_progress;

{ The window the Data menu's downloads show on macOS: what is being
  updated, each step, the download's progress and Stop, then an alert that
  says what was updated or what failed.

  Upstream runs these updates by opening Solar System or the Calendar,
  pressing their download buttons, and closing them again, with a download
  dialog for each file and, for some, no message at the end. On macOS the
  windows came and went with no word of what had happened. Here the
  download runs on the threaded downloader (cu_httpdownload) and nothing
  else opens. The layout is macos/UpdateProgress.swift.

  Data > Update All runs the updates one after another in one window, whose
  Part line names the one running; their messages are kept and one alert at
  the end says what each did. Each update records where its data came from
  for Data Status (cu_data_status). }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, u_constant, cu_spacecraft;

resourcestring
  rsUpdatingDeltaT = 'Updating Delta T';
  rsUpdatingGRS = 'Updating the Great Red Spot';
  rsUpdatingComets = 'Updating Comet Elements';
  rsUpdatingAsteroids = 'Updating Asteroid Elements';
  rsUpdatingSatellites = 'Updating Satellite Elements';
  rsDownloadingOne = 'Downloading %s…';
  rsDownloadingPart = 'Downloading %s (%d of %d)…';
  rsLoadingData = 'Loading %s…';
  rsServerBusy = 'The server is busy; trying again in %d s…';
  rsServerLimited = 'The server is busy or is limiting downloads from your network for ' +
    'now. Try again in a few hours.';
  rsSecurityCheck = 'The update server is asking for a browser security check.';
  rsSecurityCheckSteps = '%1:s now checks that downloads come from a person, which %0:s ' +
    'can''t answer. You can download the file in your web browser instead:' + LineEnding +
    LineEnding + '1. Click Open in Browser, and complete the check if one appears.' +
    LineEnding + '2. Save the file %2:s. If it opens as text in the browser, choose ' +
    'File > Save As.' + LineEnding + '3. Come back and click Choose File, then choose the ' +
    'saved file. %0:s loads it as if it had downloaded it.';
  rsChooseWhenSaved = 'Choose %s when your browser has saved it.';
  rsChooseWhenSavedNote = 'Your browser saves it in your Downloads folder unless you chose ' +
    'another. If the check comes back, complete it, then save the file again.';
  rsNotTheFile = 'That file is the security check page, not %s.';
  rsNotTheFileNote = 'Complete the check in your browser, then save the file it shows.';
  rsOpenInBrowser = 'Open in Browser';
  rsChooseFile = 'Choose File…';
  rsCancel = 'Cancel';
  rsWaitingForBrowser = 'Waiting for %s from your browser…';
  rsCouldntUpdate = '%0:s couldn''t update %1:s.';
  rsUpdateAdvice = 'Check your internet connection and try again. If it keeps failing, ' +
    'the server may be unavailable for a while.';
  rsNoUpdateSources = 'There are no download addresses for %s.';
  rsNoUpdateSourcesNote = 'Add one in Settings > Data, then try again.';
  rsDeltaTDone = 'Delta T is up to date.';
  rsDeltaTDoneNote = '%s now uses the latest leap seconds, Earth orientation data and ' +
    'Delta T values.';
  rsGrsDone = 'The Great Red Spot''s position is up to date.';
  rsGrsDoneNote = 'Jupiter''s Great Red Spot is drawn at longitude %s (System II), as ' +
    'measured on %s, drifting %s a year.';
  rsCometsDone = 'Comet elements are up to date.';
  rsCometsDoneNote = 'Charts show comets with the elements %s just loaded.';
  rsAsteroidsDone = 'Asteroid elements are up to date.';
  rsAsteroidsDoneNote = '%0:s loaded %1:s asteroids and computed their positions for the ' +
    'coming months.';
  rsDownloadingFromJpl = 'Downloading %s from NASA/JPL…';
  rsJplFallbackNote = 'The usual sources were unavailable, so these elements come from ' +
    'the NASA/JPL Small-Body Database.';
  rsTimeFallbackNote = 'The usual source was unavailable, so some of these files come from ' +
    'IERS, IANA or the US Naval Observatory.';
  rsUpdatingSpacecraft = 'Updating Spacecraft';
  rsSpacecraftDone = 'Spacecraft positions are up to date.';
  rsSpacecraftDoneNote = 'Charts show %0:d spacecraft from NASA/JPL Horizons, from %1:s ' +
    'to %2:s.';
  rsSpacecraftSkipped = 'Not available now: %s.';
  rsHorizonsAddedDone = 'Added from JPL Horizons.';
  rsHorizonsAddedNote = 'Charts show %0:s from %1:s to %2:s. Data > Update Spacecraft keeps ' +
    'its positions current.';
  rsSatellitesDone = 'Satellite elements are up to date.';
  rsSatellitesDoneNote = 'The Calendar''s Satellites tab uses the orbital elements %s ' +
    'just downloaded.';
  rsUpdatingAll = 'Updating All Data';
  rsUpdateAllPart = '%0:s (%1:d of %2:d)';
  rsUpdateAllDone = 'All data is up to date.';
  rsUpdateAllPartly = 'Some data couldn''t be updated.';
  rsUpdateAllStopped = 'Update All was stopped.';
  rsUpdateAllNote = 'Data > Data Status shows when each was updated and where it came from.';

type
  { One update's window. Create shows it; Free closes it. }
  TUpdateProgress = class(TComponent)
  private
    FForm: TForm;
    FHolder: TPanel;
    FStep, FDetail, FPart: TLabel;
    FPercent: TEdit;
    FStop: TButton;
    FWhat: string;
    FStopped: Boolean;
    FLastUrl, FLastError, FSourceUrl: string;
    FSecurityCheck, FUsedJpl, FUsedFallback: Boolean;
    procedure StopClick(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    function DownloadOther(const Url, FileName: string; Main: Tconf_main): Boolean;
    function DownloadOnce(const Url, FileName: string; Main: Tconf_main): Boolean;
    function GetByHand(const Url, FileName: string): Boolean;
  public
    { Title names the window, such as "Updating Delta T"; What names the
      data in messages, such as "Delta T". }
    constructor Create(const Title, What: string); reintroduce;
    destructor Destroy; override;
    procedure Step(const Text: string);
    procedure Detail(const Text: string; Percent: Double = -1);
    { Downloads Url to FileName, which is replaced only when the download
      succeeds. False after a failure or Stop. When the server sends a
      browser security check instead, the user can fetch the file in a
      browser and choose it, unless the file is Optional. }
    function Download(const Url, FileName: string; Main: Tconf_main;
      Optional: Boolean = False): Boolean;
    { Downloads each usable URL of List, a step each, into FileName: gzip
      files unpacked and the parts joined, as upstream's Solar System does.
      Says so when the list is empty. False after a failure or Stop, with
      the failure already shown, unless Fallback: then nothing is shown, a
      security check page is not offered for the browser, and the caller
      tries another source. }
    function DownloadList(List: TStrings; const FileName, Data: string;
      Main: Tconf_main; Fallback: Boolean = False): Boolean;
    { As DownloadList for comet or asteroid elements, then, when List gives
      nothing usable, the NASA/JPL Small-Body Database, converted to the
      same format. The configured sources keep priority; JPL only replaces
      a failure. Fail is shown only when both fail. }
    function DownloadElements(List: TStrings; const FileName, Data: string;
      Main: Tconf_main; Comets: Boolean): Boolean;
    { One of Data > Update Delta T's files (Kind 0: leap-seconds.list, 1:
      finals.data, 2: deltat.txt), checked before it replaces FileName.
      Leap seconds fall back to IERS and IANA, Earth orientation data to
      USNO and IERS, and Delta T is derived from the other two, in Dir,
      when www.ap-i.net can't supply them. Fail is left to the caller. }
    function DownloadTimeFile(Kind: Integer; const Url, FileName, Dir: string;
      Main: Tconf_main): Boolean;
    { Data > Update Spacecraft: each body's states from JPL Horizons, written
      as Dir/<name>.bsp for the SPICE body layer. A body whose predictions
      end early is trimmed to them; one that fails is skipped and logged.
      Written gets the files saved. False when none was, or after Stop;
      Fail is left to the caller. }
    function DownloadSpacecraft(const Dir: string; Main: Tconf_main;
      const Bodies: TTrackedBodies; Written: TStrings): Boolean;
    { True when the last DownloadTimeFile used a fallback. }
    property UsedFallback: Boolean read FUsedFallback;
    { True when the last DownloadElements used the JPL fallback. }
    property UsedJpl: Boolean read FUsedJpl;
    { Closes the window and says the update is done. }
    procedure Done(const Message, Info: string);
    { Closes the window and says what failed, with Copy Report, unless the
      user pressed Stop. More adds to the downloader's error. }
    procedure Fail(const More: string = '');
    property Stopped: Boolean read FStopped;
    property LastError: string read FLastError;
  end;

{ Data > Update All: the Count updates until EndUpdateAll share one window,
  and their messages wait for one alert at the end. }
procedure BeginUpdateAll(Count: Integer);
{ True once Stop was pressed in Update All: the updates left are skipped. }
function UpdateAllStopped: Boolean;
{ Closes Update All's window and says what each update did. }
procedure EndUpdateAll;

{ True, with its window brought forward, while an update runs; a second
  one waits its turn. }
function DataUpdateRunning: Boolean;
{ Downloads Url as Text, through the proxy settings, without a progress
  window, while the program goes on answering. Setting Cancel stops it. }
function FetchText(const Url: string; Main: Tconf_main; out Text, Error: string;
  var Cancel: Boolean): Boolean;

implementation

uses
  StrUtils, Dialogs, FileUtil, LCLIntf, cu_branding, cu_httpdownload, downloaddialog, cu_data_updates, cu_diagnostics,
  cu_sbdb, cu_time_data, cu_horizons, DateUtils,
  cu_diagnostics_ui, cu_native_setup, cu_data_status;

type
  { Hears the download thread. Kept until the program ends: the thread can
    still be finishing after its last message. }
  TDownloadWait = class
  public
    Thread: THTTPBigDownload;
    Owner: TUpdateProgress;
    Finished, Ok: Boolean;
    Error: string;
    procedure Progress;
    procedure Complete;
    procedure Failed;
  end;

var
  Running: TUpdateProgress = nil;
  // Update All's window and what its updates said.
  Batch: Boolean = False;
  BatchForm: TForm = nil;
  BatchHolder: TPanel;
  BatchStep, BatchDetail, BatchPart: TLabel;
  BatchPercent: TEdit;
  BatchStop: TButton;
  BatchIndex, BatchCount: Integer;
  BatchStopped: Boolean;
  BatchDone, BatchFailed: TStringList;

procedure TDownloadWait.Progress;
var
  Percent: Double;
  Text: string;
begin
  // A stopped download's thread can still report after the wait ended and
  // its update, and Update All's window, were freed.
  if Owner = nil then
    Exit;
  Text := FriendlyProgress(Thread.ProgressText, Percent);
  Owner.Detail(Text, Percent);
end;

procedure TDownloadWait.Complete;
begin
  Ok := True;
  Finished := True;
end;

procedure TDownloadWait.Failed;
begin
  Error := Thread.HttpErr;
  Finished := True;
end;

function DataUpdateRunning: Boolean;
begin
  Result := Running <> nil;
  if Result then
    Running.FForm.ShowOnTop;
end;

procedure SetProxy(Thread: THTTPBigDownload; Main: Tconf_main); forward;

function FetchText(const Url: string; Main: Tconf_main; out Text, Error: string;
  var Cancel: Boolean): Boolean;
var
  Wait: TDownloadWait;
  FileName: string;
  Lines: TStringList;
  Aborted: Boolean;
begin
  Text := '';
  Error := '';
  FileName := GetTempFileName(GetTempDir(False), 'fetch');
  Wait := TDownloadWait.Create;
  Wait.Thread := THTTPBigDownload.Create(True);
  SetProxy(Wait.Thread, Main);
  Wait.Thread.url := Url;
  Wait.Thread.filename := FileName;
  Wait.Thread.onDownloadComplete := @Wait.Complete;
  Wait.Thread.onDownloadError := @Wait.Failed;
  Wait.Thread.Start;
  Aborted := False;
  while not Wait.Finished do
  begin
    Application.ProcessMessages;
    CheckSynchronize(20);
    if Cancel and not Aborted then
    begin
      Aborted := True;
      Wait.Thread.Abort;
    end;
  end;
  Result := Wait.Ok and not Cancel and FileExists(FileName);
  if Result then
  begin
    Lines := TStringList.Create;
    try
      Lines.LoadFromFile(FileName);
      Text := Lines.Text;
    finally
      Lines.Free;
    end;
  end
  else
    Error := Wait.Error;
  if FileExists(FileName) then
    DeleteFile(FileName);
end;

{ Builds an update window titled Title, shown natively. }
procedure BuildWindow(const Title: string; out Form: TForm; out Holder: TPanel;
  out StepLabel, DetailLabel, PartLabel: TLabel; out Percent: TEdit; out Stop: TButton);
begin
  Form := TForm.CreateNew(nil);
  Form.Caption := Title;
  Form.BorderStyle := bsSingle;
  Form.BorderIcons := [biSystemMenu];
  Form.Position := poScreenCenter;
  Holder := TPanel.Create(Form);
  Holder.Parent := Form;
  Holder.Align := alClient;
  Holder.BevelOuter := bvNone;
  // Named for the layout. Without the Swift object they show as they are.
  PartLabel := TLabel.Create(Form);
  PartLabel.Name := 'Part';
  PartLabel.Parent := Holder;
  PartLabel.Visible := False;
  PartLabel.Caption := '';
  StepLabel := TLabel.Create(Form);
  StepLabel.Name := 'Step';
  StepLabel.Parent := Holder;
  StepLabel.SetBounds(16, 16, 400, 20);
  StepLabel.Caption := '';
  DetailLabel := TLabel.Create(Form);
  DetailLabel.Name := 'Detail';
  DetailLabel.Parent := Holder;
  DetailLabel.SetBounds(16, 44, 400, 20);
  DetailLabel.Caption := '';
  Percent := TEdit.Create(Form);
  Percent.Name := 'Percent';
  Percent.Parent := Holder;
  Percent.Visible := False;
  Percent.Text := '-1';
  Stop := TButton.Create(Form);
  Stop.Name := 'Stop';
  Stop.Parent := Holder;
  Stop.Caption := 'Stop';
  Stop.SetBounds(336, 72, 80, 28);
  Form.ClientWidth := 432;
  Form.ClientHeight := 112;
  ShowNativeSetup(Form, Holder, 'updateprogress', Title, Form);
  Form.Show;
end;

constructor TUpdateProgress.Create(const Title, What: string);
begin
  inherited Create(nil);
  FWhat := What;
  Running := Self;
  LogDiagnostic('Update', Title);
  if Batch then
  begin
    // Update All's window, with this update named in its Part line.
    if BatchForm = nil then
      BuildWindow(rsUpdatingAll, BatchForm, BatchHolder, BatchStep, BatchDetail, BatchPart,
        BatchPercent, BatchStop);
    FForm := BatchForm;
    FHolder := BatchHolder;
    FStep := BatchStep;
    FDetail := BatchDetail;
    FPart := BatchPart;
    FPercent := BatchPercent;
    FStop := BatchStop;
    Inc(BatchIndex);
    FPart.Caption := Format(rsUpdateAllPart, [Title, BatchIndex, BatchCount]);
    FForm.Show;
  end
  else
    BuildWindow(Title, FForm, FHolder, FStep, FDetail, FPart, FPercent, FStop);
  FForm.OnCloseQuery := @FormCloseQuery;
  FStop.OnClick := @StopClick;
  Application.ProcessMessages;
end;

destructor TUpdateProgress.Destroy;
begin
  if Running = Self then
    Running := nil;
  FForm.OnCloseQuery := nil;
  FStop.OnClick := nil;
  // Update All's window stays for the next update.
  if FForm <> BatchForm then
    FForm.Free;
  inherited Destroy;
  // An open Data Status shows the new dates.
  if Assigned(OnDataUpdated) then
    OnDataUpdated();
end;

procedure BeginUpdateAll(Count: Integer);
begin
  Batch := True;
  BatchIndex := 0;
  BatchCount := Count;
  BatchStopped := False;
  BatchDone := TStringList.Create;
  BatchFailed := TStringList.Create;
  LogDiagnostic('Update', 'Update All');
end;

function UpdateAllStopped: Boolean;
begin
  Result := Batch and BatchStopped;
end;

procedure EndUpdateAll;
var
  Info, Title: string;
begin
  if not Batch then
    Exit;
  Batch := False;
  try
    if BatchForm <> nil then
      BatchForm.Hide;
    Info := '';
    if BatchFailed.Count > 0 then
      Info := Trim(BatchFailed.Text) + LineEnding + LineEnding;
    if BatchDone.Count > 0 then
      Info := Info + Trim(BatchDone.Text) + LineEnding + LineEnding;
    Info := Info + rsUpdateAllNote;
    if BatchStopped then
      Title := rsUpdateAllStopped
    else if BatchFailed.Count > 0 then
      Title := rsUpdateAllPartly
    else
      Title := rsUpdateAllDone;
    LogDiagnostic('Update', Format('Update All: %d updated, %d failed, stopped %s',
      [BatchDone.Count, BatchFailed.Count, BoolToStr(BatchStopped, True)]));
    if BatchFailed.Count > 0 then
      ShowAlert(akWarning, Title, Info, ['OK'])
    else
      ShowAlert(akInformation, Title, Info, ['OK']);
  finally
    FreeAndNil(BatchForm);
    FreeAndNil(BatchDone);
    FreeAndNil(BatchFailed);
  end;
end;

procedure TUpdateProgress.StopClick(Sender: TObject);
begin
  FStopped := True;
  if Batch then
    BatchStopped := True;
  Step('Stopping…');
end;

procedure TUpdateProgress.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  // Closing the window stops the update, which then closes it.
  StopClick(Sender);
  CanClose := False;
end;

procedure TUpdateProgress.Step(const Text: string);
begin
  FStep.Caption := Text;
  Detail('');
  Application.ProcessMessages;
end;

procedure TUpdateProgress.Detail(const Text: string; Percent: Double);
begin
  FDetail.Caption := Text;
  FPercent.Text := FloatToStr(Percent);
end;

function Place(const Part, FileName: string): Boolean;
begin
  if FileExists(FileName) then
    DeleteFile(FileName);
  Result := RenameFile(Part, FileName);
end;

procedure SetProxy(Thread: THTTPBigDownload; Main: Tconf_main);
begin
  Thread.HttpProxy := '';
  Thread.HttpProxyPort := '';
  Thread.HttpProxyUser := '';
  Thread.HttpProxyPass := '';
  Thread.SocksProxy := '';
  Thread.SocksType := '';
  if Main.HttpProxy then
  begin
    Thread.HttpProxy := Main.ProxyHost;
    Thread.HttpProxyPort := Main.ProxyPort;
    Thread.HttpProxyUser := Main.ProxyUser;
    Thread.HttpProxyPass := Main.ProxyPass;
  end
  else if Main.SocksProxy then
  begin
    Thread.SocksType := Main.SocksType;
    Thread.SocksProxy := Main.ProxyHost;
    Thread.HttpProxyPort := Main.ProxyPort;
    Thread.HttpProxyUser := Main.ProxyUser;
    Thread.HttpProxyPass := Main.ProxyPass;
  end;
end;

function TUpdateProgress.Download(const Url, FileName: string; Main: Tconf_main;
  Optional: Boolean): Boolean;
const
  // Seconds before each retry. ap-i.net's host answers 503 to bursts of
  // requests, so quick retries only add to the burst.
  Waits: array[1..2] of Integer = (15, 45);
var
  Try_, Left, Tick: Integer;
begin
  Result := False;
  for Try_ := 1 to 3 do
  begin
    Result := DownloadOnce(Url, FileName, Main);
    // A check made for a person fails again however long the wait.
    if FSecurityCheck then
    begin
      LogDiagnostic('Update', 'Security check page instead of ' + Url);
      if not Optional then
        Result := GetByHand(Url, FileName);
      if Result then
        FSourceUrl := Url;
      Exit;
    end;
    // Where the data came from, for Data Status; not the optional extras.
    if Result and not Optional then
      FSourceUrl := Url;
    if Result or FStopped or (Pos('Unavailable', FLastError) = 0) or (Try_ = 3) then
      Exit;
    LogDiagnostic('Update', Format('Server busy, trying again in %d s: %s',
      [Waits[Try_], Url]));
    for Left := Waits[Try_] downto 1 do
    begin
      Detail(Format(rsServerBusy, [Left]));
      for Tick := 1 to 50 do
      begin
        Application.ProcessMessages;
        CheckSynchronize(20);
        if FStopped then
          Exit;
      end;
    end;
  end;
end;

function TUpdateProgress.DownloadOnce(const Url, FileName: string; Main: Tconf_main): Boolean;
var
  Wait: TDownloadWait;
  Part: string;
  Aborted: Boolean;
begin
  FLastUrl := Url;
  FLastError := '';
  FSecurityCheck := False;
  Part := FileName + '.part';
  if FileExists(Part) then
    DeleteFile(Part);
  if not (AnsiStartsText('http://', Url) or AnsiStartsText('https://', Url)) then
  begin
    Result := DownloadOther(Url, Part, Main) and Place(Part, FileName);
    Exit;
  end;
  Wait := TDownloadWait.Create;
  Wait.Owner := Self;
  Wait.Thread := THTTPBigDownload.Create(True);
  SetProxy(Wait.Thread, Main);
  Wait.Thread.url := Url;
  Wait.Thread.filename := Part;
  Wait.Thread.onProgress := @Wait.Progress;
  Wait.Thread.onDownloadComplete := @Wait.Complete;
  Wait.Thread.onDownloadError := @Wait.Failed;
  Wait.Thread.Start;
  Aborted := False;
  while not Wait.Finished do
  begin
    Application.ProcessMessages;
    CheckSynchronize(20);
    // Once the thread's last callback has run, it frees its HTTP client
    // and itself: a Stop that comes with that callback has nothing to abort.
    if FStopped and not Aborted and not Wait.Finished then
    begin
      Aborted := True;
      Wait.Thread.Abort;
    end;
  end;
  Wait.Owner := nil;
  Result := Wait.Ok and not FStopped and FileExists(Part);
  // The server's security check page comes as the body, sometimes with
  // 200, and must not be loaded as data.
  if (Wait.Ok or (Wait.Error <> '')) and IsSecurityCheckPage(Part) then
  begin
    FSecurityCheck := True;
    Result := False;
    Wait.Error := Trim(Wait.Error + ' (the server sent a browser security check page)');
  end;
  if Result then
    Result := Place(Part, FileName)
  else
  begin
    FLastError := Wait.Error;
    if FileExists(Part) then
      DeleteFile(Part);
  end;
end;

function UrlHost(const Url: string): string;
var
  At: Integer;
begin
  Result := Url;
  At := Pos('://', Result);
  if At > 0 then
    Delete(Result, 1, At + 2);
  At := Pos('/', Result);
  if At > 0 then
    Result := Copy(Result, 1, At - 1);
end;

function TUpdateProgress.GetByHand(const Url, FileName: string): Boolean;
var
  Saved, Part: string;
  Choice: Integer;
  Opened: Boolean;
  Dialog: TOpenDialog;
begin
  // The user passes the check in a browser, which saves the file, and
  // the update goes on with it.
  Result := False;
  Saved := DownloadedName(Url);
  Step(Format(rsWaitingForBrowser, [Saved]));
  Opened := False;
  repeat
    if not Opened then
    begin
      Choice := ShowAlert(akWarning, rsSecurityCheck,
        Format(rsSecurityCheckSteps, [ProductName, UrlHost(Url), Saved]),
        [rsOpenInBrowser, rsChooseFile, rsCancel]);
      // Buttons as for the next alert: 0 Choose File, 1 Open, 2 Cancel.
      case Choice of
        0: Choice := 1;
        1: Choice := 0;
      end;
    end
    else
      Choice := ShowAlert(akInformation, Format(rsChooseWhenSaved, [Saved]),
        rsChooseWhenSavedNote, [rsChooseFile, rsOpenInBrowser, rsCancel]);
    case Choice of
      1:
      begin
        LogDiagnostic('Update', 'Opened in the browser: ' + Url);
        OpenURL(Url);
        Opened := True;
      end;
      0:
      begin
        Dialog := TOpenDialog.Create(nil);
        try
          Dialog.Title := Format(rsChooseWhenSaved, [Saved]);
          Dialog.InitialDir := IncludeTrailingPathDelimiter(GetUserDir) + 'Downloads';
          Dialog.FileName := Saved;
          Dialog.Options := Dialog.Options + [ofFileMustExist];
          if Dialog.Execute then
          begin
            if IsSecurityCheckPage(Dialog.FileName) then
            begin
              ShowAlert(akWarning, Format(rsNotTheFile, [Saved]), rsNotTheFileNote, ['OK']);
              Opened := True;
            end
            else
            begin
              Part := FileName + '.part';
              Result := CopyFile(Dialog.FileName, Part, [cffOverwriteFile]) and
                Place(Part, FileName);
              if Result then
              begin
                LogDiagnostic('Update', 'Chose ' + Dialog.FileName + ' for ' + Url);
                FSecurityCheck := False;
                FLastError := '';
                Exit;
              end;
              FLastError := 'Couldn''t copy ' + Dialog.FileName;
              Exit;
            end;
          end
          else
            Opened := True;
        finally
          Dialog.Free;
        end;
      end;
    else
      begin
        // Cancel ends the update quietly, as Stop does.
        LogDiagnostic('Update', 'Security check: cancelled by the user');
        FStopped := True;
        Exit;
      end;
    end;
  until False;
end;

function TUpdateProgress.DownloadOther(const Url, FileName: string; Main: Tconf_main): Boolean;
var
  Dialog: TDownloadDialog;
begin
  // FTP and other addresses go through upstream's download dialog.
  Dialog := TDownloadDialog.Create(nil);
  try
    if Main.HttpProxy then
    begin
      Dialog.HttpProxy := Main.ProxyHost;
      Dialog.HttpProxyPort := Main.ProxyPort;
      Dialog.HttpProxyUser := Main.ProxyUser;
      Dialog.HttpProxyPass := Main.ProxyPass;
    end;
    Dialog.FtpUserName := 'anonymous';
    Dialog.FtpPassword := Main.AnonPass;
    Dialog.FtpFwPassive := Main.FtpPassive;
    Dialog.ConfirmDownload := False;
    Dialog.URL := Url;
    Dialog.SaveToFile := FileName;
    Result := Dialog.Execute and FileExists(FileName);
    if not Result then
      FLastError := Dialog.ResponseText;
  finally
    Dialog.Free;
  end;
end;

function TUpdateProgress.DownloadList(List: TStrings; const FileName, Data: string;
  Main: Tconf_main; Fallback: Boolean): Boolean;
var
  Urls: TStringList;
  Index: Integer;
  Target, Part: string;
begin
  Result := False;
  Urls := TStringList.Create;
  try
    UsableUrls(List, Urls);
    if (Urls.Count = 0) and Fallback then
    begin
      FLastError := Format(rsNoUpdateSources, [FWhat]);
      Exit;
    end;
    if Urls.Count = 0 then
    begin
      if Batch then
      begin
        BatchFailed.Add(Format(rsNoUpdateSources, [FWhat]) + ' ' + rsNoUpdateSourcesNote);
        Exit;
      end;
      FForm.Hide;
      ShowAlert(akWarning, Format(rsNoUpdateSources, [FWhat]), rsNoUpdateSourcesNote, ['OK']);
      Exit;
    end;
    for Index := 0 to Urls.Count - 1 do
    begin
      if Urls.Count = 1 then
        Step(Format(rsDownloadingOne, [Data]))
      else
        Step(Format(rsDownloadingPart, [Data, Index + 1, Urls.Count]));
      // The first part is the file; the others are added to it.
      if Index = 0 then
        Target := FileName
      else
        Target := FileName + '.more';
      if LowerCase(ExtractFileExt(Urls[Index])) = '.gz' then
        Part := Target + '.gz'
      else
        Part := Target;
      // With a fallback to follow, a security check page is not worth a
      // detour through the browser.
      if not Download(Urls[Index], Part, Main, Fallback) then
      begin
        if not Fallback then
          Fail;
        Exit;
      end;
      try
        if Part <> Target then
        begin
          // A browser may have unpacked a file the user chose.
          if IsGzipFile(Part) then
          begin
            GunzipFile(Part, Target);
            DeleteFile(Part);
          end
          else
            Place(Part, Target);
        end;
        if Target <> FileName then
        begin
          AppendFile(Target, FileName);
          DeleteFile(Target);
        end;
      except
        on E: Exception do
        begin
          FLastError := E.ClassName + ': ' + E.Message;
          if not Fallback then
            Fail;
          Exit;
        end;
      end;
    end;
    Result := True;
  finally
    Urls.Free;
  end;
end;

function TUpdateProgress.DownloadElements(List: TStrings; const FileName, Data: string;
  Main: Tconf_main; Comets: Boolean): Boolean;
var
  Url, Json, Primary: string;
  Converted: TSbdbResult;
begin
  FUsedJpl := False;
  Result := DownloadList(List, FileName, Data, Main, True);
  if Result or FStopped then
  begin
    if FStopped then
      Fail;
    Exit;
  end;
  Primary := FLastError;
  if FLastUrl <> '' then
    Primary := Primary + ' (' + FLastUrl + ')';
  LogDiagnostic('Update', FWhat + ': configured sources failed, trying NASA/JPL: ' + Primary);
  if Comets then
    Url := SbdbCometURL
  else
    Url := SbdbAsteroidURL;
  Json := FileName + '.sbdb.json';
  Step(Format(rsDownloadingFromJpl, [Data]));
  FSecurityCheck := False;
  if Download(Url, Json, Main, True) then
  try
    if FileExists(FileName) then
      DeleteFile(FileName);
    if Comets then
      Converted := ConvertSbdbComets(Json, FileName)
    else
      Converted := ConvertSbdbAsteroids(Json, FileName);
    LogDiagnostic('Update', Format('%s: %d from NASA/JPL, %d skipped',
      [FWhat, Converted.Written, Converted.Skipped]));
    FUsedJpl := True;
    Result := True;
  except
    on E: Exception do
      FLastError := E.ClassName + ': ' + E.Message;
  end;
  if FileExists(Json) then
    DeleteFile(Json);
  if not Result then
    Fail('Before NASA/JPL: ' + Primary);
end;

function TUpdateProgress.DownloadTimeFile(Kind: Integer; const Url, FileName, Dir: string;
  Main: Tconf_main): Boolean;
var
  Sources: TStringList;
  Fresh, Raw, Primary: string;
  Index: Integer;
  Today: TDateTime;
begin
  Result := False;
  Today := Date;
  Fresh := FileName + '.new';
  Raw := FileName + '.raw';
  Primary := '';
  Sources := TStringList.Create;
  try
    Sources.Add(Url);
    case Kind of
      0: for Index := 0 to High(LeapSecondFallbacks) do
           Sources.Add(LeapSecondFallbacks[Index]);
      1: for Index := 0 to High(FinalsFallbacks) do
           Sources.Add(FinalsFallbacks[Index]);
    end;
    for Index := 0 to Sources.Count - 1 do
    begin
      if FileExists(Fresh) then
        DeleteFile(Fresh);
      FSecurityCheck := False;
      // With another source to follow, no detour through the browser.
      if not Download(Sources[Index], Raw, Main, True) then
      begin
        if FStopped then
          Exit;
        if Primary = '' then
          Primary := FLastError;
        LogDiagnostic('Update', Format('%s unavailable: %s', [Sources[Index], FLastError]));
        Continue;
      end;
      try
        case Kind of
          0: CheckLeapSeconds(Raw, Today);
          1: if Index = 0 then
               CheckFinals(Raw, Today)
             else
             begin
               // A full finals file: keep the rapid solution, as bundled.
               SelectRapidSolution(Raw, Fresh);
               DeleteFile(Raw);
               RenameFile(Fresh, Raw);
               CheckFinals(Raw, Today);
             end;
          2: CheckDeltaT(Raw, YearOf(Today));
        end;
        if FileExists(FileName) then
          DeleteFile(FileName);
        if not RenameFile(Raw, FileName) then
          raise EInOutError.Create('Cannot replace ' + ExtractFileName(FileName));
        FUsedFallback := FUsedFallback or (Index > 0);
        RecordDataSource(ExtractFileName(FileName), Sources[Index], Now);
        if Index > 0 then
          LogDiagnostic('Update', ExtractFileName(FileName) + ' from ' + Sources[Index]);
        Exit(True);
      except
        on E: Exception do
        begin
          FLastError := ExtractFileName(FileName) + ' from ' + Sources[Index] + ': ' + E.Message;
          if Primary = '' then
            Primary := FLastError;
          LogDiagnostic('Update', FLastError);
        end;
      end;
    end;
    if Kind = 2 then
    try
      // As the bundled table: Delta T from the files just updated.
      DeriveDeltaT(IncludeTrailingPathDelimiter(Dir) + 'finals.data',
        IncludeTrailingPathDelimiter(Dir) + 'leap-seconds.list', Fresh);
      CheckDeltaT(Fresh, YearOf(Today) - 1);
      if FileExists(FileName) then
        DeleteFile(FileName);
      if not RenameFile(Fresh, FileName) then
        raise EInOutError.Create('Cannot replace ' + ExtractFileName(FileName));
      FUsedFallback := True;
      RecordDataSource(ExtractFileName(FileName), 'finals.data and leap-seconds.list', Now);
      LogDiagnostic('Update', 'deltat.txt derived from finals.data and leap-seconds.list');
      Exit(True);
    except
      on E: Exception do
        FLastError := 'Delta T could not be derived: ' + E.Message;
    end;
    if Primary <> '' then
      FLastError := FLastError + LineEnding + 'First error: ' + Primary;
  finally
    Sources.Free;
    if FileExists(Raw) then
      DeleteFile(Raw);
    if FileExists(Fresh) then
      DeleteFile(Fresh);
  end;
end;

function TUpdateProgress.DownloadSpacecraft(const Dir: string; Main: Tconf_main;
  const Bodies: TTrackedBodies; Written: TStrings): Boolean;
var
  I, Attempt: Integer;
  Craft: TTrackedBody;
  Start, Stop, Limit: TDateTime;
  After, Again: Boolean;
  Raw, Fresh, Target, Problem: string;
  Answer: TStringList;
begin
  Result := False;
  Raw := IncludeTrailingPathDelimiter(Dir) + 'spacecraft.raw';
  Fresh := IncludeTrailingPathDelimiter(Dir) + 'spacecraft.new';
  Answer := TStringList.Create;
  try
    for I := 0 to High(Bodies) do
    begin
      Craft := Bodies[I];
      Step(Format(rsDownloadingPart, [Craft.Body.Name, I + 1, Length(Bodies)]));
      Start := Date - SpacecraftDaysBefore;
      Stop := Date + SpacecraftDaysAfter;
      Problem := '';
      // A second request only when Horizons says where its predictions end.
      for Attempt := 1 to 2 do
      begin
        Again := False;
        if not Download(HorizonsVectorsURL(HorizonsCommand(Craft.Body), Start, Stop, Craft.Step),
          Raw, Main, True) then
        begin
          if FStopped then
            Exit(False);
          Problem := FLastError;
          Break;
        end;
        try
          Answer.LoadFromFile(Raw);
          WriteSpkHermite(Fresh, Craft.Body.Id, SpkSunCenter, Craft.Body.Name,
            ParseHorizonsVectors(HorizonsResultText(Answer.Text)));
          Target := IncludeTrailingPathDelimiter(Dir) + BodyFile(Craft.Body.Name);
          if FileExists(Target) then
            DeleteFile(Target);
          if not RenameFile(Fresh, Target) then
            raise EInOutError.Create('Cannot replace ' + BodyFile(Craft.Body.Name));
          Written.Add(BodyFile(Craft.Body.Name));
          FSourceUrl := HorizonsAPI;
          Problem := '';
        except
          on E: Exception do
          begin
            Problem := E.Message;
            if (Attempt = 1) and HorizonsCoverageLimit(E.Message, Limit, After) then
            begin
              if After then
                Stop := Limit - 1
              else
                Start := Limit + 1;
              Again := Stop - Start >= 2;
            end;
          end;
        end;
        if not Again then
          Break;
      end;
      if Problem <> '' then
      begin
        FLastError := Craft.Body.Name + ': ' + Problem;
        LogDiagnostic('Update', FLastError);
      end;
    end;
    Result := Written.Count > 0;
  finally
    Answer.Free;
    if FileExists(Raw) then
      DeleteFile(Raw);
    if FileExists(Fresh) then
      DeleteFile(Fresh);
  end;
end;

procedure TUpdateProgress.Done(const Message, Info: string);
begin
  LogDiagnostic('Update', FWhat + ' updated');
  if FSourceUrl <> '' then
    RecordDataSource(FWhat, FSourceUrl, Now)
  else if FLastUrl <> '' then
    RecordDataSource(FWhat, FLastUrl, Now);
  if Batch then
  begin
    BatchDone.Add(Message);
    Exit;
  end;
  FForm.Hide;
  ShowAlert(akInformation, Message, Info, ['OK']);
end;

procedure TUpdateProgress.Fail(const More: string);
var
  Full: string;
begin
  if not Batch then
    FForm.Hide;
  if FStopped then
  begin
    LogDiagnostic('Update', FWhat + ': stopped by the user');
    if Batch then
      BatchStopped := True;
    Exit;
  end;
  Full := Trim(FLastError + LineEnding + More);
  if FLastUrl <> '' then
    Full := Full + LineEnding + 'Source: ' + FLastUrl;
  if Batch then
  begin
    // Said with the others at the end; the log has the details.
    LogDiagnostic('Update', FWhat + ' failed: ' + Full);
    BatchFailed.Add(Format(rsCouldntUpdate, [ProductName, FWhat]));
    Exit;
  end;
  // A 503 is the server turning requests away, which a connection check
  // doesn't help with.
  if FSecurityCheck then
    ShowDiagnosticError(Format(rsCouldntUpdate, [ProductName, FWhat]), rsSecurityCheck, Full)
  else if Pos('Unavailable', FLastError) > 0 then
    ShowDiagnosticError(Format(rsCouldntUpdate, [ProductName, FWhat]), rsServerLimited, Full)
  else
    ShowDiagnosticError(Format(rsCouldntUpdate, [ProductName, FWhat]), rsUpdateAdvice, Full);
end;

end.
