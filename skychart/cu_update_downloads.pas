// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_update_downloads;

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

interface

function AutomaticUpdateDownloads: Boolean;
procedure SetAutomaticUpdateDownloads(Enabled: Boolean);
procedure QueueUpdateDownload(const Version: String);

implementation

uses CocoaAll, LSQuarantine, SysUtils, cu_branding, cu_filehash, cu_update_artifact;

const
  DownloadPreference = ProductName + 'AutomaticallyDownloadsUpdates';
  MaxManifestBytes = 65536;
  MaxImageBytes: Int64 = 4 * Int64(1024) * 1024 * 1024;

type
  TUpdateDownload = objcclass(NSObject, NSURLSessionDownloadDelegateProtocol)
  private
    Prefix, ExpectedDigest: NSString;
    Destination, NotesURL: NSURL;
    AssetRoot: NSString;
    CurrentTask: NSURLSessionDownloadTask;
    procedure StartTask(Session: NSURLSession; Asset: NSString); message 'startTask:asset:';
    procedure ValidateDownload(Session: NSURLSession; Task: NSURLSessionDownloadTask;
      Location: NSURL); message 'validateDownload:task:location:';
  public
    procedure Start(ReleaseVersion, AssetPrefix: NSString; Target: NSURL); message 'start:assetPrefix:target:';
    procedure URLSession_downloadTask_didFinishDownloadingToURL(Session: NSURLSession; Task: NSURLSessionDownloadTask;
      Location: NSURL); message 'URLSession:downloadTask:didFinishDownloadingToURL:';
    procedure URLSession_downloadTask_didWriteData_totalBytesWritten_totalBytesExpectedToWrite(Session: NSURLSession; Task: NSURLSessionDownloadTask;
      Written, Total, Expected: Int64); message 'URLSession:downloadTask:didWriteData:totalBytesWritten:totalBytesExpectedToWrite:';
    procedure URLSession_task_didCompleteWithError(Session: NSURLSession; Task: NSURLSessionTask; Error: NSError);
      message 'URLSession:task:didCompleteWithError:';
    procedure URLSession_didBecomeInvalidWithError(Session: NSURLSession; Error: NSError);
      message 'URLSession:didBecomeInvalidWithError:';
    procedure ReleaseActive(Unused: id); message 'releaseActive:';
    procedure dealloc; override;
  end;

var
  ActiveDownload: TUpdateDownload;

function AutomaticUpdateDownloads: Boolean;
begin
  Result := NSUserDefaults.standardUserDefaults.boolForKey(NSStr(DownloadPreference));
end;

procedure SetAutomaticUpdateDownloads(Enabled: Boolean);
begin
  NSUserDefaults.standardUserDefaults.setBool_forKey(Enabled, NSStr(DownloadPreference));
end;

function DownloadsAllowed: Boolean;
begin
  Result := AutomaticUpdateDownloads and
    NSUserDefaults.standardUserDefaults.boolForKey(NSStr('SUEnableAutomaticChecks'));
end;

procedure QueueUpdateDownload(const Version: String);
var
  AssetPrefix: String;
  Directory, Target: NSURL;
begin
  if (ActiveDownload <> nil) or not DownloadsAllowed then Exit;
  AssetPrefix := UpdateArtifactPrefix(Version);
  if AssetPrefix = '' then Exit;
  Directory := NSURL(NSFileManager.defaultManager.URLsForDirectory_inDomains(
    NSDownloadsDirectory, NSUserDomainMask).firstObject);
  if Directory = nil then Exit;
  Target := Directory.URLByAppendingPathComponent(NSStr(AssetPrefix + '.dmg'));
  if NSFileManager.defaultManager.fileExistsAtPath(Target.path) then Exit;
  ActiveDownload := TUpdateDownload.alloc.init;
  ActiveDownload.Start(NSStr(Version), NSStr(AssetPrefix), Target);
end;

procedure TUpdateDownload.Start(ReleaseVersion, AssetPrefix: NSString; Target: NSURL);
var
  Configuration: NSURLSessionConfiguration;
  Session: NSURLSession;
  Tag: String;
begin
  Prefix := NSString(AssetPrefix.retain);
  Destination := NSURL(Target.retain);
  Tag := 'v' + StrPas(ReleaseVersion.UTF8String);
  AssetRoot := NSString(NSStr(ProductReleasesURL + '/download/' + Tag + '/').retain);
  NotesURL := NSURL(NSURL.URLWithString(NSStr(ProductReleasesURL + '/tag/' + Tag)).retain);
  Configuration := NSURLSessionConfiguration.ephemeralSessionConfiguration;
  Configuration.setTimeoutIntervalForRequest(30);
  Configuration.setTimeoutIntervalForResource(900);
  Session := NSURLSession.sessionWithConfiguration_delegate_delegateQueue(
    Configuration, id(Self), nil);
  StartTask(Session, Prefix.stringByAppendingString(NSStr('-SHA256SUMS.txt')));
