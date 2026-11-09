// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program edit_vectors;
{$mode objfpc}{$H+}{$B-}
uses Interfaces, Forms, Classes, SysUtils, Math, TypInfo, Controls, StdCtrls,
  ComCtrls, ExtCtrls, Types, StrUtils, fpjson, jsonparser, LResources, cu_filehash, u_constant,
  {$ifdef CATOASTRO_REPLACEMENT_EDITS} cdcEdits, catoedits,
  {$else} enhedits, enhedit, {$endif}
  cu_radec, radec,
  {$I ui-units.inc};
type
  EProbeFailure = class(Exception);
  TFrameClass = class of TFrame;
  TRecorder = class
    Events: TStringList;
    Permission: string;
    InsidePermission: boolean;
    procedure ApplicationFailure(Sender: TObject; E: Exception);
    procedure Changed(Sender: TObject);
    procedure Changing(Sender: TObject; var Allow: boolean);
    procedure ChangingEx(Sender: TObject; var Allow: boolean; NewValue: smallint; Direction: TUpDownDirection);
    procedure Clicked(Sender: TObject; Button: TUDBtnType);
  end;
  TUIEntry = record Source: string; Kind: TComponentClass; Instance: TComponent; end;
const Lifecycle: array[0..9] of string = ('OnCreate','OnDestroy','OnShow','OnHide','OnActivate','OnDeactivate','OnResize','OnPaint','OnClose','OnCloseQuery');
var Registry: array of TUIEntry;
    Host: TForm;
    Recorder: TRecorder;
    Document, UIManifest, Oracle, Report: TJSONObject;
    Results: TJSONArray;
    ProjectRoot, CurrentLocale, CurrentID: string;
    Dot: TFormatSettings;
    Completed: integer=0;
    Checks: integer=0;
    CaseIDs: TStringList;

procedure Require(OK: boolean; const Message: string);
begin
  Inc(Checks);
  if not OK then raise EProbeFailure.Create(Message);
end;
function Hex(const Value: string): string;
const Digits='0123456789abcdef';
var I: integer;
begin
  SetLength(Result,Length(Value)*2);
  for I:=1 to Length(Value) do begin
    Result[I*2-1]:=Digits[(Ord(Value[I]) shr 4)+1];
    Result[I*2]:=Digits[(Ord(Value[I]) and 15)+1];
  end;
end;
procedure TRecorder.ApplicationFailure(Sender: TObject; E: Exception);
begin
  WriteLn(StdErr,'CATOASTRO_EDIT_ASYNC_FAILURE ',CurrentID,': ',E.ClassName,': ',E.Message);
  WriteLn(StdErr,'CATOASTRO_EDIT_HEX_ADDRESS ',IntToHex(PtrUInt(@Hex),16));
  DumpExceptionBackTrace(StdErr);
  raise EProbeFailure.Create('asynchronous GUI callback failed: '+E.ClassName+': '+E.Message);
end;
procedure TRecorder.Changed(Sender: TObject);
begin Events.Add('change:'+Sender.ClassName+':'+Hex(TCustomEdit(Sender).Text)); end;
procedure TRecorder.Changing(Sender: TObject; var Allow: boolean);
begin Events.Add('changing:'+IntToStr(TMouseUpDown(Sender).Position)+':'+BoolToStr(Allow,true)); end;
procedure TRecorder.ChangingEx(Sender: TObject; var Allow: boolean; NewValue: smallint; Direction: TUpDownDirection);
begin
  Events.Add('changing-ex:'+IntToStr(NewValue)+':'+IntToStr(Ord(Direction))+':'+IntToStr(TMouseUpDown(Sender).Position));
  if (Permission='set7-veto') and not InsidePermission then begin
    InsidePermission:=true;
    try TMouseUpDown(Sender).Position:=7; finally InsidePermission:=false; end;
    Allow:=false;
  end else if not InsidePermission and (Permission='veto') then Allow:=false;
