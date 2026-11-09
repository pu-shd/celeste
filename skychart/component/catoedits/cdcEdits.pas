// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
unit cdcEdits;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Controls, StdCtrls;

type
  TNumericType = (ntGeneral, ntExponent, ntFixed);

  TRightEdit = class(TCustomEdit)
  public
    constructor Create(AOwner: TComponent); override;
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: Integer); override;
  published
    property BorderStyle;
    property Color;
    property Constraints;
    property Cursor;
    property DragMode;
    property Enabled;
    property Font;
    property Height;
    property HelpContext;
    property Hint;
    property Left;
    property MaxLength;
    property Name;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ReadOnly;
    property ShowHint;
    property TabOrder;
    property Tag;
    property Top;
    property Visible;
    property Width;
    property CharCase;
    property DragCursor;
    property Anchors;
    property AnchorSideLeft;
    property AnchorSideTop;
    property AnchorSideRight;
    property AnchorSideBottom;
    property OnChange;
    property OnClick;
    property OnDblClick;
    property OnDragDrop;
    property OnDragOver;
    property OnEndDrag;
    property OnEnter;
    property OnKeyDown;
    property OnKeyPress;
    property OnKeyUp;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
  end;

  TLongEdit = class(TRightEdit)
  private
    { Raw numeric state is independent of Text until an explicit numeric read. }
    FNumber, FMinimum, FMaximum: LongInt;
    FClientExit: TNotifyEvent;
    function GetValue: LongInt;
    function Limit(const Number: LongInt): LongInt;
    function GetAsString: string;
    procedure SetValue(const Number: LongInt);
    procedure SetAsString(const S: string);
    procedure SetMinimum(const Number: LongInt);
    procedure SetMaximum(const Number: LongInt);
    procedure RefreshHint;
    procedure ValidateExit(Sender: TObject);
    function GetAsInteger: Integer;
    procedure SetAsInteger(const Number: Integer);
    function GetAsWord: Word;
    procedure SetAsWord(const Number: Word);
    function GetAsByte: Byte;
    procedure SetAsByte(const Number: Byte);
  protected
    procedure KeyPress(var Key: Char); override;
  public
    constructor Create(AOwner: TComponent); override;
    property AsString: string read GetAsString write SetAsString;
    property AsInteger: Integer read GetAsInteger write SetAsInteger;
    property AsWord: Word read GetAsWord write SetAsWord;
    property AsByte: Byte read GetAsByte write SetAsByte;
  published
    property Value: LongInt read GetValue write SetValue;
    property MinValue: LongInt read FMinimum write SetMinimum default 0;
    property MaxValue: LongInt read FMaximum write SetMaximum default 0;
    property OnExit: TNotifyEvent read FClientExit write FClientExit;
  end;

  TFloatEdit = class(TRightEdit)
  private
    FDecimals, FDigits: Word;
    FNumericType: TNumericType;
    { Formatting/bound setters use retained state without parsing pending Text. }
    FNumber, FMinimum, FMaximum: Extended;
    FClientExit: TNotifyEvent;
    function GetValue: Extended;
    function Limit(const Number: Extended): Extended;
    function GetAsString: string;
    procedure SetValue(const Number: Extended);
    procedure SetAsString(const S: string);
    procedure SetMinimum(const Number: Extended);
    procedure SetMaximum(const Number: Extended);
    procedure RefreshHint;
    procedure ValidateExit(Sender: TObject);
    function GetAsDouble: Double;
    procedure SetAsDouble(const Number: Double);
    function GetAsSingle: Single;
    procedure SetAsSingle(const Number: Single);
    function GetAsReal: Real;
    procedure SetAsReal(const Number: Real);
    procedure SetDecimals(const Number: Word);
    procedure SetDigits(const Number: Word);
    procedure SetNumericType(const Kind: TNumericType);
    procedure Render;
  protected
    procedure KeyPress(var Key: Char); override;
  public
    constructor Create(AOwner: TComponent); override;
    property AsString: string read GetAsString write SetAsString;
    property AsDouble: Double read GetAsDouble write SetAsDouble;
    property AsSingle: Single read GetAsSingle write SetAsSingle;
    property AsReal: Real read GetAsReal write SetAsReal;
  published
    property Value: Extended read GetValue write SetValue;
    property MinValue: Extended read FMinimum write SetMinimum;
    property MaxValue: Extended read FMaximum write SetMaximum;
    property OnExit: TNotifyEvent read FClientExit write FClientExit;
    property Decimals: Word read FDecimals write SetDecimals default 1;
    property Digits: Word read FDigits write SetDigits default 12;
    property NumericType: TNumericType read FNumericType write SetNumericType default ntGeneral;
  end;

