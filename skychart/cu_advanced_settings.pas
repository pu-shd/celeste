// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_advanced_settings;

{ The Advanced pane of the macOS Settings window, and the screen-resolution
  choice on its Appearance pane. These replace the SQLite database, Check,
  Personal data and Screen resolution boxes of Setup > General on macOS.

  The main form owns the values (cfgm.db, cfgm.persdir, cfgm.ScreenScaling)
  and assigns the handlers below; the Swift window reaches them through
  TSparkleSettingsTarget. The checks here run before a handler is called, so
  a file that is not an SQLite database, or a folder Celeste cannot write to,
  never reaches the configuration. }

{$mode objfpc}{$H+}

interface

type
  TAdvancedText = function: string of object;
  TAdvancedPath = procedure(const Path: string) of object;
  TAdvancedFlag = procedure(Value: Boolean) of object;
  TAdvancedQuery = function: Boolean of object;

  TAdvancedSettingsHandlers = record
    DatabaseFile: TAdvancedText;
    UseDatabaseFile: TAdvancedPath;
    CheckDatabase: TAdvancedText;
    PersonalDataFolder: TAdvancedText;
    UsePersonalDataFolder: TAdvancedPath;
    ScreenScaling: TAdvancedQuery;
    SetScreenScaling: TAdvancedFlag;
  end;

resourcestring
  rsNotSQLiteDatabase = 'The file is not an SQLite database.';
  rsDatabaseFileMissing = 'The file does not exist.';
  rsFolderMissing = 'The folder does not exist.';
  rsFolderNotWritable = 'The folder is not writable.';
  rsAdvancedUnavailable = 'This setting is not available.';

var
  AdvancedSettings: TAdvancedSettingsHandlers;

{ True when Path starts with the SQLite 3 file header. }
function IsSQLiteDatabase(const Path: string): Boolean;
{ An empty string when Path can be the personal data folder, else the reason. }
function PersonalDataFolderProblem(const Path: string): string;

function DatabaseFile: string;
{ Switches to the database at Path. Returns an empty string, or the reason
  the file was refused. }
function UseDatabaseFile(const Path: string): string;
function CheckDatabase: string;
function PersonalDataFolder: string;
{ Saves the folder and restarts Celeste. Returns an empty string, or the
  reason the folder was refused. }
function UsePersonalDataFolder(const Path: string): string;
function ScreenScaling: Boolean;
{ Saves the choice and restarts Celeste when it changes. }
procedure SetScreenScaling(Value: Boolean);
procedure ClearAdvancedSettings;

implementation

uses Classes, SysUtils;

const
  SQLiteHeader = 'SQLite format 3'#0;

function IsSQLiteDatabase(const Path: string): Boolean;
var
  Stream: TFileStream;
  Header: string;
begin
  Result := False;
  if (Path = '') or not FileExists(Path) then Exit;
  try
    Stream := TFileStream.Create(Path, fmOpenRead or fmShareDenyNone);
    try
      SetLength(Header, Length(SQLiteHeader));
      if Stream.Read(Header[1], Length(Header)) <> Length(Header) then Exit;
      Result := Header = SQLiteHeader;
    finally
      Stream.Free;
    end;
  except
    Result := False;
  end;
end;

function PersonalDataFolderProblem(const Path: string): string;
var
  Probe: string;
  Handle: THandle;
begin
  if (Path = '') or not DirectoryExists(Path) then Exit(rsFolderMissing);
  // Celeste halts at launch when it cannot write here, so refuse it now.
  Probe := IncludeTrailingPathDelimiter(Path) + '.celeste-write-test';
  Handle := FileCreate(Probe);
  if Handle = THandle(-1) then Exit(rsFolderNotWritable);
  FileClose(Handle);
  DeleteFile(Probe);
  Result := '';
end;

function DatabaseFile: string;
begin
  if Assigned(AdvancedSettings.DatabaseFile) then
    Result := AdvancedSettings.DatabaseFile()
  else
    Result := '';
end;

function UseDatabaseFile(const Path: string): string;
begin
  if not FileExists(Path) then Exit(rsDatabaseFileMissing);
  if not IsSQLiteDatabase(Path) then Exit(rsNotSQLiteDatabase);
  if not Assigned(AdvancedSettings.UseDatabaseFile) then Exit(rsAdvancedUnavailable);
  if Path <> DatabaseFile then AdvancedSettings.UseDatabaseFile(Path);
  Result := '';
end;

function CheckDatabase: string;
begin
  if Assigned(AdvancedSettings.CheckDatabase) then
    Result := AdvancedSettings.CheckDatabase()
  else
    Result := rsAdvancedUnavailable;
end;

function PersonalDataFolder: string;
begin
  if Assigned(AdvancedSettings.PersonalDataFolder) then
    Result := AdvancedSettings.PersonalDataFolder()
  else
    Result := '';
end;

function UsePersonalDataFolder(const Path: string): string;
var
  Folder: string;
begin
  Folder := ExcludeTrailingPathDelimiter(Path);
  Result := PersonalDataFolderProblem(Folder);
  if Result <> '' then Exit;
  if not Assigned(AdvancedSettings.UsePersonalDataFolder) then Exit(rsAdvancedUnavailable);
  if Folder <> ExcludeTrailingPathDelimiter(PersonalDataFolder) then
    AdvancedSettings.UsePersonalDataFolder(Folder);
end;

function ScreenScaling: Boolean;
begin
  Result := Assigned(AdvancedSettings.ScreenScaling) and AdvancedSettings.ScreenScaling();
end;

procedure SetScreenScaling(Value: Boolean);
begin
  if Assigned(AdvancedSettings.SetScreenScaling) and (Value <> ScreenScaling) then
    AdvancedSettings.SetScreenScaling(Value);
end;

procedure ClearAdvancedSettings;
begin
  AdvancedSettings := Default(TAdvancedSettingsHandlers);
end;

end.
