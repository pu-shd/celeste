// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_swift_toolbar;

{ SwiftUI search box, time step and time unit controls for the macOS toolbars.

  Each SwiftUI control lives in a Pascal host panel that the toolbar editor places like
  any other toolbar control. The original Pascal controls stay hidden and remain the
  source of truth: Celeste pushes their values here, and user edits come back through
  the OnSearch, OnTimeStep and OnTimeUnit events. Without the Swift object, for
  example in native tools, CreateSwiftToolbarControls returns nil and the Pascal
  controls stay in use. }

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, CocoaAll;

type
  TToolbarTextEvent = procedure(const Text: string) of object;
  TToolbarValueEvent = procedure(Value: Integer) of object;

  { A panel that shows one SwiftUI view, sized to the toolbar row so the control
    sits in the vertical centre of the row. }
  TSwiftHostPanel = class(TPanel)
  private
    FContent: NSView;
    procedure AttachContent;
  protected
    procedure CreateWnd; override;
    procedure DestroyWnd; override;
  public
    constructor CreateWithContent(AOwner: TComponent; AContent: NSView);
    destructor Destroy; override;
    property Content: NSView read FContent;
  end;

  TSwiftToolbarControls = class
  private
    FHosts: TComponent;
    FModel: NSObject;
    FTarget: NSObject;
    FSearchHost: TSwiftHostPanel;
    FTimeStepHost: TSwiftHostPanel;
    FTimeUnitHost: TSwiftHostPanel;
  public
    OnSearch: TToolbarTextEvent;
    OnTimeStep: TToolbarValueEvent;
    OnTimeUnit: TToolbarValueEvent;
    destructor Destroy; override;
    procedure SetHistory(Items: TStrings);
    procedure SetTimeStep(Value: Integer);
    procedure SetTimeUnits(Items: TStrings; Selected: Integer);
    procedure SetRowHeight(RowHeight: Integer);
    procedure EndStepEditing;
    { For tests: act as the user would. }
    procedure SubmitSearch(const Text: string);
    procedure StepBy(Delta: Integer);
    procedure SelectUnit(Index: Integer);
    property SearchHost: TSwiftHostPanel read FSearchHost;
    property TimeStepHost: TSwiftHostPanel read FTimeStepHost;
    property TimeUnitHost: TSwiftHostPanel read FTimeUnitHost;
    { The Swift model (CDCToolbarModel) behind the controls. A window's native
      toolbar makes its own views of the same controls from it. }
    property Model: NSObject read FModel;
  end;

{ Create the three SwiftUI controls in hidden host panels parented to AParent.
  The toolbar editor finds controls by component name, so each host takes the name
  of the Pascal control it replaces. The hosts have their own owner, so these names
  do not clash with the Pascal controls. Returns nil when the Swift object is not
  linked in. }
function CreateSwiftToolbarControls(AParent: TWinControl;
  const SearchName, StepName, UnitName: string;
  const SearchPrompt, SearchHelp, StepHelp, UnitHelp: string;
  SearchWidth, StepWidth, UnitWidth, RowHeight: Integer): TSwiftToolbarControls;

implementation

uses CocoaPrivate;

type
  TCelesteToolbarActions = objcprotocol external name 'CDCToolbarActions' (NSObjectProtocol)
    procedure search(Text: NSString); message 'search:';
    procedure timeStepChanged(Step: NSInteger); message 'timeStepChanged:';
    procedure timeUnitChanged(Index: NSInteger); message 'timeUnitChanged:';
  end;

  TCelesteToolbarModel = objcclass external name 'CDCToolbarModel' (NSObject)
    class function makeWithActions_searchPrompt_searchHelp_stepHelp_unitHelp(
      Actions: TCelesteToolbarActions; SearchPrompt, SearchHelp, StepHelp,
      UnitHelp: NSString): TCelesteToolbarModel;
      message 'makeWithActions:searchPrompt:searchHelp:stepHelp:unitHelp:';
    function searchView: NSView; message 'searchView';
    function timeStepView: NSView; message 'timeStepView';
    function timeUnitView: NSView; message 'timeUnitView';
    procedure setHistory(Items: NSArray); message 'setHistory:';
    procedure setTimeStep(Step: NSInteger); message 'setTimeStep:';
    procedure setUnits_selected(Items: NSArray; Selected: NSInteger);
      message 'setUnits:selected:';
    procedure endStepEditing; message 'endStepEditing';
    procedure submit(Text: NSString); message 'submit:';
    procedure stepBy(Delta: NSInteger); message 'stepBy:';
    procedure selectUnit(Index: NSInteger); message 'selectUnit:';
  end;
  TCelesteToolbarModelClass = class of TCelesteToolbarModel;

  TToolbarTarget = objcclass(NSObject, TCelesteToolbarActions)
  public
    Owner: TSwiftToolbarControls;
    procedure search(Text: NSString); message 'search:';
    procedure timeStepChanged(Step: NSInteger); message 'timeStepChanged:';
    procedure timeUnitChanged(Index: NSInteger); message 'timeUnitChanged:';
  end;

function Str(const S: string): NSString;
begin
  Result := NSString.stringWithUTF8String(PChar(S));
end;

function StringArray(Items: TStrings): NSArray;
var
  Values: NSMutableArray;
  I: Integer;
begin
  Values := NSMutableArray.arrayWithCapacity(Items.Count);
  for I := 0 to Items.Count - 1 do
    Values.addObject(Str(Items[I]));
  Result := Values;
end;

{ TToolbarTarget }

