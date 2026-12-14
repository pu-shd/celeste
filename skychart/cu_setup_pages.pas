// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_setup_pages;

{ Pages of the Setup window that the macOS Settings window has taken over.

  On macOS the Language and Server pages of Setup > General live in Settings
  (General and Network panes). Setup keeps them for other systems and only
  hides them on macOS, so upstream changes still merge and Linux keeps every
  page. The All configuration tree hides their nodes and numbers the rest
  again; ShownSetupNode keeps the tree's own navigation (a section heading,
  Next, Previous and the remembered page) on pages that are shown. With no
  hidden node it returns what the tree returned before. }

{$mode objfpc}{$H+}

interface

uses ComCtrls;

{ Hides the Setup tree nodes of the pages that macOS Settings shows, and
  numbers the remaining General pages 1-, 2-, ... again. Call it after the
  tree's captions are set. }
procedure HideMovedSetupPages(Tree: TTreeView);

{ Node itself when it is a shown page; otherwise the nearest shown page
  after it (Forward) or before it. Section headings are skipped. Nil when
  there is none. }
function ShownSetupNode(Node: TTreeNode; Forward: Boolean): TTreeNode;

implementation

uses SysUtils;

const
  { Children of the General section: 0 Language, 1 Telescope, 2 General,
    3 Server, 4 SAMP. }
  LanguagePage = 0;
  ServerPage = 3;

procedure NumberShownChildren(Section: TTreeNode);
var
  Child: TTreeNode;
  Number, Dash: Integer;
begin
  Number := 0;
  Child := Section.GetFirstChild;
  while Child <> nil do
  begin
    if Child.Visible then
    begin
      Inc(Number);
      Dash := Pos('- ', Child.Text);
      if Dash > 0 then
        Child.Text := IntToStr(Number) + Copy(Child.Text, Dash, MaxInt);
    end;
    Child := Child.GetNextSibling;
  end;
end;

procedure HideMovedSetupPages(Tree: TTreeView);
var
  General: TTreeNode;
begin
  if (Tree = nil) or (Tree.Items.Count = 0) then Exit;
  General := Tree.Items[0];
  if General.Count <= ServerPage then Exit;
  General.Items[LanguagePage].Visible := False;
  General.Items[ServerPage].Visible := False;
  NumberShownChildren(General);
end;

function ShownSetupNode(Node: TTreeNode; Forward: Boolean): TTreeNode;
begin
  Result := Node;
  while (Result <> nil) and ((Result.Level = 0) or not Result.Visible) do
    if Forward then
      Result := Result.GetNext
    else
      Result := Result.GetPrev;
end;

end.
