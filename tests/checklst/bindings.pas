{ SPDX-License-Identifier: GPL-3.0-or-later }
{ SPDX-FileCopyrightText: 2026 catoastro contributors }
{ Test observer: invoke registered native bindings without the unsupported arm64 script bridge. }
program checklst_bindings;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, SysUtils, StdCtrls, CheckLst, uPSRuntime, uPSI_CheckLst;
type
  TInspect = class(TPSRuntimeClass)
    function Entry(const Name: string): PClassItem;
    function Size: Integer;
  end;
  TBoolRead = procedure(Self: TCustomCheckListBox; var Value: Boolean);
  TBoolWrite = procedure(Self: TCustomCheckListBox; Value: Boolean);
  TIndexedRead = procedure(Self: TCustomCheckListBox; var Value: Boolean; const Index: Integer);
  TIndexedWrite = procedure(Self: TCustomCheckListBox; Value: Boolean; const Index: Integer);
  TStateRead = procedure(Self: TCustomCheckListBox; var Value: TCheckBoxState; const Index: Integer);
  TStateWrite = procedure(Self: TCustomCheckListBox; Value: TCheckBoxState; const Index: Integer);
  TCountRead = procedure(Self: TCustomCheckListBox; var Value: Integer);
  TClickRead = procedure(Self: TCustomCheckListBox; var Value: TNotifyEvent);
  TClickWrite = procedure(Self: TCustomCheckListBox; Value: TNotifyEvent);
  TItemRead = procedure(Self: TCustomCheckListBox; var Value: TCheckListClicked);
  TItemWrite = procedure(Self: TCustomCheckListBox; Value: TCheckListClicked);
  TToggle = procedure(Self: TCustomCheckListBox; Index: Integer);
  TAll = procedure(Self: TCustomCheckListBox; State: TCheckBoxState; AllowGrayed, AllowDisabled: Boolean);
  TSink = class
    Box: TCheckListBox;
    procedure Click(Sender: TObject);
    procedure Item(Sender: TObject; Index: Integer);
  end;
var RI: TPSRuntimeClassImporter; RC: TInspect; Box: TCheckListBox; Sink: TSink;
procedure Require(Condition: Boolean; const Message: string);
begin if not Condition then raise Exception.Create(Message); end;
function TInspect.Entry(const Name: string): PClassItem;
var i: Integer;
begin
  Result:=nil;
  for i:=0 to FClassItems.Count-1 do
    if PClassItem(FClassItems[i])^.FName=UpperCase(Name) then begin
      Require(Result=nil,'duplicate registration '+Name); Result:=PClassItem(FClassItems[i]);
    end;
  Require(Result<>nil,'missing registration '+Name);
end;
function TInspect.Size: Integer;
begin Result:=FClassItems.Count; end;
procedure TSink.Click(Sender: TObject);
begin Require(Sender=Box,'click sender'); WriteLn('EVENT click sender=box'); end;
procedure TSink.Item(Sender: TObject; Index: Integer);
begin Require(Sender=Box,'item sender'); Require(Index=2,'item index'); WriteLn('EVENT item sender=box index=',Index); end;
procedure Snapshot(const Name: string);
var i: Integer;
begin
  Write('BINDING ',Name,' count=',Box.Count,' gray=',Ord(Box.AllowGrayed));
  for i:=0 to Box.Count-1 do Write(' item',i,'=',Ord(Box.State[i]),',',Ord(Box.Checked[i]),',',Ord(Box.Header[i]),',',Ord(Box.ItemEnabled[i]));
  WriteLn;
end;
procedure Reset;
var i: Integer;
begin
  Box.AllowGrayed:=false;
  for i:=0 to 3 do begin Box.Header[i]:=false;Box.ItemEnabled[i]:=true;Box.State[i]:=cbUnchecked;end;
  Box.State[1]:=cbGrayed; Box.State[2]:=cbChecked;Box.State[3]:=cbGrayed;
  Box.Header[0]:=true;Box.ItemEnabled[2]:=false;Box.ItemEnabled[3]:=false;
end;
function NativeFlag(Kind: Integer): Boolean;
begin
  case Kind of
    1: Result:=Box.Checked[1];
    2: Result:=Box.Header[1];
    3: Result:=Box.ItemEnabled[1];
    else raise Exception.Create('unknown property test');
  end;
end;
procedure Mode(Realized: Boolean);
const Names: array[0..7] of string=('AllowGrayed','Checked','Header','ItemEnabled','State','Count','OnClickCheck','OnItemClick');
var Form: TForm; i,a,b,n: Integer; P: PClassItem; V: Boolean; S: TCheckBoxState;
  Click: TNotifyEvent; Item: TCheckListClicked;