procedure Register;

implementation
uses LCLIntf;

constructor TRightEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Align := alNone;
  Text := '';
end;

procedure TRightEdit.SetBounds(ALeft, ATop, AWidth, AHeight: Integer);
begin
  inherited SetBounds(ALeft, ATop, AWidth, AHeight);
end;

constructor TLongEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  TRightEdit(Self).OnExit := @ValidateExit;
  Text := '0';
end;

function TLongEdit.Limit(const Number: LongInt): LongInt;
begin
  Result := Number;
  if FMinimum = FMaximum then Exit;
  if Number < FMinimum then Result := FMinimum
  else if Number > FMaximum then Result := FMaximum;
end;

function TLongEdit.GetValue: LongInt;
begin
  FNumber := StrToIntDef(Text, 0);
  Result := Limit(FNumber);
end;

procedure TLongEdit.SetValue(const Number: LongInt);
begin
  FNumber := Number;
  Text := IntToStr(FNumber);
end;

function TLongEdit.GetAsString: string;
begin
  Result := Text;
end;

procedure TLongEdit.SetAsString(const S: string);
begin
  SetValue(Limit(StrToIntDef(S, 0)));
end;

procedure TLongEdit.RefreshHint;
begin
  ShowHint := FMinimum <> FMaximum;
  if ShowHint then Hint := IntToStr(FMinimum) + '..' + IntToStr(FMaximum)
  else Hint := '';
end;

procedure TLongEdit.SetMinimum(const Number: LongInt);
begin
  if FMinimum <> Number then begin
    FMinimum := Number;
    if FNumber < Number then FNumber := Number;
    Text := IntToStr(FNumber);
  end;
  RefreshHint;
end;

procedure TLongEdit.SetMaximum(const Number: LongInt);
begin
  if FMaximum <> Number then begin
    FMaximum := Number;
    if FNumber > Number then FNumber := Number;
    Text := IntToStr(FNumber);
  end;
  RefreshHint;
end;

function TLongEdit.GetAsInteger: Integer;
begin
  if (Text <> '') and (Text <> '-') then FNumber := StrToIntDef(Text, 0);
  if (FNumber >= -32768) and (FNumber <= 32767) then Result := FNumber
  else Result := 0;
end;

procedure TLongEdit.SetAsInteger(const Number: Integer);
begin
  SetValue(Number);
end;

function TLongEdit.GetAsWord: Word;
begin
  if (Text <> '') and (Text <> '-') then FNumber := StrToIntDef(Text, 0);
  if (FNumber >= 0) and (FNumber <= 65535) then Result := FNumber
  else Result := 0;
end;

procedure TLongEdit.SetAsWord(const Number: Word);
begin
  SetValue(Number);
end;

function TLongEdit.GetAsByte: Byte;
begin
  if (Text <> '') and (Text <> '-') then FNumber := StrToIntDef(Text, 0);
  if (FNumber >= 0) and (FNumber <= 255) then Result := FNumber
  else Result := 0;
end;

procedure TLongEdit.SetAsByte(const Number: Byte);
begin
  SetValue(Number);
end;

