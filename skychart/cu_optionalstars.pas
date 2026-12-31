// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
unit cu_optionalstars;
{$mode objfpc}{$H+}{$codepage utf8}
interface
uses cu_hipparcos;
type
  THipDownloadEvent = procedure(const URL, Destination: String) of object;
  THipInstallResult = (hirDeclined, hirInstalled, hirAlreadyInstalled);
const
  OptionalHipDirectory = 'optional-hipparcos-v1';

  OptionalHipTermsSHA256 = '6eb49ec4055935c7a69867dd9019d0cef11cfc9a9d7a16b5bc599b9d4a299336';
  OptionalHipMetadataSHA256 = 'f232b746b9800fbb330bdfaa139215dcc3687ff3cd66ff973ec1375ba9b6252f';
procedure LoadOptionalHipMetadata(const Filename: String);
function OptionalHipTerms: String;
function OptionalHipLicenseURL: String;
function OptionalHipCatalogPath(const PrivateCatalogRoot: String): String;
function ValidateHipInstallation(const PrivateCatalogRoot: String; const Spec: THipSourceSpec): Boolean;
function OptionalHipparcosInstalled(const PrivateCatalogRoot: String): Boolean;
function InstallOptionalHipparcos(const PrivateCatalogRoot, Converter: String;
  Accepted: Boolean; Download: THipDownloadEvent; const Spec: THipSourceSpec): THipInstallResult;
implementation
uses Classes, SysUtils, BaseUnix, FileUtil, DateUtils, Process, fpjson, jsonparser,
     gcatunit, cu_filehash, cu_branding;

var CachedTerms, CachedLicenseURL: String;

function OptionalHipTerms: String;
begin
  if CachedTerms = '' then raise Exception.Create('Optional catalog metadata has not been loaded');
  Result := CachedTerms;
end;
function OptionalHipLicenseURL: String;
begin
  if CachedLicenseURL = '' then raise Exception.Create('Optional catalog metadata has not been loaded');
  Result := CachedLicenseURL;
end;
function OptionalHipCatalogPath(const PrivateCatalogRoot: String): String;
begin
  Result := IncludeTrailingPathDelimiter(PrivateCatalogRoot) + OptionalHipDirectory + '/catalog';
end;
function InstallationRoot(const PrivateCatalogRoot: String): String;
begin
  Result := IncludeTrailingPathDelimiter(PrivateCatalogRoot) + OptionalHipDirectory;
end;
procedure RegularData(const Filename: String; Maximum: Int64);
var Info: Stat;
begin
  RequireSafePath(Filename, False, True);
  if (fpLStat(PChar(Filename), Info) <> 0) or not FPS_ISREG(Info.st_mode) or
     ((Info.st_mode and &111) <> 0) or (Info.st_size < 0) or (Info.st_size > Maximum) then
    raise Exception.Create('Missing, linked, executable or oversized optional data file');
end;
procedure LoadOptionalHipMetadata(const Filename: String);
var Lines: TStringList; Document, Terms: TJSONData; Text, URL: String;
begin
  RegularData(Filename, 10000);
  if FileSHA256(Filename) <> OptionalHipMetadataSHA256 then
    raise Exception.Create('Optional catalog declaration differs from its pinned metadata');
  Lines := TStringList.Create;
  try Lines.LoadFromFile(Filename); Document := GetJSON(Lines.Text);
  finally Lines.Free; end;
  try
    if not (Document is TJSONObject) then raise Exception.Create('Unparsed optional declaration');
    Terms := TJSONObject(Document).Find('terms');
    if not (Terms is TJSONObject) then raise Exception.Create('Missing optional data terms');
    if (TJSONObject(Terms).Get('sha256','') <> OptionalHipTermsSHA256) or
      not TJSONObject(Terms).Get('accept_before_download',False) then
      raise Exception.Create('Optional prior-consent declaration changed');
    Text := TJSONObject(Terms).Get('text',''); URL := TJSONObject(Terms).Get('license_url','');
    if (Text = '') or (Copy(URL,1,8) <> 'https://') or
      (Pos('License: ' + URL,Text) = 0) then raise Exception.Create('Incomplete optional legal metadata');
    CachedTerms := Text; CachedLicenseURL := URL;
  finally Document.Free; end;
