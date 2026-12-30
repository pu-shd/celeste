// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program DataUpdateVectors;

{ The window-free parts of the Update menu's downloads (cu_data_updates).
  The macOS progress window shows the downloader's progress text, which
  reads "Read MB: 3.2 of 10.5 (30.48%), 1.2 MB/s, remaining time 00:05";
  these checks pin the plain wording and share shown instead, and that
  element files downloaded in parts join as upstream joins them. }

{$mode objfpc}{$H+}
uses Classes, SysUtils, zstream, cu_data_updates;

var Root, Text: string;
    Percent: Double;
    Checks: integer = 0;
    List, Urls: TStringList;
    Archive: TGZFileStream;

procedure Require(Value: boolean; const Description: string);
begin
  Inc(Checks);
  if not Value then
  begin
    WriteLn('FAILED: ', Description);
    Halt(1);
  end;
end;

procedure WriteText(const Path, Content: string);
var Stream: TFileStream;
begin
  Stream := TFileStream.Create(Path, fmCreate);
  try
    if Content <> '' then
      Stream.WriteBuffer(Content[1], Length(Content));
  finally
    Stream.Free;
  end;
end;

function ReadText(const Path: string): string;
var Stream: TFileStream;
begin
  Stream := TFileStream.Create(Path, fmOpenRead);
  try
    SetLength(Result, Stream.Size);
    if Stream.Size > 0 then
      Stream.ReadBuffer(Result[1], Stream.Size);
  finally
    Stream.Free;
  end;
end;

begin
  Require(ParamCount = 1, 'fixture directory supplied');
  Root := IncludeTrailingPathDelimiter(ExpandFileName(ParamStr(1)));
  Require(not DirectoryExists(Root), 'fresh fixture directory');
  Require(ForceDirectories(Root), 'fixture directory created');

  Text := FriendlyProgress('Read MB: 3.2 of 10.5 (30.48%), 1.2 MB/s, remaining time 00:05', Percent);
  Require(Text = '3.2 of 10.5 MB, 1.2 MB/s', 'a download in MB is said plainly: ' + Text);
  Require(Abs(Percent - 30.48) < 0.001, 'its share is read');
  Text := FriendlyProgress('Read KB: 12.5 of 80.0 (15,63%)', Percent);
  Require(Text = '12.5 of 80.0 KB', 'a share without speed: ' + Text);
  Require(Abs(Percent - 15.63) < 0.001, 'a comma decimal share is read');
  Text := FriendlyProgress('Read Bytes: 512, 300 Bytes/s', Percent);
  Require(Text = '512 bytes, 300 Bytes/s', 'a size the server didn''t give: ' + Text);
  Require(Percent < 0, 'no share without a size');
  Require(FriendlyProgress('Resolving www.ap-i.net', Percent) = 'Connecting to www.ap-i.net…',
    'resolving is connecting');
  Require(FriendlyProgress('Request sent, waiting response', Percent) = 'Waiting for the server…',
    'waiting for the server');
  Require(FriendlyProgress('Redirect to: https://x', Percent) = 'Following a redirect…',
    'a redirect');
  Require(FriendlyProgress('Something else', Percent) = 'Something else', 'other text stays');

  List := TStringList.Create;
  Urls := TStringList.Create;
  try
    List.Add('https://a/one.txt');
    List.Add('');
    List.Add('*https://b/off.txt');
    List.Add('  https://c/two.gz  ');
    UsableUrls(List, Urls);
    Require(Urls.Count = 2, 'blank and turned-off URLs are left out');
    Require(Urls[1] = 'https://c/two.gz', 'URLs are trimmed');
  finally
    List.Free;
    Urls.Free;
  end;

  WriteText(Root + 'first.dat', 'line one');
  WriteText(Root + 'second.dat', 'line two' + LineEnding);
  AppendFile(Root + 'second.dat', Root + 'first.dat');
  Require(ReadText(Root + 'first.dat') = 'line one' + #10 + 'line two' + LineEnding,
    'appended lines stay apart');
  AppendFile(Root + 'second.dat', Root + 'first.dat');
  Require(ReadText(Root + 'first.dat') = 'line one' + #10 + 'line two' + LineEnding +
    'line two' + LineEnding, 'a file ending its line gets no blank line');

  Archive := TGZFileStream.Create(Root + 'packed.gz', gzopenwrite);
  try
    Text := 'packed elements' + LineEnding;
    Archive.Write(Text[1], Length(Text));
  finally
    Archive.Free;
  end;
  GunzipFile(Root + 'packed.gz', Root + 'unpacked.dat');
  Require(ReadText(Root + 'unpacked.dat') = 'packed elements' + LineEnding, 'gzip unpacks');

  // ap-i.net's host can answer with a browser security check (a captcha
  // page) in place of the file. It must not be taken for data.
  WriteText(Root + 'check.html', '<!DOCTYPE html><html><head><title>Test de s' + #$C3#$A9 +
    'curit' + #$C3#$A9 + ' / Security check...</title></head><body>captcha</body></html>');
  Require(IsSecurityCheckPage(Root + 'check.html'), 'the security check page is recognised');
  WriteText(Root + 'check2.html', '<html><body><div id="captcha-challenge"></div></body></html>');
  Require(IsSecurityCheckPage(Root + 'check2.html'), 'a captcha page is recognised');
  Require(not IsSecurityCheckPage(Root + 'unpacked.dat'), 'data is not a security check');
  WriteText(Root + 'notes.txt', 'Security check of the captcha field, no page');
  Require(not IsSecurityCheckPage(Root + 'notes.txt'), 'only a web page is a security check');
  Require(not IsSecurityCheckPage(Root + 'missing.html'), 'a missing file is no check');
  Require(IsGzipFile(Root + 'packed.gz'), 'a gzip file is known');
  Require(not IsGzipFile(Root + 'unpacked.dat'), 'plain text is not gzip');
  WriteText(Root + 'packed.zip', 'PK'#3#4'rest');
  Require(IsZipFile(Root + 'packed.zip'), 'a zip file is known');
  Require(not IsZipFile(Root + 'packed.gz'), 'gzip is not zip');
  Require(DownloadedName('https://www.ap-i.net/pub/skychart/deltat.txt') = 'deltat.txt',
    'the file name a browser saves');
  Require(DownloadedName('https://x/a/MPCORB.DAT.gz?x=1') = 'MPCORB.DAT.gz',
    'a query is not part of the name');

  WriteLn('PASS: ', Checks, ' data update checks');
end.
