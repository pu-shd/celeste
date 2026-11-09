{ Modified by catoastro contributors, 2026. }
{ SPDX-License-Identifier: GPL-3.0-or-later }
{ SPDX-FileCopyrightText: 2026 catoastro contributors }

unit upsi_checklst;

{$mode objfpc}{$H+}

interface

uses
  uPSCompiler, uPSRuntime, uPSComponent;

type
  TPSImport_CheckLst = class(TPSPlugin)
  public
    procedure CompileImport1(CompExec: TPSScript); override;
    procedure ExecImport1(CompExec: TPSScript;
      const ri: TPSRuntimeClassImporter); override;
  end;

procedure SIRegister_TCustomCheckListBox(CL: TPSPascalCompiler);
procedure SIRegister_TCheckListBox(CL: TPSPascalCompiler);
procedure SIRegister_CheckLst(CL: TPSPascalCompiler);
procedure RIRegister_TCustomCheckListBox(CL: TPSRuntimeClassImporter);
procedure RIRegister_TCheckListBox(CL: TPSRuntimeClassImporter);
procedure RIRegister_CheckLst(CL: TPSRuntimeClassImporter);
procedure RIRegister_CheckLst_Routines(S: TPSExec);
procedure Register;

implementation

uses
  Classes, StdCtrls, CheckLst;

procedure SIRegister_TCustomCheckListBox(CL: TPSPascalCompiler);
var
  Checklist: TPSCompileTimeClass;
begin
  Checklist := CL.AddClassN(CL.FindClass('TCustomListBox'),
    'TCustomCheckListBox');
  Checklist.RegisterMethod('procedure Toggle(AIndex: Integer)');
  Checklist.RegisterMethod('procedure CheckAll(AState: TCheckBoxState; '
    + 'aAllowGrayed: Boolean; aAllowDisabled: Boolean)');
  Checklist.RegisterProperty('AllowGrayed', 'Boolean', iptRW);
  Checklist.RegisterProperty('Checked', 'Boolean Integer', iptRW);
  Checklist.RegisterProperty('Header', 'Boolean Integer', iptRW);
  Checklist.RegisterProperty('ItemEnabled', 'Boolean Integer', iptRW);
  Checklist.RegisterProperty('State', 'TCheckBoxState Integer', iptRW);
  Checklist.RegisterProperty('Count', 'Integer', iptR);
  Checklist.RegisterProperty('OnClickCheck', 'TNotifyEvent', iptRW);
  Checklist.RegisterProperty('OnItemClick', 'TCheckListClicked', iptRW);
end;

procedure SIRegister_TCheckListBox(CL: TPSPascalCompiler);
begin
  CL.AddClassN(CL.FindClass('TCustomCheckListBox'), 'TCheckListBox');
end;

procedure SIRegister_CheckLst(CL: TPSPascalCompiler);
begin
  CL.AddTypeS('TCheckListClicked',
    'procedure(Sender: TObject; Index: Integer)');
  SIRegister_TCustomCheckListBox(CL);
  SIRegister_TCheckListBox(CL);
  CL.AddDelphiFunction('procedure Register');
end;

{ Property helpers use Pascal Script's receiver, value, index ABI.
  LCL owns all state, validation, notifications and widgetset behavior. }

procedure ReadAllowGrayed(Box: TCustomCheckListBox; var Value: Boolean);
begin
  Value := Box.AllowGrayed;
end;

procedure WriteAllowGrayed(Box: TCustomCheckListBox; Value: Boolean);
begin
  Box.AllowGrayed := Value;
end;

procedure ReadChecked(Box: TCustomCheckListBox; var Value: Boolean;
  Index: Integer);
begin
  Value := Box.Checked[Index];
end;

procedure WriteChecked(Box: TCustomCheckListBox; Value: Boolean;
  Index: Integer);
begin
  Box.Checked[Index] := Value;
end;

procedure ReadHeader(Box: TCustomCheckListBox; var Value: Boolean;
  Index: Integer);