procedure TToolbarTarget.search(Text: NSString);
begin
  if Assigned(Owner) and Assigned(Owner.OnSearch) then
    Owner.OnSearch(Text.UTF8String);
end;

procedure TToolbarTarget.timeStepChanged(Step: NSInteger);
begin
  if Assigned(Owner) and Assigned(Owner.OnTimeStep) then
    Owner.OnTimeStep(Step);
end;

procedure TToolbarTarget.timeUnitChanged(Index: NSInteger);
begin
  if Assigned(Owner) and Assigned(Owner.OnTimeUnit) then
    Owner.OnTimeUnit(Index);
end;

{ TSwiftHostPanel }

constructor TSwiftHostPanel.CreateWithContent(AOwner: TComponent; AContent: NSView);
begin
  inherited Create(AOwner);
  // Hosts take the names of Pascal controls; never show the name behind the view.
  ControlStyle := ControlStyle - [csSetCaption];
  BevelOuter := bvNone;
  Caption := '';
  FContent := AContent;
  FContent.retain;
end;

destructor TSwiftHostPanel.Destroy;
begin
  inherited Destroy;
  if FContent <> nil then
    FContent.release;
  FContent := nil;
end;

procedure TSwiftHostPanel.AttachContent;
var
  Container: NSView;
begin
  Container := NSObject(Handle).lclContentView;
  if (Container = nil) or (FContent = nil) then
    Exit;
  FContent.setFrame(Container.bounds);
  Container.addSubview(FContent);
end;

procedure TSwiftHostPanel.CreateWnd;
begin
  inherited CreateWnd;
  AttachContent;
end;

procedure TSwiftHostPanel.DestroyWnd;
begin
  // Keep the SwiftUI view for the next handle, for example after reparenting.
  if FContent <> nil then
    FContent.removeFromSuperview;
  inherited DestroyWnd;
end;

{ TSwiftToolbarControls }

destructor TSwiftToolbarControls.Destroy;
begin
  if FTarget <> nil then
    TToolbarTarget(FTarget).Owner := nil;
  FHosts.Free;
  FModel.release;
  FTarget.release;
  inherited Destroy;
end;

procedure TSwiftToolbarControls.SetHistory(Items: TStrings);
begin
  TCelesteToolbarModel(FModel).setHistory(StringArray(Items));
end;

procedure TSwiftToolbarControls.SetTimeStep(Value: Integer);
begin
  TCelesteToolbarModel(FModel).setTimeStep(Value);
end;

procedure TSwiftToolbarControls.SetTimeUnits(Items: TStrings; Selected: Integer);
begin
  TCelesteToolbarModel(FModel).setUnits_selected(StringArray(Items), Selected);
end;

procedure TSwiftToolbarControls.SetRowHeight(RowHeight: Integer);
begin
  FSearchHost.Height := RowHeight;
  FTimeStepHost.Height := RowHeight;
  FTimeUnitHost.Height := RowHeight;
end;

procedure TSwiftToolbarControls.EndStepEditing;
begin
  TCelesteToolbarModel(FModel).endStepEditing;
end;

procedure TSwiftToolbarControls.SubmitSearch(const Text: string);
begin
  TCelesteToolbarModel(FModel).submit(Str(Text));
end;

procedure TSwiftToolbarControls.StepBy(Delta: Integer);
begin
  TCelesteToolbarModel(FModel).stepBy(Delta);
end;

procedure TSwiftToolbarControls.SelectUnit(Index: Integer);
begin
  TCelesteToolbarModel(FModel).selectUnit(Index);
end;

function CreateSwiftToolbarControls(AParent: TWinControl;
  const SearchName, StepName, UnitName: string;
  const SearchPrompt, SearchHelp, StepHelp, UnitHelp: string;
  SearchWidth, StepWidth, UnitWidth, RowHeight: Integer): TSwiftToolbarControls;
var
  ModelClass: TCelesteToolbarModelClass;
  Model: TCelesteToolbarModel;
  Target: TToolbarTarget;
  Toolbar: TSwiftToolbarControls;

  function Host(Content: NSView; const HostName: string; Width: Integer): TSwiftHostPanel;
  begin
    Result := TSwiftHostPanel.CreateWithContent(Toolbar.FHosts, Content);
    Result.Name := HostName;
    Result.SetBounds(0, 0, Width, RowHeight);
    // The toolbar editor narrows the Pascal search box; keep the SwiftUI width.
    Result.Constraints.MinWidth := Width;
    Result.Parent := AParent;
  end;

begin
  Result := nil;
  // Native tools reuse these units without linking the Swift object.
  ModelClass := TCelesteToolbarModelClass(NSClassFromString(Str('CDCToolbarModel')));
  if ModelClass = nil then
    Exit;
  Target := TToolbarTarget.alloc.init;
  Model := ModelClass.makeWithActions_searchPrompt_searchHelp_stepHelp_unitHelp(
    TCelesteToolbarActions(Target), Str(SearchPrompt), Str(SearchHelp), Str(StepHelp),
    Str(UnitHelp));
  Model.retain;
  Toolbar := TSwiftToolbarControls.Create;
  Toolbar.FHosts := TComponent.Create(nil);
  Target.Owner := Toolbar;
  Toolbar.FTarget := Target;
  Toolbar.FModel := Model;
  Toolbar.FSearchHost := Host(Model.searchView, SearchName, SearchWidth);
  Toolbar.FTimeStepHost := Host(Model.timeStepView, StepName, StepWidth);
  Toolbar.FTimeUnitHost := Host(Model.timeUnitView, UnitName, UnitWidth);
  Result := Toolbar;
end;

end.