procedure TLongEdit.KeyPress(var Key: Char);
begin
  if (Key in [#0..#20, '0'..'9', '-']) then inherited KeyPress(Key)
  else begin
    Key := #0;
    Beep;
  end;
end;

procedure TLongEdit.ValidateExit(Sender: TObject);
var Candidate: LongInt;
    Rejected: Boolean;
begin
  Candidate := StrToIntDef(Text, 0);
  Rejected := ((FMinimum <> 0) or (FMaximum <> 0)) and
    ((Candidate < FMinimum) or (Candidate > FMaximum));
  if Rejected then begin
    if Candidate < FMinimum then Text := IntToStr(FMinimum)
    else Text := IntToStr(FMaximum);
    Beep;
    SelectAll;
    SetFocus;
    Exit;
  end;
  SetValue(Candidate);
  if Assigned(FClientExit) then FClientExit(Self);
end;

constructor TFloatEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  TRightEdit(Self).OnExit := @ValidateExit;
  FDecimals := 1;
  FDigits := 12;
  Text := '0.0';
end;

function TFloatEdit.Limit(const Number: Extended): Extended;
begin
  Result := Number;
  if FMinimum = FMaximum then Exit;
  if Number < FMinimum then Result := FMinimum
  else if Number > FMaximum then Result := FMaximum;
end;

function TFloatEdit.GetValue: Extended;
begin
  try
    FNumber := StrToFloatDef(Text, 0);
    Result := Limit(FNumber);
  except
    FNumber := 0;
    Result := Limit(0);
  end;
end;

procedure TFloatEdit.SetValue(const Number: Extended);
begin
  FNumber := Number;
  Render;
end;

function TFloatEdit.GetAsString: string;
begin
  Result := Text;
end;

procedure TFloatEdit.SetAsString(const S: string);
begin
  SetValue(Limit(StrToFloatDef(S, 0)));
end;

procedure TFloatEdit.RefreshHint;
begin
  ShowHint := FMinimum <> FMaximum;
  if ShowHint then Hint := FloatToStr(FMinimum) + '..' + FloatToStr(FMaximum)
  else Hint := '';
end;

procedure TFloatEdit.SetMinimum(const Number: Extended);
begin
  if FMinimum <> Number then begin
    FMinimum := Number;
    if FNumber < Number then FNumber := Number;
    Render;
  end;
  RefreshHint;
end;

procedure TFloatEdit.SetMaximum(const Number: Extended);
begin
  if FMaximum <> Number then begin
    FMaximum := Number;
    if FNumber > Number then FNumber := Number;
    Render;
  end;
  RefreshHint;
end;

function TFloatEdit.GetAsDouble: Double;
begin
  if (Text <> '') and (Text <> '-') then FNumber := StrToFloatDef(Text, 0);
  if (FNumber >= -1.7E308) and (FNumber <= 1.7E308) then Result := FNumber
  else Result := 0;
end;

procedure TFloatEdit.SetAsDouble(const Number: Double);
begin
  SetValue(Number);
end;

function TFloatEdit.GetAsSingle: Single;
begin
  if (Text <> '') and (Text <> '-') then FNumber := StrToFloatDef(Text, 0);
  if (FNumber >= -3.4E38) and (FNumber <= 3.4E38) then Result := FNumber
  else Result := 0;
end;

procedure TFloatEdit.SetAsSingle(const Number: Single);
begin
  SetValue(Number);
end;

function TFloatEdit.GetAsReal: Real;
begin
  if (Text <> '') and (Text <> '-') then FNumber := StrToFloatDef(Text, 0);
  if (FNumber >= -1.7E38) and (FNumber <= 1.7E38) then Result := FNumber
  else Result := 0;
end;

procedure TFloatEdit.SetAsReal(const Number: Real);
begin
  SetValue(Number);
end;

procedure TFloatEdit.KeyPress(var Key: Char);
begin
  if (Key in [#0..#20, '0'..'9', '-']) or (Key in ['+', 'e', 'E'])
    or (Key = DefaultFormatSettings.DecimalSeparator) then inherited KeyPress(Key)
  else begin
    Key := #0;
    Beep;
  end;
end;

procedure TFloatEdit.ValidateExit(Sender: TObject);
var Candidate: Extended;
    Rejected: Boolean;
begin
  Candidate := AsDouble;
  Rejected := ((FMinimum <> 0) or (FMaximum <> 0)) and
    ((Candidate < FMinimum) or (Candidate > FMaximum));
  if Rejected then begin
    Beep;
    SelectAll;
    SetFocus;
    Exit;
  end;
  if Assigned(FClientExit) then FClientExit(Self);
end;

procedure TFloatEdit.Render;
const Formats: array[TNumericType] of TFloatFormat = (ffGeneral, ffExponent, ffFixed);
begin
  Text := FloatToStrF(FNumber, Formats[FNumericType], FDigits, FDecimals);
end;

procedure TFloatEdit.SetDecimals(const Number: Word);
begin
  if FDecimals = Number then Exit;
  FDecimals := Number;
  Render;
end;

procedure TFloatEdit.SetDigits(const Number: Word);
begin
  if FDigits = Number then Exit;
  FDigits := Number;
  Render;
end;

procedure TFloatEdit.SetNumericType(const Kind: TNumericType);
begin
  if FNumericType = Kind then Exit;
  FNumericType := Kind;
  Render;
end;

procedure Register;
begin
  RegisterComponents('CDC', [TLongEdit, TFloatEdit]);
end;

initialization
  RegisterClasses([TRightEdit, TLongEdit, TFloatEdit]);
end.