end;

procedure WriteTextFile(const Filename, Text: String);
var Stream: TFileStream;
begin
  if FileExists(Filename) or DirectoryExists(Filename) then raise Exception.Create('Owned output collision');
  Stream := TFileStream.Create(Filename, fmCreate);
  try if Text <> '' then Stream.WriteBuffer(Text[1], Length(Text)); finally Stream.Free; end;
  if fpChmod(PChar(Filename), &600) <> 0 then raise Exception.Create('Cannot protect private catalog data');
end;
function CatalogFilename(Index: Integer): String;
begin
  case Index of
    0: Result := 'star.hdr';
    1: Result := 'star.ixr';
    else Result := 'star' + Format('%.2d', [Index - 1]) + '.dat';
  end;
end;
function FileSizeOf(const Filename: String): Int64;
var Stream: TFileStream;
begin
  Stream := TFileStream.Create(Filename, fmOpenRead or fmShareDenyWrite);
  try Result := Stream.Size; finally Stream.Free; end;
end;
procedure ValidateCatalog(const Directory: String; ExpectedRows: Integer);
var Header: TFileHeader; Stream: TFileStream; Search: TSearchRec;
    I, Count: Integer; Records, Size: Int64;
begin
  RequireSafePath(Directory, True, True);
  Count := 0;
  I := FindFirst(IncludeTrailingPathDelimiter(Directory) + '*', faAnyFile, Search);
  try
    while I = 0 do begin
      if (Search.Name <> '.') and (Search.Name <> '..') then begin
        Inc(Count);
        if Search.Attr and faDirectory <> 0 then raise Exception.Create('Unexpected optional catalog subdirectory');
      end;
      I := FindNext(Search);
    end;
  finally FindClose(Search); end;
  if Count <> 52 then raise Exception.Create('Optional catalog must contain exactly52 files');
  for I := 0 to 51 do RegularData(IncludeTrailingPathDelimiter(Directory) + CatalogFilename(I), 40000000);
  if FileSizeOf(IncludeTrailingPathDelimiter(Directory) + 'star.hdr') <> SizeOf(Header) then
    raise Exception.Create('Wrong optional catalog header length');
  Stream := TFileStream.Create(IncludeTrailingPathDelimiter(Directory) + 'star.hdr', fmOpenRead);
  try Stream.ReadBuffer(Header, SizeOf(Header)); finally Stream.Free; end;
  if (Header.hdrl <> SizeOf(Header)) or (String(Header.version) <> 'CDCSTAR1') or
    (Header.IdFormat <> 0) or (Header.FileNum <> 50) or (Header.reclen <= 0) or not Header.HighPrecPM or
    (Header.Equinox <> 2000) or (Header.Epoch <> 1991.25) or
    (Trim(Header.LongName) <> OptionalHipTitle) or (Trim(Header.flabel[4]) <> 'mV') then
    raise Exception.Create('Optional catalog frame, epoch, band or layout differs');
  Records := 0;
  for I := 2 to 51 do begin
    Size := FileSizeOf(IncludeTrailingPathDelimiter(Directory) + CatalogFilename(I));
    if Size mod Header.reclen <> 0 then raise Exception.Create('Truncated optional catalog record');
    Inc(Records, Size div Header.reclen);
  end;
  if Records <> ExpectedRows then raise Exception.Create('Optional catalog record count differs');
end;
function ExactString(Document: TJSONObject; const Key: String): String;
var Value: TJSONData;
begin
  Value := Document.Find(Key);
  if (Value = nil) or (Value.JSONType <> jtString) then raise Exception.Create('Missing optional manifest text');
  Result := Value.AsString;
