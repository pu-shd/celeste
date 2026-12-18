{ Modified by catoastro contributors, 2026. }
// SPDX-License-Identifier: GPL-2.0-or-later
unit pu_detail;

{$MODE Delphi}{$H+}

{
Copyright (C) 2002 Patrick Chevalley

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

You should have received a EditCopy of the GNU General Public License
along with this program; if not, write to the Free Software
Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA.
}
{
 Detail display form
}

interface

uses
  u_help, u_translation, u_util, u_constant, pu_info, Clipbrd, UScaleDPI, synacode,
  LCLIntf, SysUtils, Classes, Graphics, Controls, Forms, LazUTF8, LazFileUtils, cu_htmlview,
  Dialogs, StdCtrls, ComCtrls, ExtCtrls, Menus, StdActns, ActnList, LResources,
  Buttons, LazHelpHTML_fix, types;

type
  Tstr1func = procedure(txt: string) of object;

  { Tf_detail }

  Tf_detail = class(TForm)
    Button4: TButton;
    EditCopy: TAction;
    HtmlView: TCatoHTMLView;
    Memo1: TMemo;
    PageControl1: TPageControl;
    SelectAll: TAction;
    Panel1: TPanel;
    Button1: TButton;
    ActionList1: TActionList;
    PopupMenu1: TPopupMenu;
    SelectAll1: TMenuItem;
    Copy1: TMenuItem;
    Button2: TButton;
    Button3: TButton;
    TabSheet1: TTabSheet;
    TabSheet2: TTabSheet;
    Timer1: TTimer;
    procedure Button1Click(Sender: TObject);
    procedure Button2Click(Sender: TObject);
    procedure Button3Click(Sender: TObject);
    procedure Button4Click(Sender: TObject);
    procedure EditCopyExecute(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure FormShow(Sender: TObject);
    procedure HTMLLink(Sender: TObject; const HRef: string);
    procedure SelectAllExecute(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
    { Private declarations }
    LockText: boolean;
    FCenter: Tstr1func;
    FNeighbor, FVarNeighbor: Tstr1func;
    FHTMLText: string;
    FTextOnly: boolean;
    FSameposition: boolean;
    Fkeydown: TKeyEvent;
    FHtmlFontSize: integer;
    FSetPos: integer;
    procedure SetTextOnly(value: boolean);
    procedure SetHTMLText(const Value: string);
    procedure ShowVarType(t:string);
    function FindVarType(t:string):string;
    function FindVarSubType(t:string):string;
  public
    { Public declarations }
    source_chart: string;
    ra, de: double;
    objname: string;
    InfoUrlNum: integer;
    property Text: string read FHTMLText write SetHTMLText;
    property TextOnly: boolean read FTextOnly write SetTextOnly;
    property HtmlFontSize: integer read FHtmlFontSize write FHtmlFontSize;
    property Sameposition: boolean read FSameposition write FSameposition;
    property OnCenterObj: Tstr1func read FCenter write FCenter;
    property OnNeighborObj: Tstr1func read FNeighbor write FNeighbor;
    property OnVarNeighborObj: Tstr1func read FVarNeighbor write FVarNeighbor;
    property OnKeydown: TKeyEvent read Fkeydown write Fkeydown;
    procedure SetLang;
  end;

var
  f_detail: Tf_detail;

implementation

{$R *.lfm}

procedure Tf_detail.SetLang;
begin
  Caption := rsDetails;
  Button1.Caption := rsClose;
  Button2.Caption := rsCenterObject;
  Button3.Caption := rsNeighbor;
  SelectAll1.Caption := rsSelectAll;
  Copy1.Caption := rsCopy;
  {$ifdef LCLCocoa}
  // On macOS the window is Object Details, its buttons say what they do, and
  // the title bar's close button (or Command-W) replaces Close.
  Caption := 'Object Details';
  Button1.Visible := False;
  Button2.Caption := 'Center on Object';
  Button3.Caption := 'View Neighbor';
  {$endif}
  SetHelp(self, hlpInfo);
end;

procedure Tf_detail.Button1Click(Sender: TObject);
begin
  Close;
end;

procedure Tf_detail.Button2Click(Sender: TObject);
begin
  if assigned(FCenter) then
    FCenter(source_chart);
end;

procedure Tf_detail.Button3Click(Sender: TObject);
begin
  if assigned(FNeighbor) then
    FNeighbor(source_chart);
end;

procedure Tf_detail.Button4Click(Sender: TObject);
begin
  if assigned(FVarNeighbor) then
    FVarNeighbor(source_chart);
end;

procedure Tf_detail.HTMLLink(Sender: TObject; const HRef: string);
var
  src: string;
  i,j: integer;
  url, sra, sde, dra, dde, n: string;
begin
    src := HRef;
    if copy(src,1,7)='VarType' then
    begin
      ShowVarType(copy(src,8,99));
      exit;
    end;
    if copy(src,1,4)='Link' then
    begin
      url:=trim(copy(src,5,999));
      ExecuteFile(url);
      exit;
    end;
    if (copy(src,1,7)='http://')or(copy(src,1,8)='https://') then
    begin
      url:=trim(src);
      ExecuteFile(url);
      exit;
    end;
    i := strtointdef(src, -1);
    if i > 0 then
    begin
      if i > infoname_maxurl then
      begin
        i := i - infoname_maxurl;
        dra := trim(FormatFloat(f6,rad2deg * ra));
        dde := trim(FormatFloat(f6,rad2deg * de));
        sra := trim(ARtoStr(rad2deg * ra / 15));
        sde := trim(DEToStr3(rad2deg * de));
        if (Copy(sde, 1, 1) <> '-') then
          sde := '%2b' + sde;
        if i<=infocoord_usemirror then
          j:=SesameUrlNum+2
        else
          j:=2;
        url := infocoord_url[i, j];
        url := StringReplace(url, '$RA', sra, []);
        url := StringReplace(url, '$DE', sde, []);
        url := StringReplace(url, '$DRA', dra, []);
        url := StringReplace(url, '$DDE', dde, []);
      end
      else
      begin
        n := objname;
        if pos('BSC', n) = 1 then
          Delete(n, 1, 3);
        if pos('Sky', n) = 1 then
          Delete(n, 1, 3);
        if copy(n,1,6)='UCAC4-' then
          n[6]:=' ';
        n := EncodeURLElement(n);
        if i<=infoname_usemirror then
          j:=SesameUrlNum+2
        else
          j:=2;
        url := infoname_url[i, j];
        url := StringReplace(url, '$ID', n, []);
      end;
    end
    else
      url:=src;
    ExecuteFile(url);
end;


procedure Tf_detail.EditCopyExecute(Sender: TObject);
begin
  HtmlView.CopyToClipboard;
end;

procedure Tf_detail.FormKeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
begin
  if assigned(Fkeydown) then
    Fkeydown(Sender, Key, Shift);
end;

procedure Tf_detail.FormShow(Sender: TObject);
begin
  FSameposition := False;
  FSetPos := 0;
  Button4.Visible:=false;
end;

procedure Tf_detail.Timer1Timer(Sender: TObject);
begin
  timer1.Enabled := False;
  HtmlView.VScrollPos := FSetPos;
end;

procedure Tf_detail.SelectAllExecute(Sender: TObject);
begin
  HtmlView.SelectAll;
end;

procedure Tf_detail.FormCreate(Sender: TObject);
begin
  ScaleDPI(Self);
  FTextOnly := False;
  PageControl1.ActivePageIndex:=1;
  LockText := False;
  {$ifdef LCLCocoa}
  // On macOS the buttons sit in a bar along the bottom of the window.
  Panel1.Align := alBottom;
  {$endif}
  SetLang;
end;

procedure Tf_detail.SetTextOnly(value: boolean);
begin
  FTextOnly:=value;
  if FTextOnly then
    PageControl1.ActivePageIndex:=0
  else
    PageControl1.ActivePageIndex:=1;
end;

procedure Tf_detail.SetHTMLText(const Value: string);
var
  Stream: TStringStream;
  Position: Integer;
begin
  if LockText then Exit;
  LockText := True;
  try
    if FTextOnly then
      Memo1.Text := striphtml(Value)
    else begin
      try
        Position := HtmlView.VScrollPos;
        HtmlView.DefaultFontSize := FHtmlFontSize;
        Stream := TStringStream.Create(Value);
        try
          HtmlView.SetHtmlFromStream(Stream);
        finally
          Stream.Free;
        end;
        if FSameposition then FSetPos := Position else FSetPos := 0;
        Timer1.Enabled := True;
      except
        // Retain the existing text-only fallback if native HTML import fails.
        TextOnly := True;
        Memo1.Text := striphtml(Value);
      end;
    end;
  finally
    LockText := False;
  end;
end;

procedure Tf_detail.ShowVarType(t:string);
var txt: string;
begin
  txt:=FindVarType(t);
  if trim(txt)<>'' then begin
    f_info.setpage(3);
    f_info.TitlePanel.Caption :='Variable star type '+trim(t);
    f_info.Button1.Caption := rsClose;
    f_info.InfoMemo.Text:=txt;
    f_info.show;
  end;
end;

function Tf_detail.FindVarType(t:string):string;
var i: integer;
  buf: string;
  tt: TStringList;
begin
  tt:=TStringList.Create;
  try
  t:=trim(t);
  result:=t+crlf+crlf;
  SplitRec2(t,'+',tt);
  if tt.count>1 then begin
    for i:=0 to tt.Count-1 do begin
      result:=result+FindVarType(tt[i]);
      if i<(tt.count-1) then result:=result+'And'+crlf+crlf;
    end;
    exit;
  end;
  t:=tt[0];
  SplitRec2(t,'|',tt);
  if tt.count>1 then begin
    for i:=0 to tt.Count-1 do begin
      result:=result+FindVarType(tt[i]);
      if i<(tt.count-1) then result:=result+'Or'+crlf+crlf;
    end;
    exit;
  end;
  t:=tt[0];
  if pos(':',t)>0 then
    result:='Classification is uncertain'+crlf+crlf
  else
    result:='';
  t:=StringReplace(t,':','',[rfReplaceAll]);
  for i:=0 to Length(vartype)-1 do begin
    if vartype[i].code=t then begin
      result:=result+t+crlf+vartype[i].desc+crlf+crlf;
      break;
    end;
  end;
  SplitRec2(t,'/',tt);
  if tt.count>1 then begin
    t:=tt[0];
    t:=StringReplace(t,':','',[rfReplaceAll]);
    for i:=0 to Length(vartype)-1 do begin
      if vartype[i].code=t then begin
        result:=result+t+crlf+vartype[i].desc+crlf+crlf;
        break;
      end;
    end;
    if tt.count>1 then begin
      for i:=1 to tt.Count-1 do begin
        buf:=FindVarSubType(tt[i]);
        if trim(buf)='' then buf:=FindVarType(tt[i]);
        result:=result+buf+crlf+crlf;
      end;
      exit;
    end;
  end;
  finally
   tt.free;
  end;
end;

function Tf_detail.FindVarSubType(t:string):string;
var i: integer;
begin
  t:=StringReplace(t,':','',[rfReplaceAll]);
  result:='';
  for i:=0 to Length(varsubtype)-1 do begin
    if varsubtype[i].code=t then begin
      result:=t+crlf+varsubtype[i].desc;
      break;
    end;
  end;
end;

end.
