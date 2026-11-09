{ Modified by catoastro contributors, 2026. }
// SPDX-License-Identifier: GPL-2.0-or-later
unit pu_getdss;

{$MODE Delphi}{$H+}

{
Copyright (C) 2005 Patrick Chevalley

http://www.ap-i.net
pch@ap-i.net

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
{
 Online DSS and sky-survey image download.
}

interface

uses
  u_help, u_translation, UScaleDPI, gzio,
  u_constant, u_util, Math, LazUTF8, cu_htmlview,
  LCLIntf, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, Buttons, LResources, downloaddialog, LazHelpHTML_fix;

type

  { Tf_getdss }

  Tf_getdss = class(TForm)
    DownloadDialog1: TDownloadDialog;
    Memo1: TCatoHTMLView;
    Label1: TLabel;
    BitBtn2: TBitBtn;
    procedure BitBtn2Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
  public
    { Public declarations }
    cfgdss: Tconf_dss;
    cmain: TConf_Main;
    function GetDss(ra, de, fov, ratio: double; imgx: integer): boolean;
    procedure SetLang;
  end;

var
  f_getdss: Tf_getdss;

implementation

{$R *.lfm}

procedure Tf_getdss.SetLang;
begin
  Caption := rsOnlineDSS;
  BitBtn2.Caption := rsCancel;
  SetHelp(self, hlpCfgPict);
  DownloadDialog1.msgDownloadFile := rsDownloadFile;
  DownloadDialog1.msgCopyfrom := rsCopyFrom;
  DownloadDialog1.msgtofile := rsToFile;
  DownloadDialog1.msgDownloadBtn := rsDownload;
  DownloadDialog1.msgCancelBtn := rsCancel;
end;

procedure Tf_getdss.FormCreate(Sender: TObject);
begin
  ScaleDPI(Self);
  DownloadDialog1.ScaleDpi:=UScaleDPI.scale;
  SetLang;
  cfgdss := Tconf_dss.Create;
  cfgdss.OnlineDSS := True;
end;

procedure Tf_getdss.BitBtn2Click(Sender: TObject);
begin
  if memo1.Visible then
    Close;
end;

procedure Tf_getdss.FormDestroy(Sender: TObject);
begin
  cfgdss.Free;
end;

function Tf_getdss.GetDss(ra, de, fov, ratio: double; imgx: integer): boolean;
var
  errtxt: TMemoryStream;
  gzbuf: array[0..4095] of char;
  n, l, imgy: integer;
  wi, he, fovx, fovy: double;
  buf, dd, mm, ss, gzfn: string;
  firstrec: boolean;
  gzf: pointer;
  fitsfile: file;
begin
  Memo1.Visible := False;
  Hide;
  Application.ProcessMessages;
  Result := False;
  if cmain.HttpProxy then
  begin
    DownloadDialog1.SocksProxy := '';
    DownloadDialog1.SocksType := '';
    DownloadDialog1.HttpProxy := cmain.ProxyHost;
    DownloadDialog1.HttpProxyPort := cmain.ProxyPort;
    DownloadDialog1.HttpProxyUser := cmain.ProxyUser;
    DownloadDialog1.HttpProxyPass := cmain.ProxyPass;
  end
  else if cmain.SocksProxy then
  begin
    DownloadDialog1.HttpProxy := '';
    DownloadDialog1.SocksType := cmain.SocksType;
    DownloadDialog1.SocksProxy := cmain.ProxyHost;
    DownloadDialog1.HttpProxyPort := cmain.ProxyPort;
    DownloadDialog1.HttpProxyUser := cmain.ProxyUser;
    DownloadDialog1.HttpProxyPass := cmain.ProxyPass;
  end
  else
  begin
    DownloadDialog1.SocksProxy := '';
    DownloadDialog1.SocksType := '';
    DownloadDialog1.HttpProxy := '';
    DownloadDialog1.HttpProxyPort := '';
    DownloadDialog1.HttpProxyUser := '';
    DownloadDialog1.HttpProxyPass := '';
  end;
  DownloadDialog1.FtpUserName := 'anonymous';
  DownloadDialog1.FtpPassword := cmain.AnonPass;
  DownloadDialog1.FtpFwPassive := cmain.FtpPassive;
  DownloadDialog1.ConfirmDownload := cmain.ConfirmDownload;
  buf := cfgdss.DSSurl[cfgdss.OnlineDSSid, 1];
  wi := fov * rad2deg * 60;
  he := wi / ratio;
  fovx := rad2deg * fov;
  fovy := fovx / ratio;
  imgy := round(imgx / ratio);
  buf := StringReplace(buf, '$XSZ', formatfloat(f1s, wi), [rfReplaceAll]);
  buf := StringReplace(buf, '$YSZ', formatfloat(f1s, he), [rfReplaceAll]);
  ArToStr2(rad2deg * ra / 15, dd, mm, ss);
  buf := StringReplace(buf, '$RAH', dd, [rfReplaceAll]);
  buf := StringReplace(buf, '$RAM', mm, [rfReplaceAll]);
  buf := StringReplace(buf, '$RAS', ss, [rfReplaceAll]);
  DeToStr2(rad2deg * de, dd, mm, ss);
  buf := StringReplace(buf, '$DED', dd, [rfReplaceAll]);
  buf := StringReplace(buf, '$DEM', mm, [rfReplaceAll]);
  buf := StringReplace(buf, '$DES', ss, [rfReplaceAll]);
  buf := StringReplace(buf, '$FOVF', formatfloat(f5, rad2deg * fov), [rfReplaceAll]);
  buf := StringReplace(buf, '$FOVX', formatfloat(f5, fovx), [rfReplaceAll]);
  buf := StringReplace(buf, '$FOVY', formatfloat(f5, fovy), [rfReplaceAll]);
  buf := StringReplace(buf, '$RAF', formatfloat(f5, rad2deg * ra), [rfReplaceAll]);
  buf := StringReplace(buf, '$DEF', formatfloat(f5, rad2deg * de), [rfReplaceAll]);
  buf := StringReplace(buf, '$PIXX', IntToStr(imgx), [rfReplaceAll]);
  buf := StringReplace(buf, '$PIXY', IntToStr(imgy), [rfReplaceAll]);
  DownloadDialog1.URL := buf;
  gzfn := ExpandFileName(cfgdss.dssfile + '.gz');
  DownloadDialog1.SaveToFile := gzfn;
  if DownloadDialog1.Execute then
  begin
    try
 {$ifdef mswindows}
      gzfn := UTF8ToWinCP(gzfn);
 {$endif}
      gzf := gzopen(PChar(gzfn), PChar('rb'));
      Filemode := 2;
      assignfile(fitsfile, ExpandFileName(cfgdss.dssfile));
      rewrite(fitsfile, 1);
      firstrec := True;
      repeat
        l := gzread(gzf, @gzbuf, length(gzbuf));
        if l>0 then begin
          blockwrite(fitsfile, gzbuf, l, n);
          if firstrec then
          begin
            firstrec := False;
            if copy(gzbuf, 1, 6) = 'SIMPLE' then
              Result := True;
          end;
        end
        else begin
          break;
        end;
      until gzeof(gzf);
    finally
      gzclose(gzf);
      CloseFile(fitsfile);
    end;
  end
  else
  begin
    Filemode := 2;
    try
      assignfile(fitsfile, ExpandFileName(cfgdss.dssfile));
      rewrite(fitsfile, 1);
      buf := html_h + DownloadDialog1.ResponseText;
      if pos('Timeout', DownloadDialog1.ResponseText) > 0 then
        buf := buf + html_p + rsRequestTimeo + htms_p
      else
        buf := buf + html_p + rsPleaseCheckY + htms_p;
      buf := buf + htms_h;
      gzbuf := buf;
      blockwrite(fitsfile, gzbuf, length(buf), n);
    finally
      CloseFile(fitsfile);
    end;
  end;
  if (DownloadDialog1.ResponseText <> '') and (not Result) then
  begin
    Caption := rsError2;
    Label1.Caption := DownloadDialog1.ResponseText;
    RenameFile(ExpandFileName(cfgdss.dssfile), ExpandFileName(cfgdss.dssfile) + '.txt');
    Memo1.Visible:=true;
    errtxt:=TMemoryStream.Create;
    errtxt.LoadFromFile((ExpandFileName(cfgdss.dssfile) + '.txt'));
    Memo1.SetHtmlFromStream(errtxt);
    errtxt.Free;
    Show;
  end;
end;

end.
