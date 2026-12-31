// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program OptionalInstallVectors;
{$mode objfpc}{$H+}
uses Classes, SysUtils, IniFiles, FileUtil, BaseUnix, fpjson, jsonparser, cu_filehash, cu_hipparcos,
     cu_optionalstars, gcatunit, findunit;
type
  TDownloader = class
    Source, LastURL: String; Calls: Integer;
    { Primary-source faults: fail outright, or serve bytes that are not the pin.
      AllFail makes every source fail; CancelPrimary is the user cancelling. }
    FailPrimary, CorruptPrimary, AllFail, CancelPrimary: Boolean;
    procedure Download(const URL, Destination: String);
  end;
var Root, Input, Catalog, PrivateRoot: String; Downloader: TDownloader;
    Spec: THipSourceSpec; ResultCode: THipInstallResult; Row: GCatRec;
    Checks: Integer; Header: TCatHeader; Info: TCatHdrInfo;
    Version, CallsBefore: Integer; Filter, OK, RaisedError: Boolean;
procedure Require(Value: Boolean; const Description: String);
begin
  if not Value then raise Exception.Create(Description);
  Inc(Checks);
end;
procedure TDownloader.Download(const URL, Destination: String);
begin
  Inc(Calls); LastURL := URL;
  if CancelPrimary then Abort;
  if FailPrimary or CorruptPrimary or AllFail then begin
    if AllFail or (FailPrimary and (URL = Spec.URL)) then
      raise Exception.Create('synthetic unreachable source');
    if CorruptPrimary and (URL = Spec.URL) then begin
      with TStringList.Create do try Text := 'synthetic security check page'; SaveToFile(Destination);
      finally Free; end;
      Exit;
    end;
    Require(CopyFile(Source, Destination, False), 'Owned synthetic mirror input copied');
    Exit;
  end;
  Require(URL = Spec.URL, 'Original source URL reaches downloader');
  Require(FileSHA256(ExtractFileDir(Destination) + '/TERMS.txt') = OptionalHipTermsSHA256,
    'Exact accepted terms exist before first download callback');
  Require(CopyFile(Source, Destination, False), 'Owned synthetic input copied');
end;
{ Regression: the install used only the primary source, so an unreachable or
  misbehaving primary (CfA redirecting to itself) failed every install even
  though a mirror served the identical pinned file. }
procedure RequireMirrorInstall(const Name: String; Fail, Corrupt: Boolean);
var Target, Notices: String; Before: Integer;
begin
  Target := Root + '/' + Name; Before := Downloader.Calls;
  Downloader.FailPrimary := Fail; Downloader.CorruptPrimary := Corrupt;
  try
    ResultCode := InstallOptionalHipparcos(Target, ParamStr(2), True, @Downloader.Download, Spec);
  finally Downloader.FailPrimary := False; Downloader.CorruptPrimary := False; end;
  Require((ResultCode = hirInstalled) and (Downloader.Calls = Before + 2), Name + ': mirror installs after the primary');
  Require((Downloader.LastURL <> Spec.URL) and (Copy(Downloader.LastURL, 1, 8) = 'https://'), Name + ': HTTPS mirror used');
  Require(ValidateHipInstallation(Target, Spec), Name + ': mirror installation validates');
  with TStringList.Create do try
    LoadFromFile(Target + '/' + OptionalHipDirectory + '/NOTICES.txt'); Notices := Text;
  finally Free; end;
  Require(Pos('Downloaded from: ' + Downloader.LastURL, Notices) > 0, Name + ': notices name the mirror');
end;
function StagingLeft(const Target: String): Boolean;
var Search: TSearchRec;
begin
  Result := FindFirst(Target + '/.optional-hip-*', faAnyFile or faDirectory, Search) = 0;
  FindClose(Search);
end;
procedure Put(var Text: String; First, Width: Integer; const Value: String);
var I: Integer;
begin
  for I := 1 to Length(Value) do Text[First + Width - Length(Value) + I - 1] := Value[I];
end;
procedure RejectManifestString(const Key, Value: String);
var Text: TStringList; Document: TJSONData; Original: String; Failed: Boolean;
begin
  Text := TStringList.Create;
  try
    Text.LoadFromFile(PrivateRoot + '/' + OptionalHipDirectory + '/installation.json');
    Original := Text.Text;
    Document := GetJSON(Original);
    try
      TJSONObject(Document).Strings[Key] := Value;
      Text.Text := Document.FormatJSON;
      Text.SaveToFile(PrivateRoot + '/' + OptionalHipDirectory + '/installation.json');
      Failed := False;
      try ValidateHipInstallation(PrivateRoot, Spec);
      except on E: Exception do Failed := True; end;
      Require(Failed, 'Altered manifest field rejected: ' + Key);
    finally
      Document.Free;
      Text.Text := Original;
      Text.SaveToFile(PrivateRoot + '/' + OptionalHipDirectory + '/installation.json');
    end;
  finally Text.Free; end;
