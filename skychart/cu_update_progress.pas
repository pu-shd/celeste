// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_update_progress;

{ The window the Update menu's data downloads show on macOS: what is being
  updated, each step, the download's progress and Stop, then an alert that
  says what was updated or what failed.

  Upstream runs these updates by opening Solar System or the Calendar,
  pressing their download buttons, and closing them again, with a download
  dialog for each file and, for some, no message at the end. On macOS the
  windows came and went with no word of what had happened. Here the
  download runs on the threaded downloader (cu_httpdownload) and nothing
  else opens. The layout is macos/UpdateProgress.swift. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, u_constant;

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
  rsCouldntUpdate = '%0:s couldn''t update %1:s.';
  rsUpdateAdvice = 'Check your internet connection and try again. If it keeps failing, ' +
    'the server may be unavailable for a while.';
  rsNoUpdateSources = 'There are no download addresses for %s.';
  rsNoUpdateSourcesNote = 'Add one in Chart > Update, then try again.';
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
  rsSatellitesDone = 'Satellite elements are up to date.';
  rsSatellitesDoneNote = 'The Calendar''s Satellites tab uses the orbital elements %s ' +
    'just downloaded.';

type
  { One update's window. Create shows it; Free closes it. }
  TUpdateProgress = class(TComponent)
  private
    FForm: TForm;
    FHolder: TPanel;
    FStep, FDetail: TLabel;
    FPercent: TEdit;
    FStop: TButton;
    FWhat: string;
    FStopped: Boolean;
    FLastUrl, FLastError: string;
    procedure StopClick(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    function DownloadOther(const Url, FileName: string; Main: Tconf_main): Boolean;
    function DownloadOnce(const Url, FileName: string; Main: Tconf_main): Boolean;
  public
    { Title names the window, such as "Updating Delta T"; What names the
      data in messages, such as "Delta T". }
    constructor Create(const Title, What: string); reintroduce;
    destructor Destroy; override;
    procedure Step(const Text: string);
    procedure Detail(const Text: string; Percent: Double = -1);
    { Downloads Url to FileName, which is replaced only when the download
      succeeds. False after a failure or Stop. }
    function Download(const Url, FileName: string; Main: Tconf_main): Boolean;
    { Downloads each usable URL of List, a step each, into FileName: gzip
      files unpacked and the parts joined, as upstream's Solar System does.
      Says so when the list is empty. False after a failure or Stop, with
      the failure already shown. }
    function DownloadList(List: TStrings; const FileName, Data: string;
      Main: Tconf_main): Boolean;
    { Closes the window and says the update is done. }
    procedure Done(const Message, Info: string);
    { Closes the window and says what failed, with Copy Report, unless the
      user pressed Stop. More adds to the downloader's error. }
    procedure Fail(const More: string = '');
    property Stopped: Boolean read FStopped;
    property LastError: string read FLastError;
  end;

{ True, with its window brought forward, while an update runs; a second
  one waits its turn. }
function DataUpdateRunning: Boolean;

implementation

uses
  StrUtils, cu_branding, cu_httpdownload, downloaddialog, cu_data_updates, cu_diagnostics,
  cu_diagnostics_ui, cu_native_setup;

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

procedure TDownloadWait.Progress;
var
  Percent: Double;
  Text: string;
begin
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

constructor TUpdateProgress.Create(const Title, What: string);
begin
  inherited Create(nil);
  FWhat := What;
  Running := Self;
  FForm := TForm.CreateNew(nil);
  FForm.Caption := Title;
  FForm.BorderStyle := bsSingle;
  FForm.BorderIcons := [biSystemMenu];
  FForm.Position := poScreenCenter;
  FForm.OnCloseQuery := @FormCloseQuery;
  FHolder := TPanel.Create(FForm);
  FHolder.Parent := FForm;
  FHolder.Align := alClient;
  FHolder.BevelOuter := bvNone;
  // Named for the layout. Without the Swift object they show as they are.
  FStep := TLabel.Create(FForm);
  FStep.Name := 'Step';
  FStep.Parent := FHolder;
  FStep.SetBounds(16, 16, 400, 20);
  FStep.Caption := '';
  FDetail := TLabel.Create(FForm);
  FDetail.Name := 'Detail';
  FDetail.Parent := FHolder;
  FDetail.SetBounds(16, 44, 400, 20);
  FDetail.Caption := '';
  FPercent := TEdit.Create(FForm);
  FPercent.Name := 'Percent';
  FPercent.Parent := FHolder;
  FPercent.Visible := False;
  FPercent.Text := '-1';
  FStop := TButton.Create(FForm);
  FStop.Name := 'Stop';
  FStop.Parent := FHolder;
  FStop.Caption := 'Stop';
  FStop.SetBounds(336, 72, 80, 28);
  FStop.OnClick := @StopClick;
  FForm.ClientWidth := 432;
  FForm.ClientHeight := 112;
  LogDiagnostic('Update', Title);
  ShowNativeSetup(FForm, FHolder, 'updateprogress', Title, FForm);
  FForm.Show;
  Application.ProcessMessages;
end;

destructor TUpdateProgress.Destroy;
begin
  if Running = Self then
    Running := nil;
  FForm.OnCloseQuery := nil;
  FForm.Free;
  inherited Destroy;
end;

procedure TUpdateProgress.StopClick(Sender: TObject);
begin
  FStopped := True;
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

function TUpdateProgress.Download(const Url, FileName: string; Main: Tconf_main): Boolean;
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
    if FStopped and not Aborted then
    begin
      Aborted := True;
      Wait.Thread.Abort;
    end;
  end;
  Result := Wait.Ok and not FStopped and FileExists(Part);
  if Result then
    Result := Place(Part, FileName)
  else
  begin
    FLastError := Wait.Error;
    if FileExists(Part) then
      DeleteFile(Part);
  end;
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
  Main: Tconf_main): Boolean;
var
  Urls: TStringList;
  Index: Integer;
  Target, Part: string;
begin
  Result := False;
  Urls := TStringList.Create;
  try
    UsableUrls(List, Urls);
    if Urls.Count = 0 then
    begin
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
      if not Download(Urls[Index], Part, Main) then
      begin
        Fail;
        Exit;
      end;
      try
        if Part <> Target then
        begin
          GunzipFile(Part, Target);
          DeleteFile(Part);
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

procedure TUpdateProgress.Done(const Message, Info: string);
begin
  LogDiagnostic('Update', FWhat + ' updated');
  FForm.Hide;
  ShowAlert(akInformation, Message, Info, ['OK']);
end;

procedure TUpdateProgress.Fail(const More: string);
var
  Full: string;
begin
  FForm.Hide;
  if FStopped then
  begin
    LogDiagnostic('Update', FWhat + ': stopped by the user');
    Exit;
  end;
  Full := Trim(FLastError + LineEnding + More);
  if FLastUrl <> '' then
    Full := Full + LineEnding + 'Source: ' + FLastUrl;
  // A 503 is the server turning requests away, which a connection check
  // doesn't help with.
  if Pos('Unavailable', FLastError) > 0 then
    ShowDiagnosticError(Format(rsCouldntUpdate, [ProductName, FWhat]), rsServerLimited, Full)
  else
    ShowDiagnosticError(Format(rsCouldntUpdate, [ProductName, FWhat]), rsUpdateAdvice, Full);
end;

end.