begin
  Value := Box.Header[Index];
end;

procedure WriteHeader(Box: TCustomCheckListBox; Value: Boolean;
  Index: Integer);
begin
  Box.Header[Index] := Value;
end;

procedure ReadItemEnabled(Box: TCustomCheckListBox; var Value: Boolean;
  Index: Integer);
begin
  Value := Box.ItemEnabled[Index];
end;

procedure WriteItemEnabled(Box: TCustomCheckListBox; Value: Boolean;
  Index: Integer);
begin
  Box.ItemEnabled[Index] := Value;
end;

procedure ReadState(Box: TCustomCheckListBox; var Value: TCheckBoxState;
  Index: Integer);
begin
  Value := Box.State[Index];
end;

procedure WriteState(Box: TCustomCheckListBox; Value: TCheckBoxState;
  Index: Integer);
begin
  Box.State[Index] := Value;
end;

procedure ReadCount(Box: TCustomCheckListBox; var Value: Integer);
begin
  Value := Box.Count;
end;

procedure ReadClickEvent(Box: TCustomCheckListBox; var Value: TNotifyEvent);
begin
  Value := Box.OnClickCheck;
end;

procedure WriteClickEvent(Box: TCustomCheckListBox; Value: TNotifyEvent);
begin
  Box.OnClickCheck := Value;
end;

procedure ReadItemEvent(Box: TCustomCheckListBox; var Value: TCheckListClicked);
begin
  Value := Box.OnItemClick;
end;

procedure WriteItemEvent(Box: TCustomCheckListBox; Value: TCheckListClicked);
begin
  Box.OnItemClick := Value;
end;

procedure RIRegister_TCustomCheckListBox(CL: TPSRuntimeClassImporter);
var
  Checklist: TPSRuntimeClass;
begin
  Checklist := CL.Add(TCustomCheckListBox);
  Checklist.RegisterMethod(@TCustomCheckListBox.Toggle, 'Toggle');
  Checklist.RegisterMethod(@TCustomCheckListBox.CheckAll, 'CheckAll');
  Checklist.RegisterPropertyHelper(@ReadAllowGrayed, @WriteAllowGrayed,
    'AllowGrayed');
  Checklist.RegisterPropertyHelper(@ReadChecked, @WriteChecked, 'Checked');
  Checklist.RegisterPropertyHelper(@ReadHeader, @WriteHeader, 'Header');
  Checklist.RegisterPropertyHelper(@ReadItemEnabled, @WriteItemEnabled,
    'ItemEnabled');
  Checklist.RegisterPropertyHelper(@ReadState, @WriteState, 'State');
  Checklist.RegisterPropertyHelper(@ReadCount, nil, 'Count');
  Checklist.RegisterPropertyHelper(@ReadClickEvent, @WriteClickEvent,
    'OnClickCheck');
  Checklist.RegisterPropertyHelper(@ReadItemEvent, @WriteItemEvent,
    'OnItemClick');
end;

procedure RIRegister_TCheckListBox(CL: TPSRuntimeClassImporter);
begin
  CL.Add(TCheckListBox);
end;

procedure RIRegister_CheckLst(CL: TPSRuntimeClassImporter);
begin
  RIRegister_TCustomCheckListBox(CL);
  RIRegister_TCheckListBox(CL);
end;

procedure RIRegister_CheckLst_Routines(S: TPSExec);
begin
  S.RegisterDelphiFunction(@Register, 'Register', cdRegister);
end;

procedure TPSImport_CheckLst.CompileImport1(CompExec: TPSScript);
begin
  SIRegister_CheckLst(CompExec.Comp);
end;

procedure TPSImport_CheckLst.ExecImport1(CompExec: TPSScript;
  const ri: TPSRuntimeClassImporter);
begin
  RIRegister_CheckLst(ri);
  RIRegister_CheckLst_Routines(CompExec.Exec);
end;

procedure Register;
begin
  RegisterComponents('Pascal Script', [TPSImport_CheckLst]);
end;

end.
