// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
unit cu_profileimport;
{$mode objfpc}{$H+}
interface
uses SysUtils;
type
  EProfileImportError = class(Exception);
  TProfileImportResult = (pirAlreadyPresent, pirSourceMissing, pirDeclined, pirImported);
function ProfileImportNeeded(const Previous, Target: String): Boolean;
function ImportPreviousProfile(const Previous, Target: String; Accept: Boolean): TProfileImportResult;
implementation
uses Classes, IniFiles, BaseUnix, FileUtil;

function Canonical(const Path: String): String;
begin
  if Trim(Path) = '' then raise EProfileImportError.Create('Empty profile path');
  Result := ExcludeTrailingPathDelimiter(ExpandFileName(Path));
  if Result = '' then raise EProfileImportError.Create('Invalid profile path');
end;
procedure ValidateDirectory(const Path: String);
var Info: Stat;
begin
  if (fpLStat(PChar(Path), Info) <> 0) or not FPS_ISDIR(Info.st_mode) then
    raise EProfileImportError.Create('Profile directory is missing, linked or invalid');
end;
function ProfileImportNeeded(const Previous, Target: String): Boolean;
var Source, Destination: String;
begin
  Source := Canonical(Previous);
  Destination := Canonical(Target);
  if DirectoryExists(Destination) or FileExists(Destination) then Exit(False);
  if not DirectoryExists(Source) then Exit(False);
  ValidateDirectory(Source);
  Result := True;
end;
procedure Inventory(const Base, Relative: String; Files, Directories: TStringList; Depth: Integer);
var Search: TSearchRec;
    Name, Path: String;
    Info: Stat;
    Code: Integer;
    BasePath: String;
begin
  if Depth > 64 then raise EProfileImportError.Create('Profile directory nesting exceeds limit');
  BasePath := IncludeTrailingPathDelimiter(Base) + Relative;
  if fpAccess(PChar(BasePath), R_OK or X_OK) <> 0 then
    raise EProfileImportError.Create('Profile directory cannot be read completely');
  Code := FindFirst(BasePath + '*', faAnyFile or faSymLink, Search);
  if Code <> 0 then begin
    if (Code in [2, 18]) or ((Code = -1) and (fpGetErrNo in [2, 18])) then Exit;
    raise EProfileImportError.Create('Profile directory enumeration failed');
  end;
  try
    repeat
      if (Search.Name <> '.') and (Search.Name <> '..') then begin
        Name := Relative + Search.Name;
        Path := IncludeTrailingPathDelimiter(Base) + Name;
        if fpLStat(PChar(Path), Info) <> 0 then
          raise EProfileImportError.Create('Profile entry changed during inspection');
        if FPS_ISDIR(Info.st_mode) then begin
          Directories.Add(Name);
          Inventory(Base, IncludeTrailingPathDelimiter(Name), Files, Directories, Depth + 1);
        end else if FPS_ISREG(Info.st_mode) then
          Files.Add(Name)
        else
          raise EProfileImportError.Create('Profile contains a symbolic link or special file');
        if Files.Count + Directories.Count > 100000 then
          raise EProfileImportError.Create('Profile file count exceeds limit');
      end;
      Code := FindNext(Search);
    until Code <> 0;
    if not ((Code in [2, 18]) or ((Code = -1) and (fpGetErrNo in [0, 2, 18]))) then
      raise EProfileImportError.Create('Profile enumeration did not finish successfully');
  finally FindClose(Search); end;
end;
function SameBytes(const First, Second: String): Boolean;
var A, B: TFileStream;
    BufferA, BufferB: array[0..65535] of Byte;
    CountA, CountB: LongInt;
begin
  Result := False;
  A := TFileStream.Create(First, fmOpenRead or fmShareDenyWrite);
  try
    B := TFileStream.Create(Second, fmOpenRead or fmShareDenyWrite);
    try
      repeat
        CountA := A.Read(BufferA, SizeOf(BufferA));
        CountB := B.Read(BufferB, SizeOf(BufferB));
        if (CountA <> CountB) or not CompareMem(@BufferA, @BufferB, CountA) then Exit;
      until CountA = 0;
      Result := True;
    finally B.Free; end;
  finally A.Free; end;
end;
procedure RebaseSettings(const Filename, Previous, Target: String);
var Settings: TMemIniFile;
    Sections, Keys: TStringList;
    I, J: Integer;
    Value, Prefix: String;
begin
  if not FileExists(Filename) then Exit;
  Prefix := IncludeTrailingPathDelimiter(Previous);
  Settings := TMemIniFile.Create(Filename);
  Sections := TStringList.Create;
  Keys := TStringList.Create;
  try
    Settings.ReadSections(Sections);
    for I := 0 to Sections.Count - 1 do begin
      Keys.Clear;
      Settings.ReadSection(Sections[I], Keys);
      for J := 0 to Keys.Count - 1 do begin
        Value := Settings.ReadString(Sections[I], Keys[J], '');
        if Value = Previous then Value := Target
        else if Copy(Value, 1, Length(Prefix)) = Prefix then
          Value := IncludeTrailingPathDelimiter(Target) + Copy(Value, Length(Prefix) + 1, MaxInt);
        Settings.WriteString(Sections[I], Keys[J], Value);
      end;
    end;
    Settings.WriteString('main', 'PrivateDir', Target);
    Settings.UpdateFile;
  finally Keys.Free; Sections.Free; Settings.Free; end;