end;

procedure TUpdateDownload.StartTask(Session: NSURLSession; Asset: NSString);
begin
  CurrentTask.release;
  CurrentTask := NSURLSessionDownloadTask(Session.downloadTaskWithURL(
    NSURL.URLWithString(AssetRoot.stringByAppendingString(Asset))).retain);
  CurrentTask.resume;
end;

procedure TUpdateDownload.ValidateDownload(Session: NSURLSession; Task: NSURLSessionDownloadTask;
  Location: NSURL);
var
  Response: NSHTTPURLResponse;
  Text: NSString;
  Host, Name, Digest: String;
  Quarantine: NSMutableDictionary;
begin
  if (Task <> CurrentTask) or not DownloadsAllowed then Exit;
  Response := NSHTTPURLResponse(Task.response);
  if (Response = nil) or (Response.statusCode <> 200) or
      not Response.URL.scheme.isEqualToString(NSStr('https')) then Exit;
  Host := StrPas(Response.URL.host.UTF8String);
  if (Host <> 'github.com') and (Host <> 'release-assets.githubusercontent.com') then Exit;
  Name := StrPas(Prefix.UTF8String);
  if ExpectedDigest = nil then
  begin
    if Task.countOfBytesReceived > MaxManifestBytes then Exit;
    Text := NSString.stringWithContentsOfURL_encoding_error(Location, NSUTF8StringEncoding, nil);
    if Text = nil then Exit;
    Digest := ReadUpdateChecksum(StrPas(Text.UTF8String), Name + '.dmg');
    if Digest = '' then Exit;
    ExpectedDigest := NSString(NSStr(Digest).retain);
    StartTask(Session, Prefix.stringByAppendingString(NSStr('.dmg')));
    Exit;
  end;
  if (Task.countOfBytesReceived > MaxImageBytes) or
      (FileSHA256(StrPas(Location.path.fileSystemRepresentation)) <> StrPas(ExpectedDigest.UTF8String)) or
      not DownloadsAllowed then Exit;
  Quarantine := NSMutableDictionary.dictionary;
  Quarantine.setObject_forKey(id(kLSQuarantineTypeOtherDownload), id(kLSQuarantineTypeKey));
  Quarantine.setObject_forKey(NSStr(ProductName), id(kLSQuarantineAgentNameKey));
  Quarantine.setObject_forKey(NotesURL, id(kLSQuarantineOriginURLKey));
  if Location.setResourceValue_forKey_error(Quarantine, NSURLQuarantinePropertiesKey, nil) then
    NSFileManager.defaultManager.moveItemAtURL_toURL_error(Location, Destination, nil);
end;

procedure TUpdateDownload.URLSession_downloadTask_didFinishDownloadingToURL(Session: NSURLSession; Task: NSURLSessionDownloadTask;
  Location: NSURL);
begin
  try
    ValidateDownload(Session, Task, Location);
  except
    // Never expose unverified or incomplete temporary files in Downloads.
    NSLog(NSStr('Could not verify the Celeste update download.'));
  end;
  if Task = CurrentTask then Session.finishTasksAndInvalidate;
end;

procedure TUpdateDownload.URLSession_downloadTask_didWriteData_totalBytesWritten_totalBytesExpectedToWrite(Session: NSURLSession; Task: NSURLSessionDownloadTask;
  Written, Total, Expected: Int64);
begin
  if not DownloadsAllowed or ((ExpectedDigest = nil) and (Total > MaxManifestBytes)) or
      (Total > MaxImageBytes) then Task.cancel;
end;

procedure TUpdateDownload.URLSession_task_didCompleteWithError(Session: NSURLSession; Task: NSURLSessionTask; Error: NSError);
begin
  if (Task = CurrentTask) and (Error <> nil) then Session.finishTasksAndInvalidate;
end;

procedure TUpdateDownload.URLSession_didBecomeInvalidWithError(Session: NSURLSession; Error: NSError);
begin
  performSelectorOnMainThread_withObject_waitUntilDone(ObjCSelector('releaseActive:'), nil, False);
end;

procedure TUpdateDownload.ReleaseActive(Unused: id);
begin
  ActiveDownload := nil;
  release;
end;

procedure TUpdateDownload.dealloc;
begin
  CurrentTask.release;
  ExpectedDigest.release;
  Destination.release;
  NotesURL.release;
  AssetRoot.release;
  Prefix.release;
  inherited dealloc;
end;

end.