end;
procedure Fixture(const Filename: String);
var First, Second, Third, Missing, Text: String; Stream: TFileStream;
begin
  First := 'H' + StringOfChar(' ',449); Second := First; Missing := First;
  Put(First,9,6,'1'); Put(First,42,5,'-1.44'); Put(First,52,12,'359.99');
  Put(First,65,12,'-30'); Put(First,80,7,'-0.25'); Put(First,88,8,'-500'); Put(First,97,8,'300');
  Put(Second,9,6,'42'); Put(Second,42,5,'8.25'); Put(Second,52,12,'10');
  Put(Second,65,12,'90'); Put(Second,80,7,'0'); Put(Second,88,8,'0'); Put(Second,97,8,'0');
  Third := 'H' + StringOfChar(' ',449);
  Put(Third,9,6,'120416'); Put(Third,42,5,'2.5'); Put(Third,52,12,'20');
  Put(Third,65,12,'-45'); Put(Third,80,7,'0'); Put(Third,88,8,'0'); Put(Third,97,8,'0');
  Put(Missing,9,6,'333'); Text := First + #10 + Second + #10 + Third + #10 + Missing + #10;
  Stream := TFileStream.Create(Filename,fmCreate);
  try Stream.WriteBuffer(Text[1],Length(Text)); finally Stream.Free; end;
