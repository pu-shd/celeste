// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_diagnostics;

{ A small always-on log and a plain-text report for support on macOS.

  The upstream trace file only records when verbose mode is on, so a
  failure on a user's Mac left nothing behind but the words in an alert.
  Celeste now appends one line per notable event (each launch, each catalog
  install, each error) to diagnostics.log in the profile folder, keeps the
  file small, and builds a report the user can paste into an email.

  The report holds the Celeste and macOS versions, the problem, and the
  recent log. It never reads the settings file, so the observatory location
  and other settings stay out of it, and the home folder is written as ~.
  Exception frames are given as unslid image addresses, so they can be
  symbolized against the matching release build with atos. }

{$mode objfpc}{$H+}

interface

uses Classes, SysUtils;

const
  DiagnosticsLogName = 'diagnostics.log';
  DiagnosticsReportEvents = 60;

var
  // The log is moved aside to diagnostics.log.1 when it grows past this.
  DiagnosticsLogLimit: Int64 = 256 * 1024;

procedure DiagnosticsInit(const ProfileDir, HomeDir: string);
function DiagnosticsLogPath: string;
function RedactPaths(const Text: string): string;
procedure LogDiagnostic(const Context, Detail: string);
function RecentDiagnostics(Count: integer): string;
var Lines: TStringList;
    First, I: integer;
begin
  Result := '';
  if (LogPath = '') or not FileExists(LogPath) then Exit;
  Lines := TStringList.Create;
  try
    EnterCriticalSection(LogLock);
    try
      try
        Lines.LoadFromFile(LogPath);
      except
        Lines.Clear;
      end;
    finally
      LeaveCriticalSection(LogLock);
    end;
    First := Lines.Count - Count;
    if First < 0 then First := 0;
    for I := First to Lines.Count - 1 do
      Result := Result + Lines[I] + LineEnding;
  finally
    Lines.Free;
  end;
end;

function ExceptionDetail(E: Exception): string;
function MacOSVersion: string;
function DiagnosticReport(const Problem, Detail: string): string;

implementation

uses cu_branding;

const
  MaxFrames = 24;

var
  LogPath: string = '';
  Home: string = '';
  LogLock: TRTLCriticalSection;

{$ifdef darwin}
function _dyld_get_image_vmaddr_slide(ImageIndex: LongWord): PtrInt; cdecl; external;
{$endif}

function ImageSlide: PtrUInt;
begin
  {$ifdef darwin}
  Result := PtrUInt(_dyld_get_image_vmaddr_slide(0));
  {$else}
  Result := 0;
  {$endif}
end;

function FrameText(Address: CodePointer): string;
begin
  Result := '$' + IntToHex(PtrUInt(Address) - ImageSlide, SizeOf(PtrUInt) * 2);
end;

procedure DiagnosticsInit(const ProfileDir, HomeDir: string);
begin
  if ProfileDir = '' then
    LogPath := ''
  else
    LogPath := IncludeTrailingPathDelimiter(ProfileDir) + DiagnosticsLogName;
  Home := ExcludeTrailingPathDelimiter(HomeDir);
  LogDiagnostic('Started', ProductName + ' ' + ProductVersion + ' on macOS ' + MacOSVersion);
end;

function DiagnosticsLogPath: string;
begin
  Result := LogPath;
end;

function RedactPaths(const Text: string): string;
begin
  Result := Text;
  if Length(Home) > 1 then
    Result := StringReplace(Result, Home + '/', '~/', [rfReplaceAll]);
end;

function OneEntry(const Context, Detail: string): string;
var Lines: TStringList;
    I: integer;
begin
  Lines := TStringList.Create;
  try
    Lines.Text := RedactPaths(Detail);
    Result := FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + '  ' + Context;
    if Lines.Count > 0 then
      Result := Result + ': ' + Lines[0];
    // Continuation lines are indented so each entry starts at the margin.
    for I := 1 to Lines.Count - 1 do
      Result := Result + LineEnding + '    ' + Lines[I];
  finally
    Lines.Free;
  end;
end;

function FileBytes(const Path: string): Int64;
var Info: TSearchRec;
begin
  Result := 0;
  if FindFirst(Path, faAnyFile, Info) = 0 then
  begin
    Result := Info.Size;
    FindClose(Info);
  end;
end;

procedure LogDiagnostic(const Context, Detail: string);
var F: TextFile;
    Entry: string;