end;
procedure ExactInteger(Document: TJSONObject; const Key: String; Expected: Int64);
var Value: TJSONData;
begin
  Value := Document.Find(Key);
  if (Value = nil) or (Value.JSONType <> jtNumber) or (Value.AsJSON <> IntToStr(Expected)) then
    raise Exception.Create('Missing or changed optional manifest number');
end;
function IsSHA256(const Value: String): Boolean;
var I: Integer;
begin
  Result := Length(Value) = 64;
  if not Result then Exit;
  for I := 1 to Length(Value) do if not (Value[I] in ['0'..'9', 'a'..'f']) then Exit(False);
end;
procedure ValidateInstallationEntries(const Root: String);
var Search: TSearchRec; Code, Count: Integer;
begin
  Count := 0;
  Code := FindFirst(IncludeTrailingPathDelimiter(Root) + '*', faAnyFile, Search);
  try
    while Code = 0 do begin
      if (Search.Name <> '.') and (Search.Name <> '..') then begin
        if (Search.Name <> 'catalog') and (Search.Name <> 'hip_main.dat') and
          (Search.Name <> 'TERMS.txt') and (Search.Name <> 'NOTICES.txt') and
          (Search.Name <> 'installation.json') then raise Exception.Create('Unexpected private installation member');
        Inc(Count);
      end;
      Code := FindNext(Search);
    end;
  finally FindClose(Search); end;
  if Count <> 5 then raise Exception.Create('Incomplete private installation members');
end;
function ValidateInstallRoot(const Root: String; const Spec: THipSourceSpec): Boolean;
var Source, Filename, Stamp: String; Document: TJSONData; Data, Row: TJSONObject;
    Files: TJSONArray; Text: TStringList; I: Integer; Date: TDateTime;
begin
  Result := False;
  RequireSafePath(Root, True, True);
  ValidateInstallationEntries(Root);
  RegularData(Root + '/installation.json', 100000);
  Text := TStringList.Create;
  try Text.LoadFromFile(Root + '/installation.json'); Document := GetJSON(Text.Text);
  finally Text.Free; end;
  try
    if not (Document is TJSONObject) then raise Exception.Create('Unparsed optional installation manifest');
    Data := TJSONObject(Document);
    if Data.Count <> 16 then raise Exception.Create('Unknown optional installation manifest schema');
    ExactInteger(Data, 'schema_version', 1);
    if not Data.Get('terms_accepted', False) or (Data.Find('terms_accepted').JSONType <> jtBoolean) or
      (ExactString(Data, 'terms_sha256') <> OptionalHipTermsSHA256) or
      (ExactString(Data, 'source_url') <> Spec.URL) or
      (ExactString(Data, 'source_sha256') <> Spec.SourceSHA256) or
      (ExactString(Data, 'frame') <> 'ICRS') or (ExactString(Data, 'band') <> 'V') or
      (ExactString(Data, 'product') <> ProductName) then raise Exception.Create('Wrong optional source or acceptance record');
    ExactInteger(Data, 'source_bytes', Spec.SourceBytes);
    ExactInteger(Data, 'source_rows', Spec.SourceRows);
    ExactInteger(Data, 'selected_rows', Spec.SelectedRows);
    if (Data.Find('epoch') = nil) or (Data.Find('epoch').JSONType <> jtNumber) or
      (Data.Find('epoch').AsFloat <> 1991.25) then raise Exception.Create('Wrong original reference epoch');
    Stamp := ExactString(Data, 'accepted_at_utc');
    if (Stamp = '') or (Stamp[Length(Stamp)] <> 'Z') or not TryISO8601ToDate(Stamp, Date, True) then
      raise Exception.Create('Missing UTC acceptance date');
    if not IsSHA256(ExactString(Data, 'converter_sha256')) or (ExactString(Data, 'product_version') = '') then
      raise Exception.Create('Missing converter/product identity');
    Source := Root + '/hip_main.dat'; RegularData(Source, Spec.SourceBytes);
    if (FileSizeOf(Source) <> Spec.SourceBytes) or (FileSHA256(Source) <> Spec.SourceSHA256) then
      raise Exception.Create('Private original source changed');
    RegularData(Root + '/TERMS.txt', 10000);
    if FileSHA256(Root + '/TERMS.txt') <> OptionalHipTermsSHA256 then raise Exception.Create('Accepted terms changed');
    RegularData(Root + '/NOTICES.txt', 20000);
    Text := TStringList.Create;
    try Text.LoadFromFile(Root + '/NOTICES.txt');
      if Pos(OptionalHipTerms, Text.Text) <> 1 then raise Exception.Create('Private optional credit is missing');
    finally Text.Free; end;
    ValidateCatalog(Root + '/catalog', Spec.SelectedRows);
    if not (Data.Find('files') is TJSONArray) then raise Exception.Create('Missing optional catalog checksums');
    Files := TJSONArray(Data.Find('files'));
    if Files.Count <> 52 then raise Exception.Create('Incomplete optional output manifest');
    for I := 0 to 51 do begin
      if not (Files[I] is TJSONObject) then raise Exception.Create('Unparsed optional catalog output');
      Row := TJSONObject(Files[I]);
      if (Row.Count <> 3) or (ExactString(Row, 'path') <> 'catalog/' + CatalogFilename(I)) then
        raise Exception.Create('Unsafe or unexpected optional catalog member');
      Filename := Root + '/' + ExactString(Row, 'path');
      ExactInteger(Row, 'size', FileSizeOf(Filename));
      if ExactString(Row, 'sha256') <> FileSHA256(Filename) then raise Exception.Create('Optional catalog output changed');
    end;
    Result := True;
  finally Document.Free; end;