end;
procedure TRecorder.Clicked(Sender: TObject; Button: TUDBtnType);
begin Events.Add('click:'+IntToStr(Ord(Button))+':'+IntToStr(TMouseUpDown(Sender).Position)); end;
procedure RegisterUI(const Source: string; Kind: TComponentClass);
var N: integer;
begin N:=Length(Registry); SetLength(Registry,N+1); Registry[N].Source:=Source; Registry[N].Kind:=Kind; end;
function UIInfo(const Source: string): TJSONObject;
var I: integer;
begin
  for I:=0 to UIManifest.Arrays['forms'].Count-1 do
    if UIManifest.Arrays['forms'].Objects[I].Get('path','')=Source then exit(UIManifest.Arrays['forms'].Objects[I]);
  raise Exception.Create('Unknown UI resource');
end;
procedure Quiesce(Component: TComponent);
var I: integer;
    Blank: TMethod;
    Info: PPropInfo;
    Name: string;
begin
  if Component is TTimer then TTimer(Component).Enabled:=false;
  // Resources are streamed without their application's image/chart context.
  if Component is TPaintBox then begin
    TPaintBox(Component).OnPaint:=nil;
    Require(not Assigned(TPaintBox(Component).OnPaint),'resource painting is quiesced');
  end;
  if Component is TForm then begin
    Blank.Code:=nil; Blank.Data:=nil;
    for Name in Lifecycle do begin
      Info:=GetPropInfo(Component,Name); if Info<>nil then SetMethodProp(Component,Info,Blank);
    end;
  end;
  for I:=0 to Component.ComponentCount-1 do Quiesce(Component.Components[I]);
end;
function ComponentTotal(Component: TComponent): integer;
var I: integer;
begin
  Result:=Component.ComponentCount;
  for I:=0 to Component.ComponentCount-1 do Inc(Result,ComponentTotal(Component.Components[I]));
end;
function GetUI(const Source: string): TComponent;
var I: integer; Info: TJSONObject; Form: TForm; Main: TComponent;
begin
  if Source<>'skychart/pu_main.lfm' then Main:=GetUI('skychart/pu_main.lfm');
  for I:=0 to High(Registry) do if Registry[I].Source=Source then begin
    if Registry[I].Instance=nil then begin
      WriteLn('CATOASTRO_EDIT_UI_BEGIN ',Source); Flush(System.Output);
      Info:=UIInfo(Source);
      Require(FileSHA256(ProjectRoot+Source)=Info.Get('sha256',''),'unchanged original LFM hash: '+Source);
      if Registry[I].Kind.InheritsFrom(TForm) then begin
        Form:=TFormClass(Registry[I].Kind).CreateNew(Host);
        Registry[I].Instance:=Form;
        if Source='skychart/pu_main.lfm' then pu_main.f_main:=pu_main.Tf_main(Form);
        Require(InitResourceComponent(Form,TForm),'form resource streamed: '+Source);
      end else Registry[I].Instance:=TFrameClass(Registry[I].Kind).Create(Host);
      Quiesce(Registry[I].Instance);
      WriteLn('CATOASTRO_EDIT_UI_READY ',Source); Flush(System.Output);
      Require(ComponentTotal(Registry[I].Instance)>=Info.Get('minimum_components',0),'complete component inventory: '+Source);
    end;
    exit(Registry[I].Instance);
  end;
  raise Exception.Create('UI resource absent from registry: '+Source);
end;
procedure ClearUI;
var I: integer;
begin
  for I:=High(Registry) downto 0 do if Registry[I].Source<>'skychart/pu_main.lfm' then begin
    Registry[I].Instance.Free; Registry[I].Instance:=nil;
  end;
  for I:=0 to High(Registry) do if Registry[I].Source='skychart/pu_main.lfm' then begin
    Registry[I].Instance.Free; Registry[I].Instance:=nil; pu_main.f_main:=nil;
  end;
end;
function NumericValue(Component: TComponent; const Name: string): string;
var L: TLongEdit; F: TFloatEdit;
begin
  if Component is TLongEdit then begin
    L:=TLongEdit(Component);
    case Name of
      'Value': exit(IntToStr(L.Value)); 'AsString': exit(L.AsString);
      'AsInteger': exit(IntToStr(L.AsInteger)); 'AsWord': exit(IntToStr(L.AsWord)); 'AsByte': exit(IntToStr(L.AsByte));
    end;
  end else if Component is TFloatEdit then begin
    F:=TFloatEdit(Component);
    case Name of
      'Value': exit(FloatToStr(F.Value)); 'AsString': exit(F.AsString);
      'AsDouble': exit(FloatToStr(F.AsDouble)); 'AsSingle': exit(FloatToStr(F.AsSingle)); 'AsReal': exit(FloatToStr(F.AsReal));
    end;
  end;
  raise EProbeFailure.Create('Unsupported public numeric getter: '+Name);
