// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program check_edit_report;
{$mode objfpc}{$H+}
uses Classes, SysUtils, fpjson, jsonparser;
procedure Require(OK: boolean; const Message: string);
begin if not OK then raise Exception.Create(Message); end;
function LoadObject(const FileName: string): TJSONObject;
var Text: TStringList; Data: TJSONData; Stream: TFileStream;
begin
  Stream:=TFileStream.Create(FileName,fmOpenRead or fmShareDenyNone);
  try Require((Stream.Size>0) and (Stream.Size<=67108864),'bounded nonempty JSON'); finally Stream.Free; end;
  Text:=TStringList.Create;
  try Text.LoadFromFile(FileName); Data:=GetJSON(Text.Text); finally Text.Free; end;
  Require(Data is TJSONObject,'JSON object required'); Result:=TJSONObject(Data);
end;
procedure Complete(Report: TJSONObject; Original: boolean);
var I,J: integer;
begin
  for I:=0 to Report.Count-1 do for J:=0 to I-1 do
    Require(Report.Names[I]<>Report.Names[J],'duplicate report metadata');
  Require(Report.Get('revision','')='H1','known recorded revision');
  Require(Report.Get('result','')='pass','explicit successful report');
  Require((Report.Get('planned',0)=1695) and (Report.Get('completed',0)=1695),'all1695 cases completed');
  Require(Report.Get('failures',-1)=0,'zero failures');
  Require(Report.Get('checks',0)>=1695,'explicit nonempty check count');
  Require(Report.Get('original_recording',not Original)=Original,'correct recording/comparison origin');
  Require(Report.Arrays['cases'].Count=1695,'all1695 case results');
  {$ifdef DARWIN}Require(Report.Get('platform','')='macOS-arm64','macOS results');
  {$else}Require(Report.Get('platform','')='Linux-aarch64','Linux results');{$endif}
end;
var Inputs, Report, Oracle: TJSONObject; Cases, ExpectedInputs, Fixtures, Steps: TJSONArray;
    I,J: integer; Recording: boolean;
begin
  Inputs:=nil; Report:=nil; Oracle:=nil;
  try
    Require(ParamCount=4,'usage: check_report INPUTS REPORT ORACLE MODE');
    Require((ParamStr(4)='--record-original') or (ParamStr(4)='--compare'),'explicit check mode');
    Recording:=ParamStr(4)='--record-original';
    Inputs:=LoadObject(ParamStr(1)); Report:=LoadObject(ParamStr(2)); Complete(Report,Recording);
    ExpectedInputs:=Inputs.Arrays['cases']; Require(ExpectedInputs.Count=1695,'complete inputs');
    Cases:=Report.Arrays['cases'];
    for I:=0 to Cases.Count-1 do begin
      Require(Cases.Objects[I].Get('id','')=ExpectedInputs.Objects[I].Get('id',''),'exact case identity/order');
      Fixtures:=Cases.Objects[I].Arrays['fixtures'];
      Require(Fixtures.Count=ExpectedInputs.Objects[I].Arrays['fixtures'].Count,'every fixture recorded');
      for J:=0 to Fixtures.Count-1 do begin
        Steps:=TJSONArray(Fixtures.Items[J]);
        Require(Steps.Count=ExpectedInputs.Objects[I].Arrays['fixtures'].Objects[J].Arrays['steps'].Count,'every action recorded');
      end;
    end;
    if not Recording then begin
      Oracle:=LoadObject(ParamStr(3)); Complete(Oracle,true);
      Require(Report.Get('inputs_sha256','')=Oracle.Get('inputs_sha256',''),'unchanged recorded input hash');
      for I:=0 to Cases.Count-1 do
        Require(Cases.Items[I].AsJSON=Oracle.Arrays['cases'].Items[I].AsJSON,'exact frozen case mismatch: '+Cases.Objects[I].Get('id',''));
    end;
    Oracle.Free; Report.Free; Inputs.Free;
    WriteLn('CATOASTRO_EDIT_REPORT_CHECK result=pass cases=1695');
  except on E:Exception do begin WriteLn(StdErr,'FAILED report check: ',E.Message); Halt(1); end; end;
end.