end;
function ValidateHipInstallation(const PrivateCatalogRoot: String; const Spec: THipSourceSpec): Boolean;
begin
  Result := ValidateInstallRoot(InstallationRoot(PrivateCatalogRoot), Spec);
end;
function OptionalHipparcosInstalled(const PrivateCatalogRoot: String): Boolean;
begin
  try Result := ValidateHipInstallation(PrivateCatalogRoot, ProductionHipparcosSource);
  except on E: Exception do Result := False; end;
end;
procedure RequireConverter(const Filename: String);
var Stream: TFileStream; Header: array[0..19] of Byte; Info: Stat;
begin
  RequireSafePath(Filename, False, True);
  if (fpLStat(PChar(Filename), Info) <> 0) or not FPS_ISREG(Info.st_mode) or
    ((Info.st_mode and &111) = 0) or (Info.st_size < SizeOf(Header)) then
    raise Exception.Create('Bundled converter is missing or unsafe');
  Stream := TFileStream.Create(Filename, fmOpenRead);
  try Stream.ReadBuffer(Header, SizeOf(Header)); finally Stream.Free; end;
  {$ifdef darwin}
  if (Header[0] <> $CF) or (Header[1] <> $FA) or (Header[2] <> $ED) or
    (Header[3] <> $FE) or (Header[4] <> $0C) or (Header[5] <> 0) or
    (Header[6] <> 0) or (Header[7] <> 1) then
    raise Exception.Create('Bundled converter must be an ARM64 Mach-O');
  {$else}
  {$ifdef linux}
  if (Header[0] <> $7F) or (Header[1] <> $45) or (Header[2] <> $4C) or
    (Header[3] <> $46) or (Header[4] <> 2) or (Header[5] <> 1) or
    (Header[18] <> $B7) or (Header[19] <> 0) then
    raise Exception.Create('Bundled converter must be an ARM64 ELF');
  {$else}
  raise Exception.Create('Unsupported optional catalog conversion platform');
  {$endif}
  {$endif}