end;
procedure SetPublic(Component: TComponent; const Name, Value: string);
var Info: PPropInfo;
    Number: extended;
begin
  if Name='Text' then begin TCustomEdit(Component).Text:=Value; exit; end;
  if Name='AsString' then begin
    if Component is TLongEdit then TLongEdit(Component).AsString:=Value
    else TFloatEdit(Component).AsString:=Value;
    exit;
  end;
  if IndexStr(Name,['AsInteger','AsWord','AsByte','AsDouble','AsSingle','AsReal'])>=0 then begin
    Number:=StrToFloat(Value,Dot);
    case Name of
      'AsInteger': TLongEdit(Component).AsInteger:=Trunc(Number);
      'AsWord': TLongEdit(Component).AsWord:=Trunc(Number);
      'AsByte': TLongEdit(Component).AsByte:=Trunc(Number);
      'AsDouble': TFloatEdit(Component).AsDouble:=Number;
      'AsSingle': TFloatEdit(Component).AsSingle:=Number;
      'AsReal': TFloatEdit(Component).AsReal:=Number;
    end; exit;
  end;
  Require(IndexStr(Name,['Value','MinValue','MaxValue','Decimals','Digits','NumericType','Tag','ReadOnly','Enabled','Visible','MaxLength','Min','Max','Position','Increment','Wrap','Thousands','ArrowKeys'])>=0,'allowed property');
  Info:=GetPropInfo(Component,Name); Require(Info<>nil,'published used property exists: '+Name);
  case Info^.PropType^.Kind of
    tkFloat: SetFloatProp(Component,Info,StrToFloat(Value,Dot));
    tkEnumeration: SetOrdProp(Component,Info,GetEnumValue(Info^.PropType,Value));
    tkBool: SetOrdProp(Component,Info,Ord(StrToBool(Value)));
    tkInteger,tkInt64,tkQWord: SetOrdProp(Component,Info,StrToInt64(Value));
    else raise Exception.Create('Unsupported published property type');
  end;
end;
function Snapshot(Component: TComponent; const LabelText: string; ReadValue: boolean): TJSONObject;
var L: TLongEdit; F: TFloatEdit; U: TMouseUpDown; Info: PPropInfo;
    Values: TJSONArray; I: integer;
begin
  Result:=TJSONObject.Create; Result.Add('label',LabelText); Result.Add('class',Component.ClassName);
  if Component is TCustomEdit then begin
    Result.Add('text_hex',Hex(TCustomEdit(Component).Text));
    Result.Add('enabled',TCustomEdit(Component).Enabled); Result.Add('readonly',TCustomEdit(Component).ReadOnly);
    Result.Add('maxlength',TCustomEdit(Component).MaxLength);
    Result.Add('hint_hex',Hex(TCustomEdit(Component).Hint)); Result.Add('showhint',TCustomEdit(Component).ShowHint);
    Result.Add('tag',Component.Tag);
    if Component is TLongEdit then begin
      L:=TLongEdit(Component); Result.Add('min',IntToStr(L.MinValue)); Result.Add('max',IntToStr(L.MaxValue));
    end else if Component is TFloatEdit then begin
      F:=TFloatEdit(Component); Result.Add('min',FloatToStr(F.MinValue)); Result.Add('max',FloatToStr(F.MaxValue));
      Result.Add('decimals',F.Decimals); Result.Add('digits',F.Digits); Result.Add('format',Ord(F.NumericType));
    end;
    Info:=GetPropInfo(Component,'Value');
    if Info<>nil then Result.Add('value_type',string(Info^.PropType^.Name));
    if ReadValue then begin
      try Result.Add('value',NumericValue(Component,'Value'));
      except on E: EProbeFailure do raise; on E: Exception do begin Result.Add('get_error',E.ClassName); Result.Add('get_message',E.Message); end; end;
      Result.Add('text_after_read_hex',Hex(TCustomEdit(Component).Text));
    end;
  end else if Component is TMouseUpDown then begin
    U:=TMouseUpDown(Component); Result.Add('position',U.Position); Result.Add('min',U.Min); Result.Add('max',U.Max);
    Result.Add('increment',U.Increment); Result.Add('wrap',U.Wrap); Result.Add('thousands',U.Thousands);
    Result.Add('arrowkeys',U.ArrowKeys); Result.Add('wheel_bound',Assigned(U.OnMouseWheel)); Result.Add('tag',U.Tag);
    if U.Associate=nil then Result.Add('associate','') else begin
      Result.Add('associate',U.Associate.Name);
      if U.Associate is TCustomEdit then Result.Add('associate_text_hex',Hex(TCustomEdit(U.Associate).Text));
    end;
  end else begin
    Result.Add('resource_loaded',true); Result.Add('lifecycle_quiesced_after_stream',true);
  end;
  Values:=TJSONArray.Create;
  for I:=0 to Recorder.Events.Count-1 do Values.Add(Recorder.Events[I]);
  Result.Add('events',Values);
