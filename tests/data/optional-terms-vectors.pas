// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program OptionalTermsVectors;
{$mode objfpc}{$H+}{$codepage utf8}
uses Interfaces, Forms, Controls, StdCtrls, Classes, SysUtils,
     cu_branding, cu_optionalstars, cu_optionalstars_ui;
type TDecider = class
  Accept: Boolean;
  Current: TForm; Error: String;
  procedure Shown(Sender: TObject);
  procedure Decide(Data: PtrInt);
end;
var Decider: TDecider; Dialog: TForm; Checks, I: Integer; ResultCode: Integer;
procedure Require(Value: Boolean; const Description: String);
begin
  if not Value then raise Exception.Create(Description);
  Inc(Checks);
end;
procedure TDecider.Shown(Sender: TObject);
begin
  Current := TForm(Sender);
  Application.QueueAsyncCall(@Decide, 0);
end;
procedure TDecider.Decide(Data: PtrInt);
var Form: TForm; Memo: TMemo; Yes, No: TButton;
begin
  Form := Current;
  try
  Memo := TMemo(Form.FindComponent('HipTerms'));
  Yes := TButton(Form.FindComponent('AcceptHipTerms'));
  No := TButton(Form.FindComponent('DeclineHipTerms'));
  Require(Form.Visible and Memo.Visible and Memo.ReadOnly, 'Actual readable terms dialog visible');
  Require(Pos(ProductName, Form.Caption) > 0, 'Canonical product caption');
  if Pos(OptionalHipTerms, Memo.Text) = 0 then begin
    WriteLn('TERMS EXPECTED: ', OptionalHipTerms);
    WriteLn('TERMS ACTUAL: ', Memo.Text); Flush(Output);
  end;
  Require(Pos(OptionalHipTerms, Memo.Text) > 0, 'Exact complete ESA limitation, citation and link visible');
  Require(No.Default and No.Cancel and not Yes.Default, 'Decline is default and cancel');
  Require((Yes.ModalResult = mrYes) and (No.ModalResult = mrNo), 'Explicit consent actions');
  Require(Assigned(TButton(Form.FindComponent('HipLicenseLink')).OnClick), 'License link is actionable');
  if Accept then Yes.Click else No.Click;
  Require((Accept and (Form.ModalResult = mrYes)) or
    (not Accept and (Form.ModalResult = mrNo)), 'Actual button updates the modal decision');
  except on E: Exception do begin
    Error := E.Message;
    Form.ModalResult := mrNo;
  end; end;
end;
begin
  try
    Require(ParamCount = 1, 'Expected pinned legal declaration');
    LoadOptionalHipMetadata(ParamStr(1));
    WriteLn('TERMS: initialize'); Flush(Output);
    Application.Initialize;
    Decider := TDecider.Create;
    try
      for I := 0 to 1 do begin
        Decider.Accept := I = 1; Decider.Error := '';
        WriteLn('TERMS: phase=', I); Flush(Output);
        Dialog := CreateHipTermsDialog(nil);
        try
          Dialog.OnShow := @Decider.Shown;
          ResultCode := Dialog.ShowModal;
          Require(Decider.Error = '', 'Queued widget checks: ' + Decider.Error);
          Require((Decider.Accept and (ResultCode = mrYes)) or
            (not Decider.Accept and (ResultCode = mrNo)), 'Actual widget action returns the selected decision');
        finally Dialog.Free; end;
      end;
      WriteLn('PASS: optional actual terms widget checks=', Checks);
    finally Decider.Free; end;
  except on E: Exception do begin WriteLn(StdErr, 'FAILED: ', E.Message); Halt(1); end; end;
end.
