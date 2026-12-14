// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program SetupPages;

{ On macOS the Language and Server pages of Setup > General moved to the
  Settings window. The All configuration tree hides their nodes instead of
  removing them, so upstream changes still merge and other systems keep the
  pages. This builds the tree's General section as Setup does and checks:
  - the two nodes are hidden and the other General pages are numbered again;
  - a section heading, Next, Previous and a remembered page land only on
    pages that are shown, and never on a hidden one;
  - with nothing hidden, navigation lands where the tree's own code did. }

{$mode objfpc}{$H+}

uses Interfaces, Forms, ComCtrls, SysUtils, cu_setup_pages;

var
  Checks: Integer = 0;

procedure Check(Condition: Boolean; const Description: string);
begin
  if not Condition then
  begin
    WriteLn(StdErr, 'FAILED: ', Description);
    Halt(1);
  end;
  Inc(Checks);
end;

function BuildTree(Form: TForm): TTreeView;
var
  General, Date: TTreeNode;
begin
  Result := TTreeView.Create(Form);
  Result.Parent := Form;
  General := Result.Items.Add(nil, '1- General');
  Result.Items.AddChild(General, '1- Language');
  Result.Items.AddChild(General, '2- Telescope');
  Result.Items.AddChild(General, '3- General');
  Result.Items.AddChild(General, '4- Server');
  Result.Items.AddChild(General, '5- SAMP');
  Date := Result.Items.Add(nil, '2- Date/Time');
  Result.Items.AddChild(Date, '1- Date/Time');
  Result.Items.AddChild(Date, '2- Time simulation');
end;

var
  Form: TForm;
  Tree: TTreeView;
  General: TTreeNode;
begin
  Application.Initialize;
  Form := TForm.CreateNew(nil);
  try
    // Nothing hidden: the tree's own navigation is unchanged.
    Tree := BuildTree(Form);
    General := Tree.Items[0];
    Check(ShownSetupNode(General, True) = General.Items[0],
      'a section heading opens its first page, as before');
    Check(ShownSetupNode(Tree.Items[3], True) = Tree.Items[3], 'a shown page stays put');
    Check(ShownSetupNode(Tree.Items[6], False) = General.Items[4],
      'Previous from a section heading goes to the page before it, as before');
    Check(ShownSetupNode(Tree.Items[0], False) = nil, 'nothing comes before the first page');
    Tree.Free;

    Tree := BuildTree(Form);
    General := Tree.Items[0];
    HideMovedSetupPages(Tree);
    Check(not General.Items[0].Visible and not General.Items[3].Visible,
      'the Language and Server pages are hidden');
    Check(General.Items[1].Visible and General.Items[2].Visible and General.Items[4].Visible,
      'Telescope, General and SAMP stay');
    Check(General.Count = 5, 'no page is removed, so Setup''s page numbers still hold');
    Check((General.Items[1].Text = '1- Telescope') and (General.Items[2].Text = '2- General') and
      (General.Items[4].Text = '3- SAMP'), 'the shown General pages are numbered again');
    Check((General.Text = '1- General') and (Tree.Items[7].Text = '1- Date/Time'),
      'other sections keep their numbers');
    Check(ShownSetupNode(General, True) = General.Items[1],
      'the General heading opens Telescope, not the hidden Language page');
    Check(ShownSetupNode(General.Items[0], True) = General.Items[1],
      'a remembered Language page opens Telescope instead');
    Check(ShownSetupNode(General.Items[3], True) = General.Items[4],
      'Next skips the hidden Server page');
    Check(ShownSetupNode(General.Items[3], False) = General.Items[2],
      'Previous skips the hidden Server page');
    Check(ShownSetupNode(General.Items[0], False) = nil,
      'Previous from Telescope has no page before it');
    Check(ShownSetupNode(Tree.Items[6], True) = Tree.Items[7],
      'Next from SAMP goes on to the next section''s first page');

    // Setup sets the captions again when the language changes.
    General.Items[1].Text := '2- Telescope';
    General.Items[2].Text := '3- General';
    General.Items[4].Text := '5- SAMP';
    HideMovedSetupPages(Tree);
    Check((General.Items[1].Text = '1- Telescope') and (General.Items[4].Text = '3- SAMP'),
      'numbering holds after the captions are set again');
  finally
    Form.Free;
  end;
  WriteLn('PASS: ', Checks, ' setup page checks');
end.