begin
  Form:=TForm.CreateNew(nil);Box:=TCheckListBox.Create(Form);Box.Parent:=Form;Sink.Box:=Box;
  try
    for i:=0 to 3 do Box.Items.Add('Item'+IntToStr(i));
    if Realized then begin Form.Show;Box.HandleNeeded;Application.ProcessMessages;end;
    Reset;WriteLn('MODE realized=',Ord(Realized));Snapshot('initial');
    Require(RC.Size=10,'custom registration count');
    for i:=0 to High(Names) do begin
      P:=RC.Entry(Names[i]);Require(P^.b in [3,6],'property kind');Require(P^.FReadFunc<>nil,'reader');
      Require((P^.FWriteFunc<>nil)=(Names[i]<>'Count'),'writer access');
      WriteLn('REGISTER ',Names[i],' reader=1 writer=',Ord(P^.FWriteFunc<>nil));
    end;
    P:=RC.Entry('AllowGrayed');TBoolWrite(P^.FWriteFunc)(Box,true);TBoolRead(P^.FReadFunc)(Box,V);Require(V and Box.AllowGrayed,'gray binding');Snapshot('gray');
    for i:=1 to 3 do begin
      P:=RC.Entry(Names[i]);TIndexedWrite(P^.FWriteFunc)(Box,true,1);TIndexedRead(P^.FReadFunc)(Box,V,1);Require(V=NativeFlag(i),'indexed binding differs from native control');Snapshot(Names[i]);
      TIndexedWrite(P^.FWriteFunc)(Box,false,1);TIndexedRead(P^.FReadFunc)(Box,V,1);Require(V=NativeFlag(i),'indexed false binding differs from native control');
    end;
    P:=RC.Entry('State');TStateWrite(P^.FWriteFunc)(Box,cbGrayed,1);TStateRead(P^.FReadFunc)(Box,S,1);Require(S=cbGrayed,'state binding');Snapshot('state');
    P:=RC.Entry('Count');TCountRead(P^.FReadFunc)(Box,n);Require(n=4,'count binding');
    P:=RC.Entry('Toggle');Require((P^.b=0)and(P^.Ptr<>nil),'toggle method');
    Reset;for i:=1 to 3 do begin TToggle(P^.Ptr)(Box,1);Snapshot('toggle2-'+IntToStr(i));end;
    Reset;Box.AllowGrayed:=true;for i:=1 to 3 do begin TToggle(P^.Ptr)(Box,1);Snapshot('toggle3-'+IntToStr(i));end;
    P:=RC.Entry('CheckAll');Require((P^.b=0)and(P^.Ptr<>nil),'bulk method');
    for a:=0 to 1 do for b:=0 to 1 do begin Reset;TAll(P^.Ptr)(Box,cbChecked,a=1,b=1);Snapshot('bulk-'+IntToStr(a)+IntToStr(b));end;
    Reset;TAll(P^.Ptr)(Box,cbGrayed,true,true);Snapshot('bulk-gray');
    TAll(P^.Ptr)(Box,cbUnchecked,true,true);Snapshot('bulk-unchecked');
    P:=RC.Entry('OnClickCheck');TClickWrite(P^.FWriteFunc)(Box,@Sink.Click);TClickRead(P^.FReadFunc)(Box,Click);
    Require(Assigned(Click),'click readback');Click(Box);TClickWrite(P^.FWriteFunc)(Box,nil);TClickRead(P^.FReadFunc)(Box,Click);Require(not Assigned(Click),'click clear');
    P:=RC.Entry('OnItemClick');TItemWrite(P^.FWriteFunc)(Box,@Sink.Item);TItemRead(P^.FReadFunc)(Box,Item);
    Require(Assigned(Item),'item readback');Item(Box,2);TItemWrite(P^.FWriteFunc)(Box,nil);TItemRead(P^.FReadFunc)(Box,Item);Require(not Assigned(Item),'item clear');
    Box.Clear;P:=RC.Entry('CheckAll');TAll(P^.Ptr)(Box,cbChecked,true,true);Snapshot('empty');
  finally Form.Free;Sink.Box:=nil;Box:=nil;Application.ProcessMessages;end;
end;
begin
  try
  Application.Initialize;RI:=TPSRuntimeClassImporter.Create;Sink:=TSink.Create;
  try
    RIRegister_CheckLst(RI);RC:=TInspect(RI.FindClass('TCustomCheckListBox'));
    Require(RC<>nil,'custom class');Require(RI.FindClass('TCheckListBox')<>nil,'published class');
    Mode(false);Mode(true);WriteLn('COMPLETE native-bindings modes=2');
  finally Sink.Free;RI.Free;end;
  except on E: Exception do begin WriteLn(StdErr,'FAILED: ',E.ClassName,': ',E.Message);Halt(1);end;end;
end.
