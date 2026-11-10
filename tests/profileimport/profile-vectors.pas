// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program ProfileImportVectors;
{$mode objfpc}{$H+}
uses Classes, SysUtils, IniFiles, BaseUnix, cu_profileimport;
var Root, OldDir, NewDir, OtherDir: String;
    Checks: Integer = 0;
    Settings: TMemIniFile;
procedure Require(Value: Boolean; const Description: String);
begin
  Inc(Checks);
  if not Value then raise Exception.Create(Description);
  WriteLn('PASS: ', Description);
end;
procedure Put(const Path, Value: String);
var Stream: TFileStream;
begin
  ForceDirectories(ExtractFileDir(Path));
  Stream := TFileStream.Create(Path, fmCreate);
  try if Length(Value)>0 then Stream.WriteBuffer(Value[1], Length(Value)); finally Stream.Free; end;
end;
function Get(const Path: String): String;
var Stream: TFileStream;
begin
  Stream := TFileStream.Create(Path, fmOpenRead);
  try SetLength(Result, Stream.Size); if Length(Result)>0 then Stream.ReadBuffer(Result[1], Length(Result));
  finally Stream.Free; end;
end;
procedure Reject(const Source, Target: String; const Description: String);
var Failed: Boolean;
begin
  Failed := False;
  try ImportPreviousProfile(Source, Target, True);
  except on E: EProfileImportError do Failed := True; end;
  Require(Failed, Description);
  Require(not DirectoryExists(Target), 'rejected import creates no profile');
end;
begin
  try
    Require(ParamCount = 1, 'isolated profile fixture directory supplied');
    Root := IncludeTrailingPathDelimiter(ExpandFileName(ParamStr(1)));
    Require(not DirectoryExists(Root), 'fresh profile fixture directory');
    OldDir := Root + 'upstream profile';
    NewDir := Root + 'product profile';
    OtherDir := OldDir + '-external';
    ForceDirectories(OldDir + '/empty directory');
    Put(OldDir + '/catalog/custom/observations.dat', 'private data'#0'bytes');
    Put(OldDir + '/database/cdc.db', 'synthetic database bytes');
    Put(OldDir + '/skychart.ini', '[main]'#10'PrivateDir=' + OldDir + #10 +
      '[catalog]'#10'Internal=' + OldDir + '/catalog/custom'#10'External=' + OtherDir + #10);
    Require(ProfileImportNeeded(OldDir, NewDir), 'existing upstream profile offered once');
    Require(ImportPreviousProfile(OldDir, NewDir, True) = pirImported, 'explicit acceptance imports');
    Require(Get(NewDir + '/catalog/custom/observations.dat') = 'private data'#0'bytes', 'user catalog bytes copied');
    Require(Get(NewDir + '/database/cdc.db') = 'synthetic database bytes', 'database bytes copied');
    Require(Get(OldDir + '/database/cdc.db') = 'synthetic database bytes', 'original database unchanged');
    Settings := TMemIniFile.Create(NewDir + '/skychart.ini');
    Require(Settings.ReadString('main','PrivateDir','') = NewDir, 'copied profile cannot redirect to original');
    Require(Settings.ReadString('catalog','Internal','') = NewDir + '/catalog/custom', 'owned catalog path rebased');
    Require(Settings.ReadString('catalog','External','') = OtherDir, 'external path boundary preserved');
    Settings.Free;
    Require(Pos('PrivateDir=' + OldDir, Get(OldDir + '/skychart.ini')) > 0, 'original settings unchanged');
    Settings := TMemIniFile.Create(NewDir + '/profile-import.ini');
    Require(Settings.ReadString('profile-import','decision','') = 'imported', 'acceptance recorded');
    Settings.Free;
    Require(not ProfileImportNeeded(OldDir, NewDir), 'accepted import is not offered again');
    Require(ImportPreviousProfile(OldDir, NewDir, False) = pirAlreadyPresent, 'existing product profile not overwritten');
    NewDir := Root + 'declined profile';
    Require(ImportPreviousProfile(OldDir, NewDir, False) = pirDeclined, 'explicit decline recorded');
    Require(not FileExists(NewDir + '/skychart.ini') and not DirectoryExists(NewDir + '/catalog'), 'decline copies no settings or catalogs');
    Require(not ProfileImportNeeded(OldDir, NewDir), 'decline is not offered again');
    Settings := TMemIniFile.Create(NewDir + '/profile-import.ini');
    Require(Settings.ReadString('profile-import','decision','') = 'declined', 'decline decision persisted');
    Settings.Free;
    Require(ImportPreviousProfile(Root + 'missing', Root + 'unused', True) = pirSourceMissing, 'missing upstream profile is explicit');
    Require(not DirectoryExists(Root + 'unused'), 'missing source creates no imported profile');
    Require(fpSymlink(PChar(OtherDir), PChar(OldDir + '/catalog/unsafe-link')) = 0, 'malicious link fixture created');
    Reject(OldDir, Root + 'unsafe profile', 'source symlink rejected');
    Require(DeleteFile(OldDir + '/catalog/unsafe-link'), 'link fixture removed');
    Reject(OldDir, OldDir + '/recursive target', 'nested destination rejected');
    Require(Get(OldDir + '/catalog/custom/observations.dat') = 'private data'#0'bytes', 'original catalog survives rejected imports');
    WriteLn('PASS: ', Checks, ' profile import vectors');
  except on E: Exception do begin WriteLn(StdErr, 'FAILED: ', E.Message); Halt(1); end; end;
end.