end;
procedure RecordDecision(const Directory, Decision: String);
var Marker: TMemIniFile;
begin
  Marker := TMemIniFile.Create(IncludeTrailingPathDelimiter(Directory) + 'profile-import.ini');
  try
    Marker.WriteInteger('profile-import', 'schema-version', 1);
    Marker.WriteString('profile-import', 'decision', Decision);
    Marker.UpdateFile;
  finally Marker.Free; end;
end;
function ImportPreviousProfile(const Previous, Target: String; Accept: Boolean): TProfileImportResult;
var Source, Destination, Temporary, Parent, Name: String;
    Files, Directories: TStringList;
    Info: Stat;
    ID: TGUID;
    Created: Boolean;
begin
  Source := Canonical(Previous);
  Destination := Canonical(Target);
  if (Source = Destination) or
    (Pos(IncludeTrailingPathDelimiter(Source), IncludeTrailingPathDelimiter(Destination)) = 1) or
    (Pos(IncludeTrailingPathDelimiter(Destination), IncludeTrailingPathDelimiter(Source)) = 1) then
    raise EProfileImportError.Create('Profile roots must be separate');
  if (fpLStat(PChar(Destination), Info) = 0) and not FPS_ISDIR(Info.st_mode) then
    raise EProfileImportError.Create('Product profile path is occupied or linked');
  if DirectoryExists(Destination) then begin
    ValidateDirectory(Destination);
    Exit(pirAlreadyPresent);
  end;
  if FileExists(Destination) then raise EProfileImportError.Create('Product profile path is occupied');
  if not DirectoryExists(Source) then Exit(pirSourceMissing);
  ValidateDirectory(Source);
  Parent := ExtractFileDir(Destination);
  if not ForceDirectories(Parent) then raise EProfileImportError.Create('Cannot create profile parent');
  ValidateDirectory(Parent);
  Files := TStringList.Create;
  Directories := TStringList.Create;
  Temporary := '';
  Created := False;
  try
    if Accept then Inventory(Source, '', Files, Directories, 0);
    if CreateGUID(ID) <> 0 then raise EProfileImportError.Create('Cannot create import transaction ID');
    Temporary := IncludeTrailingPathDelimiter(Parent) + '.profile-import-' + GUIDToString(ID);
    if not CreateDir(Temporary) then raise EProfileImportError.Create('Cannot create import transaction');
    Created := True;
    if fpChmod(PChar(Temporary), &700) <> 0 then raise EProfileImportError.Create('Cannot protect imported profile');
    if Accept then begin
      for Name in Directories do begin
        if not ForceDirectories(IncludeTrailingPathDelimiter(Temporary) + Name) then
          raise EProfileImportError.Create('Cannot create imported directory');
        if fpChmod(PChar(IncludeTrailingPathDelimiter(Temporary) + Name), &700) <> 0 then
          raise EProfileImportError.Create('Cannot protect imported directory');
      end;
      for Name in Files do begin
        if (fpLStat(PChar(IncludeTrailingPathDelimiter(Source) + Name), Info) <> 0) or
          not FPS_ISREG(Info.st_mode) then raise EProfileImportError.Create('Profile file changed before copying');
        if not CopyFile(IncludeTrailingPathDelimiter(Source) + Name, IncludeTrailingPathDelimiter(Temporary) + Name) or
          not SameBytes(IncludeTrailingPathDelimiter(Source) + Name, IncludeTrailingPathDelimiter(Temporary) + Name) then
          raise EProfileImportError.Create('Imported file differs from its source');
        if fpChmod(PChar(IncludeTrailingPathDelimiter(Temporary) + Name), &600 or (Info.st_mode and &100)) <> 0 then
          raise EProfileImportError.Create('Cannot protect imported file');
      end;
      RebaseSettings(IncludeTrailingPathDelimiter(Temporary) + 'skychart.ini', Source, Destination);
      RecordDecision(Temporary, 'imported');
      Result := pirImported;
    end else begin
      RecordDecision(Temporary, 'declined');
      Result := pirDeclined;
    end;
    if DirectoryExists(Destination) or FileExists(Destination) or not RenameFile(Temporary, Destination) then
      raise EProfileImportError.Create('Product profile appeared during import; nothing overwritten');
    Temporary := '';
  finally
    if Created and (Temporary <> '') then DeleteDirectory(Temporary, False);
    Directories.Free;
    Files.Free;
  end;
end;
end.
