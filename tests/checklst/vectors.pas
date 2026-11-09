{ SPDX-License-Identifier: GPL-3.0-or-later }
{ SPDX-FileCopyrightText: 2026 catoastro contributors }
{ Test-only observer of the public adapter; no replacement implementation. }
program checklst_vectors;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, SysUtils, StdCtrls, CheckLst,
  uPSComponent, uPSRuntime, uPSCompiler, uPSComponent_Default,
  uPSComponent_Controls, uPSComponent_StdCtrls, uPSI_CheckLst;

type
  TImportProbe = class(TPSPlugin)
  public
    SkipClasses, SkipRoutines: Boolean;
    procedure CompileImport1(CompExec: TPSScript); override;
    procedure ExecImport1(CompExec: TPSScript; const ri: TPSRuntimeClassImporter); override;
  end;
  TObserver = class
  public
    Box: TCheckListBox;
    procedure Compile(Sender: TPSScript);
    procedure Execute(Sender: TPSScript);
  end;
var
  Events: TStringList;
  Observer: TObserver;
  Cases: Integer;

procedure Emit(Tag: string; Value: Integer);
begin
  Events.Add(Tag+'='+IntToStr(Value));
end;
procedure TImportProbe.CompileImport1(CompExec: TPSScript);
begin
  SIRegister_CheckLst(CompExec.Comp);
end;
procedure TImportProbe.ExecImport1(CompExec: TPSScript; const ri: TPSRuntimeClassImporter);
begin
  if not SkipClasses then RIRegister_CheckLst(ri);
  if not SkipRoutines then RIRegister_CheckLst_Routines(CompExec.Exec);
end;
procedure TObserver.Compile(Sender: TPSScript);
begin
  Sender.AddFunction(@Emit,'procedure Emit(Tag: String; Value: Integer);');
  Sender.AddRegisteredVariable('CheckList_1','TCheckListBox');
end;
procedure TObserver.Execute(Sender: TPSScript);
begin
  if not Sender.SetVarToInstance('CheckList_1',Box) then
    raise Exception.Create('host instance was not bound');
end;
function NewScript(PublicRoute, OmitClasses, OmitRoutines: Boolean): TPSScript;
var
  C: TPSImport_Classes;
  W: TPSImport_Controls;
  S: TPSImport_StdCtrls;
  K: TImportProbe;
begin
  Result:=TPSScript.Create(nil);
  C:=TPSImport_Classes.Create(Result);
  C.EnableClasses:=true; C.EnableStreams:=true;
  TPSPluginItem(Result.Plugins.Add).Plugin:=C;
  W:=TPSImport_Controls.Create(Result);
  W.EnableStreams:=true; W.EnableGraphics:=true; W.EnableControls:=true;
  TPSPluginItem(Result.Plugins.Add).Plugin:=W;
  S:=TPSImport_StdCtrls.Create(Result);
  S.EnableExtCtrls:=true; S.EnableButtons:=true;
  TPSPluginItem(Result.Plugins.Add).Plugin:=S;
  if PublicRoute then
    TPSPluginItem(Result.Plugins.Add).Plugin:=TPSImport_CheckLst.Create(Result)
  else begin
    K:=TImportProbe.Create(Result);
    K.SkipClasses:=OmitClasses; K.SkipRoutines:=OmitRoutines;
    TPSPluginItem(Result.Plugins.Add).Plugin:=K;
  end;
  Result.OnCompile:=@Observer.Compile;
  Result.OnExecute:=@Observer.Execute;
end;
procedure Snapshot(Box: TCheckListBox);
var i: Integer;
begin
  Write(' state count=',Box.Count,' gray=',Ord(Box.AllowGrayed),' index=',Box.ItemIndex);
  for i:=0 to Box.Items.Count-1 do
    Write(' item',i,'=',Ord(Box.State[i]),',',Ord(Box.Checked[i]),',',
      Ord(Box.Header[i]),',',Ord(Box.ItemEnabled[i]),',',Ord(Box.Selected[i]));
  Write(' handlers=',Ord(Assigned(Box.OnClickCheck)),',',Ord(Assigned(Box.OnItemClick)));
end;
procedure Run(const ID, Code: string; PublicRoute, Realized, Empty, Fire,
  OmitClasses, OmitRoutines: Boolean);
var
  Form: TForm;
  PS: TPSScript;
  Compiled, Executed, HadError, BeforeHandle: Boolean;
  i: Integer;
  ErrorClass: string;
