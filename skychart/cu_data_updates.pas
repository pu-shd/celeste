unit cu_data_updates;

{
Copyright (C) 2026 Celeste contributors

This program is free software; you can redistribute it and/or
modify it under the terms of the GNU General Public License
as published by the Free Software Foundation; either version 2
of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program; if not, write to the Free Software
Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA.
}

{ The parts of the Update menu's data downloads that need no window: the
  downloader's progress said plainly, and the files put together. The
  progress window and downloads are cu_update_progress. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

{ The downloader's progress text (cu_httpdownload) said plainly, such as
  "3.2 of 10.5 MB, 1.2 MB/s", with the share done in Percent, or -1 when
  the text gives none. Text it doesn't know is returned as it is. }
function FriendlyProgress(const Text: string; out Percent: Double): string;

{ The URLs of a list to download: blank ones and ones turned off with a
  leading * left out. }
procedure UsableUrls(Source, Urls: TStrings);

{ Unpacks the gzip file Source into Target. }
procedure GunzipFile(const Source, Target: string);

{ Adds Source's bytes to the end of Target, on a line of their own. }
procedure AppendFile(const Source, Target: string);

implementation

uses
  zstream;

{ Text up to the first of Stops, or all of it. }
function UpTo(const Text: string; const Stops: array of string): string;
var
  Index, At, First: Integer;
begin
  First := Length(Text) + 1;
  for Index := 0 to High(Stops) do
  begin
    At := Pos(Stops[Index], Text);
    if (At > 0) and (At < First) then
      First := At;
  end;
  Result := Trim(Copy(Text, 1, First - 1));
end;

{ Text after Marker, or '' without it. }
function After(const Text, Marker: string): string;
var
  At: Integer;
begin
  At := Pos(Marker, Text);
  if At = 0 then
    Result := ''
  else
    Result := Copy(Text, At + Length(Marker), MaxInt);
end;

function FriendlyProgress(const Text: string; out Percent: Double): string;
const
  Units: array[0..2] of string = ('Bytes', 'KB', 'MB');
  Names: array[0..2] of string = ('bytes', 'KB', 'MB');
var
  Settings: TFormatSettings;
  UnitIndex: Integer;
  Rest, Total, Speed: string;
begin
  Percent := -1;
  Result := Text;
  Settings := DefaultFormatSettings;
  Settings.DecimalSeparator := '.';
  for UnitIndex := 0 to High(Units) do
    if Pos('Read ' + Units[UnitIndex] + ': ', Text) = 1 then
    begin
      // "3.2 of 10.5 (30.48%), 1.2 MB/s, remaining time 00:05", or parts of it.
      Rest := After(Text, ': ');
      Result := UpTo(Rest, [' of ', ',']);
      Total := UpTo(After(Rest, ' of '), [' (']);
      if Total <> '' then
      begin
        Result := Result + ' of ' + Total;
        Percent := StrToFloatDef(
          StringReplace(UpTo(After(Rest, ' ('), ['%']), ',', '.', []), -1, Settings);
      end;
      Result := Result + ' ' + Names[UnitIndex];
      if Total <> '' then
        Speed := UpTo(After(Rest, '), '), [', remaining'])
      else
        Speed := UpTo(After(Rest, ', '), [', remaining']);
      if Speed <> '' then
        Result := Result + ', ' + Speed;
      Exit;
    end;
  if Pos('Resolving ', Text) = 1 then
    Result := 'Connecting to ' + After(Text, 'Resolving ') + '…'
  else if Pos('Connect ', Text) = 1 then
    Result := 'Connecting to ' + After(Text, 'Connect ') + '…'
  else if Text = 'Request sent, waiting response' then
    Result := 'Waiting for the server…'
  else if Pos('Redirect to: ', Text) = 1 then
    Result := 'Following a redirect…';
end;

procedure UsableUrls(Source, Urls: TStrings);
var
  Index: Integer;
  Url: string;
begin
  Urls.Clear;
  for Index := 0 to Source.Count - 1 do
  begin
    Url := Trim(Source[Index]);
    if (Url <> '') and (Url[1] <> '*') then
      Urls.Add(Url);
  end;
end;

procedure GunzipFile(const Source, Target: string);
var
  Input: TGZFileStream;
  Output: TFileStream;
  Buffer: array[0..65535] of Byte;
  Count: Integer;
begin
  Input := TGZFileStream.Create(Source, gzopenread);
  try
    Output := TFileStream.Create(Target, fmCreate);
    try
      repeat
        Count := Input.Read(Buffer, SizeOf(Buffer));
        if Count > 0 then
          Output.WriteBuffer(Buffer, Count);
      until Count <= 0;
    finally
      Output.Free;
    end;
  finally
    Input.Free;
  end;
end;

procedure AppendFile(const Source, Target: string);
var
  Input, Output: TFileStream;
begin
  Input := TFileStream.Create(Source, fmOpenRead or fmShareDenyWrite);
  try
    Output := TFileStream.Create(Target, fmOpenReadWrite);
    try
      // As upstream copies line by line: the files' lines stay apart.
      if Output.Size > 0 then
      begin
        Output.Seek(-1, soEnd);
        if Output.ReadByte <> 10 then
          Output.WriteByte(10);
      end;
      Output.Seek(0, soEnd);
      Output.CopyFrom(Input, 0);
    finally
      Output.Free;
    end;
  finally
    Input.Free;
  end;
end;

end.