begin
  if LogPath = '' then Exit;
  Entry := OneEntry(Context, Detail);
  EnterCriticalSection(LogLock);
  try
    try
      if FileExists(LogPath) and (FileBytes(LogPath) > DiagnosticsLogLimit) then
      begin
        DeleteFile(LogPath + '.1');
        RenameFile(LogPath, LogPath + '.1');
      end;
      AssignFile(F, LogPath);
      if FileExists(LogPath) then Append(F) else Rewrite(F);
      try
        WriteLn(F, Entry);
      finally
        CloseFile(F);
      end;
    except
      // A log that cannot be written must never become a second error.
    end;
  finally
    LeaveCriticalSection(LogLock);
  end;
end;

function RecentDiagnostics(Count: integer): string;
var Lines: TStringList;
    First, I: integer;
begin
  Result := '';
  if (LogPath = '') or not FileExists(LogPath) then Exit;
  Lines := TStringList.Create;
  try
    EnterCriticalSection(LogLock);
    try
      try
        Lines.LoadFromFile(LogPath);
      except
        Lines.Clear;
      end;
    finally
      LeaveCriticalSection(LogLock);
    end;
    First := Lines.Count - Count;
    if First < 0 then First := 0;
    for I := First to Lines.Count - 1 do
      Result := Result + Lines[I] + LineEnding;
  finally
    Lines.Free;
  end;
end;

var Lines: TStringList;
    First, I: integer;
begin
  Result := '';
  if (LogPath = '') or not FileExists(LogPath) then Exit;
  Lines := TStringList.Create;
  EnterCriticalSection(LogLock);
  try
    try
      Lines.LoadFromFile(LogPath);
    except
      Exit;
    end;
  finally
    LeaveCriticalSection(LogLock);
    if Result <> '' then Lines.Free;
  end;
  try
    First := Lines.Count - Count;
    if First < 0 then First := 0;
    for I := First to Lines.Count - 1 do
      Result := Result + Lines[I] + LineEnding;
  finally
    Lines.Free;
  end;
end;

function ExceptionDetail(E: Exception): string;
var Frames: PCodePointer;
    I: integer;
begin
  if E = nil then Exit('Unknown error');
  Result := E.ClassName + ': ' + E.Message;
  if ExceptAddr <> nil then
    Result := Result + LineEnding + 'At ' + FrameText(ExceptAddr);
  Frames := ExceptFrames;
  for I := 0 to ExceptFrameCount - 1 do
  begin
    if I >= MaxFrames then Break;
    Result := Result + LineEnding + 'From ' + FrameText(Frames[I]);
  end;
end;

function PlistString(const Text, Key: string): string;
var P, Q: integer;
begin
  Result := '';
  P := Pos('<key>' + Key + '</key>', Text);
  if P = 0 then Exit;
  P := Pos('<string>', Copy(Text, P, MaxInt)) + P - 1;
  Q := Pos('</string>', Copy(Text, P, MaxInt)) + P - 1;
  if (P > 0) and (Q > P) then
    Result := Copy(Text, P + Length('<string>'), Q - P - Length('<string>'));
end;

function MacOSVersion: string;
var Plist: TStringList;
    Build: string;
begin
  Result := 'unknown';
  Plist := TStringList.Create;
  try
    try
      Plist.LoadFromFile('/System/Library/CoreServices/SystemVersion.plist');
      Result := PlistString(Plist.Text, 'ProductVersion');
      Build := PlistString(Plist.Text, 'ProductBuildVersion');
      if Result = '' then Result := 'unknown'
      else if Build <> '' then Result := Result + ' (' + Build + ')';
    except
      Result := 'unknown';
    end;
  finally
    Plist.Free;
  end;
end;

function DiagnosticReport(const Problem, Detail: string): string;
var Events: string;
begin
  Result := ProductName + ' diagnostic report' + LineEnding +
    ProductName + ' ' + ProductVersion + ' (SkyChart ' + ProductUpstreamVersion + ')' + LineEnding +
    'macOS ' + MacOSVersion + {$ifdef CPUAARCH64}', Apple silicon'{$else}', Intel'{$endif} + LineEnding +
    'Created ' + FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + LineEnding;
  if Problem <> '' then
  begin
    Result := Result + LineEnding + 'Problem: ' + Problem + LineEnding;
    if Detail <> '' then
      Result := Result + 'Details:' + LineEnding + Detail + LineEnding;
  end;
  Events := RecentDiagnostics(DiagnosticsReportEvents);
  if Events = '' then Events := '(no events recorded)' + LineEnding;
  Result := RedactPaths(Result + LineEnding + 'Recent events:' + LineEnding + Events);
end;

initialization
  InitCriticalSection(LogLock);

finalization
  DoneCriticalSection(LogLock);

end.