end;
function NewFixture(Spec: TJSONObject; out Owned: boolean): TComponent;
var Kind: string;
begin
  Kind:=Spec.Get('kind',''); Owned:=true;
  case Kind of
    'TRightEdit': Result:=TRightEdit.Create(nil);
    'TLongEdit': Result:=TLongEdit.Create(nil);
    'TFloatEdit': Result:=TFloatEdit.Create(nil);
    'TMouseUpDown': Result:=TMouseUpDown.Create(nil);
    'resource-root': begin Owned:=false; exit(GetUI(Spec.Get('resource',''))); end;
    'resource-control': begin
      Owned:=false; Result:=GetUI(Spec.Get('resource','')).FindComponent(Spec.Get('name',''));
      Require(Result<>nil,'original named resource control exists'); exit;
    end;
    else raise Exception.Create('Unknown fixture kind');
  end;
  TWinControl(Result).Parent:=Host;
  if Result is TRightEdit then TRightEdit(Result).OnChange:=@Recorder.Changed;
  if Result is TMouseUpDown then begin
    TMouseUpDown(Result).OnChanging:=@Recorder.Changing;
    TMouseUpDown(Result).OnChangingEx:=@Recorder.ChangingEx;
    TMouseUpDown(Result).OnClick:=@Recorder.Clicked;
  end;
end;
procedure RunFixture(Spec: TJSONObject; OutData: TJSONArray);
var Component: TComponent; Owned: boolean; Steps, States: TJSONArray;
    Action, State: TJSONObject; I: integer; Op, Name, Modifier: string;
    Handled: boolean; Shift: TShiftState; Associate: TEdit;
begin
  Recorder.Events.Clear; Recorder.Permission:='allow'; Recorder.InsidePermission:=false;
  Component:=NewFixture(Spec,Owned); Associate:=nil;
  States:=TJSONArray.Create; OutData.Add(States);
  try
    Steps:=Spec.Arrays['steps']; Require(Steps.Count>0,'nonempty fixture operations');
    for I:=0 to Steps.Count-1 do begin
      Action:=Steps.Objects[I]; Op:=Action.Get('op','');
      Require(IndexStr(Op,['set','get','snapshot','wheel','associate'])>=0,'known operation');
      if Op='snapshot' then States.Add(Snapshot(Component,Action.Get('label',''),Action.Get('read_value',false)))
      else begin
        State:=TJSONObject.Create; State.Add('operation',I); State.Add('op',Op); States.Add(State);
        try
          case Op of
            'set': SetPublic(Component,Action.Get('property',''),Action.Get('value',''));
            'get': begin Name:=Action.Get('property',''); State.Add('property',Name); State.Add('value',NumericValue(Component,Name)); end;
            'associate': begin Require(Component is TMouseUpDown,'mouse associate target');
              Associate:=TEdit.Create(nil); Associate.Name:='TestAssociate'; Associate.Parent:=Host;
              TMouseUpDown(Component).Associate:=Associate; end;
            'wheel': begin
              Require(Component is TMouseUpDown,'mouse wheel target');
              Require(Assigned(TMouseUpDown(Component).OnMouseWheel),'constructor-installed original wheel hook');
              Handled:=Action.Get('handled',false); Shift:=[]; Modifier:=Action.Get('shift','');
              if Modifier='Shift' then Shift:=[ssShift] else if Modifier='Ctrl' then Shift:=[ssCtrl];
              Recorder.Permission:=Action.Get('permission','allow');
              TMouseUpDown(Component).OnMouseWheel(Component,Shift,Action.Get('delta',0),Point(0,0),Handled);
              State.Add('handled',Handled);
            end;
          end;
          Application.ProcessMessages;
          State.Add('result','observed');
        except on E: EProbeFailure do raise; on E: Exception do begin State.Add('result','exception'); State.Add('error_class',E.ClassName); State.Add('error_message',E.Message); end; end;
      end;
    end;
  finally if Owned then Component.Free; Associate.Free; end;