end;
begin
  try
    Require(ParamCount = 3, 'Expected owned scratch root, converter and pinned declaration');
    LoadOptionalHipMetadata(ParamStr(3));
    Require(OptionalHipTerms <> '', 'Pinned legal metadata loaded');
    Root := ExcludeTrailingPathDelimiter(ParamStr(1));
    Require(CreateDir(Root), 'Owned installation fixture root created');
    RaisedError := False;
    try LoadOptionalHipMetadata(Root + '/missing.json'); except on E: Exception do RaisedError := True; end;
    Require(RaisedError, 'Missing legal declaration rejected');
    with TStringList.Create do begin
      try Text := '{}'; SaveToFile(Root + '/altered.json'); finally Free; end;
    end;
    RaisedError := False;
    try LoadOptionalHipMetadata(Root + '/altered.json'); except on E: Exception do RaisedError := True; end;
    Require(RaisedError, 'Changed legal metadata hash rejected');
    Require(fpSymlink(PChar(ParamStr(3)), PChar(Root + '/linked.json')) = 0, 'Owned linked metadata fixture');
    RaisedError := False;
    try LoadOptionalHipMetadata(Root + '/linked.json'); except on E: Exception do RaisedError := True; end;
    Require(RaisedError, 'Linked legal metadata rejected');
    LoadOptionalHipMetadata(ParamStr(3));

    Downloader := TDownloader.Create;
    try
      Spec := ProductionHipparcosSource;
      PrivateRoot := Root + '/declined';
      ResultCode := InstallOptionalHipparcos(PrivateRoot, Root + '/not-a-converter', False, nil, Spec);
      Require((ResultCode = hirDeclined) and not DirectoryExists(PrivateRoot) and
        (Downloader.Calls = 0), 'Decline creates or downloads nothing');
      Input := Root + '/owned.dat'; Fixture(Input); Downloader.Source := Input;
      Spec.SourceSHA256 := FileSHA256(Input); Spec.SourceBytes := 1804;
      Spec.SourceRows := 4; Spec.SelectedRows := 3; Spec.MissingPositionRows := 1;
      Spec.MissingMagnitudeRows := 1; Spec.SkippedRows := 1;
      PrivateRoot := Root + '/accepted catalog with spaces';
      ResultCode := InstallOptionalHipparcos(PrivateRoot, ParamStr(2), True, @Downloader.Download, Spec);
      Require((ResultCode = hirInstalled) and (Downloader.Calls = 1), 'Explicit acceptance converts and installs once');
      Require(ValidateHipInstallation(PrivateRoot, Spec), 'Entire private installation verifies');
      Require(not OptionalHipparcosInstalled(PrivateRoot), 'Synthetic fixture cannot claim production ESA catalog installation');
      Catalog := OptionalHipCatalogPath(PrivateRoot);
      SetGCatPath(Catalog, 'star'); GetGCatInfo(Header,Info,Version,Filter,OK);
      Require(OK and (Version = rtStar) and (Header.Epoch = 1991.25) and
        (Trim(Header.flabel[4]) = 'mV'), 'Actual original-epoch V catalog reader');
      FindNumGCatRec(Catalog, 'star', 'HIP1', Header.ixkeylen, Row, OK);
      Require(OK and (Abs(Row.ra - 359.99) < 1e-6) and
        (Abs(Row.star.px + 0.00025) < 1e-8) and (Abs(Row.star.pmra + 0.5) < 1e-7), 'Actual complete ID, position, negative parallax and unit scaling');
      FindNumGCatRec(Catalog, 'star', 'HIP42', Header.ixkeylen, Row, OK);
      Require(OK and Row.star.valid[vsPmra] and (Row.star.pmra = 0), 'Measured zero motion stays measured');
      FindNumGCatRec(Catalog, 'star', 'HIP120416', Header.ixkeylen, Row, OK);
      Require(OK and (Abs(Row.ra - 20) < 1e-6), 'Complete six-digit HIP search identifier retained');
      ResultCode := InstallOptionalHipparcos(PrivateRoot, ParamStr(2), True, @Downloader.Download, Spec);
      Require((ResultCode = hirAlreadyInstalled) and (Downloader.Calls = 1), 'Validated repeat reuses private data without downloading');
      RequireMirrorInstall('unreachable-primary', True, False);
      RequireMirrorInstall('wrong-bytes-primary', False, True);
      Downloader.AllFail := True; RaisedError := False;
      try InstallOptionalHipparcos(Root + '/no-source', ParamStr(2), True, @Downloader.Download, Spec);
      except on E: Exception do RaisedError := Pos('could not be downloaded from any mirror', E.Message) > 0; end;
      Downloader.AllFail := False;
      Require(RaisedError and not DirectoryExists(Root + '/no-source/' + OptionalHipDirectory) and
        not StagingLeft(Root + '/no-source'), 'Every source failing installs nothing and leaves no staging');
      { Regression (#118): cancelling the download moved on to the next mirror,
        so the user had to cancel once per source. A cancel must stop the
        install at once and leave nothing behind. }
      Downloader.CancelPrimary := True; RaisedError := False; CallsBefore := Downloader.Calls;
      try InstallOptionalHipparcos(Root + '/cancelled', ParamStr(2), True, @Downloader.Download, Spec);
      except on E: EAbort do RaisedError := True; end;
      Downloader.CancelPrimary := False;
      Require(RaisedError and (Downloader.Calls = CallsBefore + 1) and
        not DirectoryExists(Root + '/cancelled/' + OptionalHipDirectory) and
        not StagingLeft(Root + '/cancelled'), 'Cancelling stops at once and leaves no staging');
      Downloader.Calls := 1;
      ResultCode := InstallOptionalHipparcos(PrivateRoot, ParamStr(2), False, @Downloader.Download, Spec);
      Require((ResultCode = hirDeclined) and ValidateHipInstallation(PrivateRoot,Spec), 'Decline never deletes existing private data');
      RaisedError := False;
      try
        InstallOptionalHipparcos(Root + '/bad-converter', Input, True, @Downloader.Download, Spec);
      except on E: Exception do RaisedError := True; end;
      Require(RaisedError and not DirectoryExists(Root + '/bad-converter') and
        (Downloader.Calls = 1), 'Unsafe converter rejected before download or private root creation');
      RejectManifestString('converter_sha256', StringOfChar('X', 64));
      RejectManifestString('accepted_at_utc', 'not-a-UTC-date');
      RejectManifestString('source_sha256', StringOfChar('0',64));
      Require(ValidateHipInstallation(PrivateRoot, Spec), 'Original manifest restored after negative fixtures');
      with TStringList.Create do begin
        try
          Text := 'owned unexpected-data fixture';
          SaveToFile(PrivateRoot + '/' + OptionalHipDirectory + '/unexpected.dat');
        finally Free; end;
      end;
      RaisedError := False;
      try ValidateHipInstallation(PrivateRoot, Spec); except on E: Exception do RaisedError := True; end;
      Require(RaisedError, 'Unexpected installation-root data rejected');
      DeleteFile(PrivateRoot + '/' + OptionalHipDirectory + '/unexpected.dat');
      Require(ValidateHipInstallation(PrivateRoot, Spec), 'Private installation remains valid after removing owned extra fixture');
      DeleteFile(IncludeTrailingPathDelimiter(Catalog) + 'star01.dat');
      RaisedError := False;
      try ValidateHipInstallation(PrivateRoot,Spec); except on E: Exception do RaisedError := True; end;
      Require(RaisedError, 'Missing converted data cannot claim valid installation');
      RaisedError := False;
      try InstallOptionalHipparcos(PrivateRoot,ParamStr(2),True,@Downloader.Download,Spec);
      except on E: Exception do RaisedError := True; end;
      Require(RaisedError and (Downloader.Calls = 1), 'Altered private installation is not overwritten or redownloaded');
      WriteLn('PASS: optional private installation checks=',Checks);
    finally Downloader.Free; end;
  except on E: Exception do begin WriteLn(StdErr, 'FAILED: ', E.Message); Halt(1); end; end;
end.