end;
function SafeSourceURL(const URL: String): Boolean;
begin
  Result := (Copy(URL, 1, 8) = 'https://') and (Pos('@', URL) = 0) and
    (Pos(#0, URL) = 0) and (Pos(' ', URL) = 0);
end;
function SourceHost(const URL: String): String;
begin
  Result := Copy(URL, 9, MaxInt);
  if Pos('/', Result) > 0 then Result := Copy(Result, 1, Pos('/', Result) - 1);
end;
{ Fetch the pinned original from the primary source, then each mirror in turn.
  A source that fails, or serves anything but the pinned bytes, is skipped, so
  one unreachable host no longer blocks the install (CfA answered every request
  with a redirect to itself for a day in December 2026). A user cancel (EAbort)
  stops at once. Returns the source used. }
function DownloadPinnedSource(Download: THipDownloadEvent; const Spec: THipSourceSpec;
  const Destination: String): String;
var I: Integer; URL, Failures: String;
begin
  Result := ''; Failures := '';
  for I := -1 to High(Spec.Mirrors) do begin
    if I < 0 then URL := Spec.URL else URL := Spec.Mirrors[I];
    if FileExists(Destination) and not DeleteFile(Destination) then
      raise Exception.Create('Cannot remove a rejected original-source download');
    try
      Download(URL, Destination);
      RegularData(Destination, Spec.SourceBytes);
      if (FileSizeOf(Destination) <> Spec.SourceBytes) or (FileSHA256(Destination) <> Spec.SourceSHA256) then
        raise Exception.Create('the file differs from the pinned original');
      Exit(URL);
    except
      // The user cancelled: stop rather than ask the next mirror (#118).
      on EAbort do begin
        if FileExists(Destination) then DeleteFile(Destination);
        raise;
      end;
      on E: Exception do
      Failures := Failures + LineEnding + SourceHost(URL) + ': ' + E.Message;
    end;
  end;
  if FileExists(Destination) then DeleteFile(Destination);
  raise Exception.Create('The original source could not be downloaded from any mirror:' + Failures);
end;
function InstallOptionalHipparcos(const PrivateCatalogRoot, Converter: String;
  Accepted: Boolean; Download: THipDownloadEvent; const Spec: THipSourceSpec): THipInstallResult;
var Root, Scratch, Prepared, Catalog, Stamp, Filename, Used: String; GUID: TGUID;
    Created: Boolean; Summary: THipConversionSummary; Child: TProcess;
    Started: QWord; Data, Row: TJSONObject; Files: TJSONArray; I: Integer;
begin
  Result := hirDeclined;
  if not Accepted then Exit;
  if not Assigned(Download) then raise Exception.Create('An explicit original-source downloader is required');
  if not SafeSourceURL(Spec.URL) then raise Exception.Create('Unsafe original-source URL');
  for I := 0 to High(Spec.Mirrors) do
    if not SafeSourceURL(Spec.Mirrors[I]) then raise Exception.Create('Unsafe original-source mirror URL');
  RequireSafePath(PrivateCatalogRoot, True, False);
  RequireConverter(Converter);
  Root := InstallationRoot(PrivateCatalogRoot);
  if DirectoryExists(Root) or FileExists(Root) then begin
    if ValidateHipInstallation(PrivateCatalogRoot, Spec) then begin Result := hirAlreadyInstalled; Exit; end;
    raise Exception.Create('Existing optional catalog is not the validated installation');
  end;
  if not ForceDirectories(PrivateCatalogRoot) then raise Exception.Create('Cannot create private catalog root');
  RequireSafePath(PrivateCatalogRoot, True, True);
  if CreateGUID(GUID) <> 0 then raise Exception.Create('Cannot create owned installation identity');
  Scratch := IncludeTrailingPathDelimiter(PrivateCatalogRoot) + '.optional-hip-' + GUIDToString(GUID);
  Created := False;
  Stamp := FormatDateTime('yyyy-mm-dd"T"hh:nn:ss"Z"', LocalTimeToUniversal(Now));
  try
    if not CreateDir(Scratch) then raise Exception.Create('Cannot create private installation staging');
    Created := True;
    if fpChmod(PChar(Scratch), &700) <> 0 then raise Exception.Create('Cannot protect installation staging');
    WriteTextFile(Scratch + '/TERMS.txt', OptionalHipTerms);
    if FileSHA256(Scratch + '/TERMS.txt') <> OptionalHipTermsSHA256 then
      raise Exception.Create('Acceptance text differs from the pinned license terms');
    Used := DownloadPinnedSource(Download, Spec, Scratch + '/hip_main.dat');
    Prepared := Scratch + '/converter-inputs';
    Summary := PrepareHipparcos(Scratch + '/hip_main.dat', Prepared, Spec);
    Child := TProcess.Create(nil);
    try
      Child.Executable := Converter;
      Child.Parameters.Add('--project=' + Prepared + '/hipparcos.prj');
      Child.CurrentDirectory := Prepared;
      Child.Execute;
      Started := GetTickCount64;
      while Child.Running do begin
        if GetTickCount64 - Started > 180000 then begin
          Child.Terminate(1); Child.WaitOnExit;
          raise Exception.Create('Private optional catalog conversion timed out');
        end;
        Sleep(20);
      end;
      if Child.ExitStatus <> 0 then raise Exception.Create('Bundled optional catalog conversion failed');
    finally Child.Free; end;
    Catalog := Prepared + '/catalog';
    ValidateCatalog(Catalog, Spec.SelectedRows);
    if not RenameFile(Catalog, Scratch + '/catalog') then raise Exception.Create('Cannot stage converted catalog');
    if not DeleteFile(Prepared + '/hipparcos.txt') or not DeleteFile(Prepared + '/hipparcos.prj') or
      not RemoveDir(Prepared) then raise Exception.Create('Cannot remove owned conversion intermediates');
    WriteTextFile(Scratch + '/NOTICES.txt', OptionalHipTerms + LineEnding +
      'Source: ' + Spec.URL + LineEnding + 'Downloaded from: ' + Used + LineEnding + 'Input SHA-256: ' + Spec.SourceSHA256 + LineEnding +
      'Accepted at UTC: ' + Stamp + LineEnding + 'Converted privately by ' + ProductName +
      ' ' + ProductVersion + '; no converted NC catalog is distributed.' + LineEnding);
    Data := TJSONObject.Create;
    try
      Data.Add('schema_version', 1); Data.Add('terms_accepted', True);
      Data.Add('terms_sha256', OptionalHipTermsSHA256); Data.Add('accepted_at_utc', Stamp);
      Data.Add('source_url', Spec.URL); Data.Add('source_sha256', Spec.SourceSHA256);
      Data.Add('source_bytes', Spec.SourceBytes); Data.Add('source_rows', Summary.SourceRows);
      Data.Add('selected_rows', Summary.SelectedRows); Data.Add('frame', 'ICRS');
      Data.Add('epoch', 1991.25); Data.Add('band', 'V'); Data.Add('product', ProductName);
      Data.Add('product_version', ProductVersion); Data.Add('converter_sha256', FileSHA256(Converter));
      Files := TJSONArray.Create; Data.Add('files', Files);
      for I := 0 to 51 do begin
        Filename := 'catalog/' + CatalogFilename(I);
        Row := TJSONObject.Create; Row.Add('path', Filename);
        Row.Add('size', FileSizeOf(Scratch + '/' + Filename));
        Row.Add('sha256', FileSHA256(Scratch + '/' + Filename)); Files.Add(Row);
      end;
      WriteTextFile(Scratch + '/installation.json', Data.FormatJSON + LineEnding);
    finally Data.Free; end;
    if not ValidateInstallRoot(Scratch, Spec) then raise Exception.Create('Private staging did not validate');
    if not RenameFile(Scratch, Root) then raise Exception.Create('Cannot commit optional installation');
    Created := False;
    if not ValidateHipInstallation(PrivateCatalogRoot, Spec) then raise Exception.Create('Private installation did not validate');
    Result := hirInstalled;
  finally
    if Created and not DeleteDirectory(Scratch, False) then
      raise Exception.Create('Cannot remove owned failed installation staging');
  end;
end;
end.