end;
procedure SaveReport;
var Stream: TFileStream; Text: string;
begin
  Text:=Report.AsJSON+#10; Stream:=TFileStream.Create(ParamStr(4),fmCreate);
  try Stream.WriteBuffer(Text[1],Length(Text)); finally Stream.Free; end;
end;
var InputText: TStringList; Cases, Expected: TJSONArray; Item, Output: TJSONObject;
    I,J: integer; Recording: boolean; Sources: TJSONArray;
begin
  Recorder:=nil; Host:=nil; Document:=nil; Oracle:=nil; Report:=nil; UIManifest:=nil; CaseIDs:=nil;
  try
    Require(ParamCount=6,'usage: edit_vectors INPUTS UI-MANIFEST PROJECT OUTPUT ORACLE MODE');
    Require(GetEnvironmentVariable('CATOASTRO_EDIT_TEST_CONTEXT')='isolated','guarded isolated harness required');
    ProjectRoot:=IncludeTrailingPathDelimiter(ExpandFileName(ParamStr(3)));
    Appdir:=ProjectRoot+'skychart/library/calceph/';
    Recording:=ParamStr(6)='--record-original';
    Require(Recording or (ParamStr(6)='--compare'),'explicit recording/comparison mode');
    {$ifdef CATOASTRO_REPLACEMENT_EDITS}Require(not Recording,'replacement cannot record an original oracle');{$endif}
    InputText:=TStringList.Create;
    try InputText.LoadFromFile(ParamStr(1)); Require(Length(InputText.Text)<=67108864,'bounded input manifest');
      Document:=TJSONObject(GetJSON(InputText.Text));
    finally InputText.Free; end;
    Require(Document.Get('schema_version',0)=1,'known input schema');
    InputText:=TStringList.Create;
    try InputText.LoadFromFile(ParamStr(2)); Require(Length(InputText.Text)<=1048576,'bounded UI manifest');
      UIManifest:=TJSONObject(GetJSON(InputText.Text));
    finally InputText.Free; end;
    Require(UIManifest.Get('schema_version',0)=1,'known UI manifest');
    Cases:=Document.Arrays['cases']; Require((Document.Get('planned',0)=1695) and (Cases.Count=1695),'all 1695 planned public-API probes');
    Require((UIManifest.Arrays['forms'].Count=70) and (Document.Arrays['controls'].Count=187),'complete static form/control inventory');
    if Recording then begin
      Sources:=Document.Arrays['original_sources']; Require(Sources.Count=3,'original source identities');
      for I:=0 to Sources.Count-1 do
        Require(FileSHA256(ProjectRoot+Sources.Objects[I].Get('path',''))=Sources.Objects[I].Get('sha256',''),'unchanged original implementation source');
    end;
    if not Recording then begin
      Require(FileExists(ParamStr(5)),'frozen platform oracle is mandatory');
      InputText:=TStringList.Create;
      try InputText.LoadFromFile(ParamStr(5)); Oracle:=TJSONObject(GetJSON(InputText.Text)); finally InputText.Free; end;
      Expected:=Oracle.Arrays['cases']; Require(Expected.Count=1695,'complete frozen platform oracle');
      Require(Oracle.Get('original_recording',false),'only original-recording oracle accepted');
      Require((Oracle.Get('result','')='pass') and (Oracle.Get('completed',0)=1695) and
        (Oracle.Get('failures',-1)=0),'successful complete original oracle');
      Require(Oracle.Get('inputs_sha256','')=FileSHA256(ParamStr(1)),'unchanged frozen input manifest');
      {$ifdef DARWIN}Require(Oracle.Get('platform','')='macOS-arm64','macOS oracle');
      {$else}Require(Oracle.Get('platform','')='Linux-aarch64','Linux oracle');{$endif}
    end else Expected:=nil;
    {$I ui-registry.inc}
    Require(Length(Registry)=70,'all UI classes linked');
    Application.Initialize; Application.ShowMainForm:=false;
    Application.CreateForm(TForm,Host); Host.Visible:=false;
    Recorder:=TRecorder.Create; Recorder.Events:=TStringList.Create;
    Application.OnException:=@Recorder.ApplicationFailure;
    Dot:=DefaultFormatSettings; Dot.DecimalSeparator:='.'; Dot.ThousandSeparator:=',';
    CaseIDs:=TStringList.Create; CaseIDs.Sorted:=true; CaseIDs.Duplicates:=dupError;
    Report:=TJSONObject.Create; Results:=TJSONArray.Create;
    Report.Add('revision','H1'); Report.Add('planned',1695); Report.Add('original_recording',Recording);
    {$ifdef DARWIN}Report.Add('platform','macOS-arm64');{$else}Report.Add('platform','Linux-aarch64');{$endif}
    Report.Add('sizeof_extended',SizeOf(extended)); Report.Add('sizeof_real',SizeOf(real));
    Report.Add('ui_manifest_sha256',FileSHA256(ParamStr(2)));
    Report.Add('inputs_sha256',FileSHA256(ParamStr(1))); Report.Add('cases',Results);
    CurrentLocale:='';
    for I:=0 to Cases.Count-1 do begin
      Item:=Cases.Objects[I]; CurrentID:=Item.Get('id',''); Require(CurrentID<>'','nonempty case id'); CaseIDs.Add(CurrentID);
      WriteLn('CATOASTRO_EDIT_CASE_BEGIN ',CurrentID); Flush(System.Output);
      if CurrentLocale<>Item.Get('locale','') then begin
        ClearUI; CurrentLocale:=Item.Get('locale','');
        Require((CurrentLocale='A') or (CurrentLocale='B'),'known locale');
        if CurrentLocale='A' then begin DefaultFormatSettings.DecimalSeparator:='.'; DefaultFormatSettings.ThousandSeparator:=','; end
        else begin DefaultFormatSettings.DecimalSeparator:=','; DefaultFormatSettings.ThousandSeparator:='.'; end;
        for J:=0 to High(Registry) do GetUI(Registry[J].Source);
      end;
      Output:=TJSONObject.Create; Output.Add('id',CurrentID); Results.Add(Output);
      for J:=0 to Item.Arrays['fixtures'].Count-1 do begin
        if J=0 then Output.Add('fixtures',TJSONArray.Create);
        WriteLn('CATOASTRO_EDIT_FIXTURE ',CurrentID,' ',J); Flush(System.Output);
        RunFixture(Item.Arrays['fixtures'].Objects[J],Output.Arrays['fixtures']);
      end;
      if not Recording then Require(Output.AsJSON=Expected.Items[I].AsJSON,'frozen original case mismatch: '+CurrentID);
      Inc(Completed);
    end;
    Require((Completed=1695) and (CaseIDs.Count=1695),'all probes completed with explicit records');
    Report.Add('completed',Completed); Report.Add('checks',Checks); Report.Add('failures',0); Report.Add('result','pass'); SaveReport;
    Writeln('PASS: original/replacement edit probes cases=',Completed,' checks=',Checks,' failures=0');
    ClearUI; Recorder.Events.Free; Recorder.Free; Host.Free; CaseIDs.Free; Oracle.Free; Document.Free; UIManifest.Free; Report.Free;
  except on E: Exception do begin
    Writeln(StdErr,'FAILED edit probe ',CurrentID,': ',E.ClassName,': ',E.Message);
    if Report<>nil then begin Report.Add('completed',Completed); Report.Add('failures',1); Report.Add('result','fail'); SaveReport; end;
    Halt(1);
  end; end;
end.