begin
  Inc(Cases); Events.Clear;
  Form:=TForm.CreateNew(nil);
  Observer.Box:=TCheckListBox.Create(Form);
  Observer.Box.Parent:=Form;
  Observer.Box.Name:='CheckList_1';
  if not Empty then begin
    Observer.Box.Items.Add('Amber'); Observer.Box.Items.Add('Birch');
    Observer.Box.Items.Add('Cedar'); Observer.Box.Items.Add('Dune');
    Observer.Box.State[0]:=cbUnchecked; Observer.Box.State[1]:=cbGrayed;
    Observer.Box.State[2]:=cbChecked; Observer.Box.State[3]:=cbGrayed;
    Observer.Box.Header[0]:=true;
    Observer.Box.ItemEnabled[2]:=false; Observer.Box.ItemEnabled[3]:=false;
  end;
  if Realized then begin Form.Show; Observer.Box.HandleNeeded; Application.ProcessMessages; end;
  BeforeHandle:=Observer.Box.HandleAllocated;
  Compiled:=false; Executed:=false; HadError:=false; ErrorClass:='none'; PS:=nil;
  try
    try
      PS:=NewScript(PublicRoute,OmitClasses,OmitRoutines);
      PS.Script.Text:=Code;
      Compiled:=PS.Compile;
      if not Compiled then
        for i:=0 to PS.CompilerMessageCount-1 do WriteLn(StdErr,ID,': ',PS.CompilerMessages[i].MessageToString);
      if Compiled then begin
        Executed:=PS.Execute;
        if not Executed then WriteLn(StdErr,ID,': runtime ',PS.ExecErrorToString);
      end;
      if Fire and Executed then begin
        if Assigned(Observer.Box.OnClickCheck) then Observer.Box.OnClickCheck(Observer.Box);
        if Assigned(Observer.Box.OnItemClick) then Observer.Box.OnItemClick(Observer.Box,2);
      end;
      Application.ProcessMessages;
    except on E: Exception do begin HadError:=true;ErrorClass:=E.ClassName;end; end;
    if (ID<>'omit-runtime-classes') and (ID<>'omit-runtime-routine') and (ID<>'readonly') and (ID<>'onearg') and (ID<>'noindex') and
       (ID<>'extra-property') and (ID<>'bad-index-type') and (ID<>'bad-state-type') and
       (ID<>'bad-event-arity') and (ID<>'bad-click-arity') then
      if not Compiled then raise Exception.Create('positive compile case failed: '+ID);
    Write('CASE ',ID,' route=',Ord(PublicRoute),' realized=',Ord(Realized),
      ' compile=',Ord(Compiled),' execute=',Ord(Executed),' exception=',Ord(HadError));
    { Undefined diagnostic wording is retained separately, not used as interface data. }
    if HadError then Write(' error=',ErrorClass);
    Write(' handles=',Ord(BeforeHandle),',',Ord(Observer.Box.HandleAllocated));
    Snapshot(Observer.Box);
    Write(' events=');
    for i:=0 to Events.Count-1 do begin if i>0 then Write(';');Write(Events[i]);end;
    WriteLn;
  finally
    Observer.Box.OnClickCheck:=nil; Observer.Box.OnItemClick:=nil;
    PS.Free; Form.Free; Observer.Box:=nil;
    Application.ProcessMessages;
  end;
end;
procedure Matrix(PublicRoute, Realized: Boolean);
const
  GetterCode='begin Emit(''count'',CheckList_1.Count); Emit(''gray'',Ord(CheckList_1.AllowGrayed)); '+
    'Emit(''checked'',Ord(CheckList_1.Checked[1])); Emit(''state'',Ord(CheckList_1.State[1])); '+
    'Emit(''header'',Ord(CheckList_1.Header[0])); Emit(''enabled'',Ord(CheckList_1.ItemEnabled[2])); end.';
