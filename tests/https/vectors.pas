// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program https_vectors;
{$mode objfpc}{$H+}
uses cthreads, Classes, SysUtils, Dynlibs, fpjson, jsonparser, httpsend,
  ssl_openssl3, ssl_openssl3_lib, cu_filehash;
type TVersion = function(Kind: LongInt): PAnsiChar; cdecl;
var Input: TFileStream; Expected: TJSONObject; Client: THTTPSend;
    Version: TVersion; VersionText, URL, Digest, OutputFile: string;
    Attempt, Checks: Integer; Downloaded: Boolean;
procedure Require(Condition: Boolean; const MessageText: string);
begin
  Inc(Checks);
  if not Condition then raise Exception.Create(MessageText);
end;
begin
  Checks:=0;
  try
    Require(ParamCount=2,'expected fixture and output path are required');
    Input:=TFileStream.Create(ParamStr(1),fmOpenRead or fmShareDenyWrite);
    try Expected:=TJSONObject(GetJSON(Input)); finally Input.Free; end;
    try
      URL:=Expected.Get('url',''); Digest:=Expected.Get('sha256','');
      Require(Pos('https://',URL)=1,'pinned HTTPS URL is required');
      Require(Length(Digest)=64,'pinned SHA256 is required');
      Require(InitSSLInterface,'OpenSSL interface did not initialize');
      Pointer(Version):=GetProcedureAddress(SSLUtilHandle,'OpenSSL_version');
      Require(Assigned(Version),'OpenSSL version API is absent');
      VersionText:=StrPas(Version(0));
      Require(Pos('OpenSSL '+Expected.Get('version','')+' ',VersionText)=1,
        'wrong OpenSSL runtime version: '+VersionText);
      Writeln('PASS: runtime ',VersionText);
      Client:=THTTPSend.Create;
      try
        Client.UserAgent:='catoastro build validation';
        Client.Timeout:=15000;
        Downloaded:=False;
        for Attempt:=1 to 3 do begin
          if Client.HTTPMethod('GET',URL) and (Client.ResultCode=200) then begin
            Downloaded:=True; Break;
          end;
          Writeln('HTTPS attempt ',Attempt,' HTTP status ',Client.ResultCode);
          if Attempt<3 then Sleep(250);
        end;
        Require(Downloaded,'HTTPS download failed after bounded attempts');
        Require(Client.Document.Size=Expected.Get('bytes',Int64(-1)),
          'HTTPS payload size mismatch');
        OutputFile:=ParamStr(2);
        Client.Document.SaveToFile(OutputFile);
        Require(FileSHA256(OutputFile)=Digest,'HTTPS payload SHA256 mismatch');
      finally Client.Free; end;
    finally Expected.Free; end;
    Writeln('PASS: source-built OpenSSL HTTPS download checks=',Checks,' failures=0');
  except on Error: Exception do begin
    Writeln('FAILED: HTTPS checks=',Checks,' ',Error.Message); Halt(1);
  end; end;
end.
