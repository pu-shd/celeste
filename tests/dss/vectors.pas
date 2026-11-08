// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program dss_vectors;
{$mode objfpc}{$H+}
uses cthreads, Interfaces, Forms, Classes, SysUtils, Math, gzio, blcksock,
  fixture_http, u_constant, pu_getdss;
var Checks: Integer = 0;
procedure Require(OK: Boolean; const LabelText: string);
begin
  if not OK then begin WriteLn(StdErr, 'FAILED: DSS ', LabelText); Halt(1); end;
  Inc(Checks);
end;
function FixtureBytes: string;
var Header: string; Index: Integer;
  procedure Card(const Text: string);
  begin Header := Header + Text + StringOfChar(' ', 80 - Length(Text)); end;
begin
  // Newly authored 4x4, eight-bit primary image; no survey pixels are copied.
  // FITS 4.0 sections 3.3/4.4.1 define cards, mandatory order and block padding.
  Header := '';
  Card('SIMPLE  =                    T');
  Card('BITPIX  =                    8');
  Card('NAXIS   =                    2');
  Card('NAXIS1  =                    4');
  Card('NAXIS2  =                    4');
  Card('END');
  Result := Header + StringOfChar(' ', 2880 - Length(Header));
  for Index := 0 to 15 do Result := Result + Chr(Index);
  Result := Result + StringOfChar(#0, 2880 - 16);
end;
var
  Form: Tf_getdss;
  Config: TConf_Main;
  Server: TFixtureServer;
  Original, Downloaded: TStringStream;
  Body, Root, Filename: string;
  Compressed: Pointer;
  Mode: Integer;
  Accepted: Boolean;
begin
  Require(ParamCount = 1, 'cache directory required');
  Root := IncludeTrailingPathDelimiter(ExpandFileName(ParamStr(1)));
  ForceDirectories(Root);
  AppDir := GetCurrentDir;
  TempDir := Root;
  Application.Initialize;
  Body := FixtureBytes;
  Require(Length(Body) = 5760, 'synthetic FITS has two complete blocks');
  Original := TStringStream.Create(Body);
  Downloaded := TStringStream.Create('');
  Config := TConf_Main.Create;
  Form := Tf_getdss.Create(nil);
  try
    Require(SSLImplementation <> TSSLNone, 'download transport registered before GUI calls');
    Form.DownloadDialog1.Timeout := 10000;
    Form.cmain := Config;
    Config.ConfirmDownload := False;
    Config.HttpProxy := False;
    Config.SocksProxy := False;
    Require(Form.FindComponent('ListBox1') = nil, 'no retired plate picker');
    Require(Form.FindComponent('Memo1') <> nil, 'online HTML status view remains');
    Form.cfgdss.OnlineDSSid := 1;
    for Mode := 0 to 1 do begin
      Filename := Root + 'response-' + IntToStr(Mode);
      if Mode = 0 then Original.SaveToFile(Filename)
      else begin
        Compressed := gzopen(PChar(Filename), PChar('wb'));
        Require(Compressed <> nil, 'compressed fixture opened');
        Require(gzwrite(Compressed, @Body[1], Length(Body)) = Length(Body), 'compressed fixture written');
        Require(gzclose(Compressed) = 0, 'compressed fixture closed');
      end;
      Server := TFixtureServer.Create(Filename);
      try
        Server.Start;
        Form.cfgdss.DSSurl[1, 1] := 'http://127.0.0.1:' + IntToStr(Server.Port) +
          '/dss?ra=$RAF&dec=$DEF&x=$PIXX&y=$PIXY';
        Form.cfgdss.dssfile := Root + 'download-' + IntToStr(Mode) + '.fits';
        // Existing profiles choosing CD-ROM must still download online after removal.
        Form.cfgdss.OnlineDSS := Mode = 0;
        Accepted := Form.GetDss(12.5 * Pi / 180, -3.25 * Pi / 180, Pi / 180, 2, 400);
        Server.WaitFor;
        Require(Server.ErrorText = '', 'fixture HTTP exchange: ' + Server.ErrorText);
        Require(Accepted, 'actual FITS download mode ' + IntToStr(Mode) +
          ': ' + Form.DownloadDialog1.ResponseText + ' request=' + Server.Request);
        Require(Server.Requests = 2, 'HEAD and GET both delivered');
        Require(Pos('HEAD /dss?ra=12.50000&dec=-3.25000&x=400&y=200 HTTP/', Server.HeadRequest) = 1,
          'size preflight uses the same URL');
        Require(Pos('GET /dss?ra=12.50000&dec=-3.25000&x=400&y=200 HTTP/', Server.Request) = 1,
          'coordinate and pixel substitutions');
        Downloaded.Clear;
        Downloaded.LoadFromFile(Form.cfgdss.dssfile);
        Require(Downloaded.DataString = Body, 'downloaded/decompressed bytes match exactly');
      finally Server.Free; end;
    end;
    WriteLn('CATOASTRO_DSS_TEST {"result":"pass","checks":', Checks,
      ',"fits_modes":2,"transport":"loopback-http","caller":"Tf_getdss.GetDss"}');
  finally Form.Free; Config.Free; Downloaded.Free; Original.Free; end;
end.