var a,b: Integer; flagA,flagB: string;
begin
  Run('empty','begin Emit(''count'',CheckList_1.Count); CheckList_1.CheckAll(cbChecked,true,true); end.',PublicRoute,Realized,true,false,false,false);
  Run('getters',GetterCode,PublicRoute,Realized,false,false,false,false);
  Run('setters','begin CheckList_1.AllowGrayed:=true; CheckList_1.Checked[1]:=true; CheckList_1.State[3]:=cbUnchecked; CheckList_1.Header[0]:=false; CheckList_1.ItemEnabled[2]:=true; end.',PublicRoute,Realized,false,false,false,false);
  Run('toggle2','begin CheckList_1.Toggle(1); Emit(''first'',Ord(CheckList_1.State[1])); CheckList_1.Toggle(1); Emit(''second'',Ord(CheckList_1.State[1])); end.',PublicRoute,Realized,false,false,false,false);
  Run('toggle3','begin CheckList_1.AllowGrayed:=true; CheckList_1.Toggle(1); Emit(''first'',Ord(CheckList_1.State[1])); CheckList_1.Toggle(1); Emit(''second'',Ord(CheckList_1.State[1])); CheckList_1.Toggle(1); Emit(''third'',Ord(CheckList_1.State[1])); end.',PublicRoute,Realized,false,false,false,false);
  for a:=0 to 1 do for b:=0 to 1 do begin
    if a=0 then flagA:='false' else flagA:='true';
    if b=0 then flagB:='false' else flagB:='true';
    Run('bulk'+IntToStr(a)+IntToStr(b),'begin CheckList_1.CheckAll(cbChecked,'+flagA+','+flagB+'); end.',PublicRoute,Realized,false,false,false,false);
  end;
  Run('bulk-gray','begin CheckList_1.CheckAll(cbGrayed,true,true); end.',PublicRoute,Realized,false,false,false,false);
  Run('bulk-unchecked','begin CheckList_1.CheckAll(cbUnchecked,true,true); end.',PublicRoute,Realized,false,false,false,false);
  Run('inherited','begin CheckList_1.Clear; CheckList_1.Items.Add(''Elm''); CheckList_1.Items.Add(''Fir''); CheckList_1.Items[0]:=''Oak''; CheckList_1.ItemIndex:=1; CheckList_1.Selected[0]:=true; Emit(''selected'',CheckList_1.SelCount); end.',PublicRoute,Realized,false,false,false,false);
  Run('casefold','begin checklist_1.checked[1]:=true; checklist_1.state[3]:=cbunchecked; emit(''count'',checklist_1.count); end.',PublicRoute,Realized,false,false,false,false);
  Run('register','begin Register; end.',PublicRoute,Realized,false,false,false,false);
  Run('readonly','begin CheckList_1.Count:=1; end.',PublicRoute,Realized,false,false,false,false);
  Run('onearg','begin CheckList_1.CheckAll(cbChecked); end.',PublicRoute,Realized,false,false,false,false);
  Run('noindex','begin CheckList_1.Toggle; end.',PublicRoute,Realized,false,false,false,false);
  Run('extra-property','begin CheckList_1.HeaderColor:=1; end.',PublicRoute,Realized,false,false,false,false);
  Run('bad-index-type','begin CheckList_1.Checked[''x'']:=true; end.',PublicRoute,Realized,false,false,false,false);
  Run('bad-state-type','begin CheckList_1.CheckAll(''x'',true,true); end.',PublicRoute,Realized,false,false,false,false);
  Run('bad-event-arity','procedure H(Sender: TObject); begin end; begin CheckList_1.OnItemClick:=@H; end.',PublicRoute,Realized,false,false,false,false);
  Run('bad-click-arity','procedure H(Sender: TObject;Index: Integer); begin end; begin CheckList_1.OnClickCheck:=@H; end.',PublicRoute,Realized,false,false,false,false);
  Run('events','procedure A(Sender: TObject); begin if Sender=CheckList_1 then Emit(''click-sender'',1) else Emit(''click-sender'',0); end; procedure B(Sender:TObject;Index:Integer); begin if Sender=CheckList_1 then Emit(''item-sender'',1) else Emit(''item-sender'',0); Emit(''item-index'',Index); end; begin CheckList_1.OnClickCheck:=@A; CheckList_1.OnItemClick:=@B; end.',PublicRoute,Realized,false,true,false,false);
  Run('clear-events','begin CheckList_1.OnClickCheck:=nil; CheckList_1.OnItemClick:=nil; end.',PublicRoute,Realized,false,true,false,false);
end;
var route,mode: Integer;
begin
  try
  Cases:=0; Application.Initialize; Events:=TStringList.Create;Observer:=TObserver.Create;
  try
    for route:=0 to 1 do for mode:=0 to 1 do Matrix(route=1,mode=1);
    for mode:=0 to 1 do begin
      Run('omit-runtime-classes','begin Emit(''count'',CheckList_1.Count); end.',false,mode=1,false,false,true,false);
      Run('omit-runtime-routine','begin Register; end.',false,mode=1,false,false,false,true);
    end;
    WriteLn('COMPLETE checklst cases=',Cases);
    if Cases<>100 then Halt(7);
  finally Observer.Free;Events.Free;end;
  except on E: Exception do begin WriteLn(StdErr,'FAILED: ',E.ClassName,': ',E.Message);Halt(1);end;end;
end.
