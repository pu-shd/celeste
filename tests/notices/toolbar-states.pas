// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program toolbar_states;

{ Checks the SF Symbol toolbar button states in cu_toolbar and cu_sf_symbols, both
  with and without the Swift renderer linked in. Without it, buttons keep the
  Lazarus states. With it, a button that is on has an accent-coloured icon on a
  light grey capsule, a disabled button is faded, and in a window that is not key
  the icons fade. }

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

uses
  Interfaces, Forms, Classes, SysUtils, Graphics, Controls, ComCtrls, ImgList,
  GraphType, IntfGraphics, FPImage, CocoaAll, cu_sf_symbols, cu_toolbar;

const
  MappedIcon = 0;   // doc.badge.plus
  SpacerIcon = 100; // no symbol

var
  Checks, Failures: Integer;

procedure Check(Condition: Boolean; const Message: string);
begin
  Inc(Checks);
  if not Condition then
  begin
    Inc(Failures);
    WriteLn('FAILED: ', Message);
  end;
end;

type
  TPixelStats = record
    Visible, Lime, White: Integer;
    MaxAlpha: Word;
  end;

function Stats(List: TCustomImageList; Index, Width: Integer): TPixelStats;
var
  Bitmap: TBitmap;
  Image: TLazIntfImage;
  X, Y: Integer;
  C: TFPColor;
begin
  FillChar(Result, SizeOf(Result), 0);
  Bitmap := TBitmap.Create;
  try
    List.Resolution[Width].GetBitmap(Index, Bitmap);
    Image := Bitmap.CreateIntfImage;
    try
      for Y := 0 to Image.Height - 1 do
        for X := 0 to Image.Width - 1 do
        begin
          C := Image.Colors[X, Y];
          if C.Alpha > Result.MaxAlpha then
            Result.MaxAlpha := C.Alpha;
          if C.Alpha < $4000 then Continue;
          Inc(Result.Visible);
          if (C.Green > $F000) and (C.Red < $1000) and (C.Blue < $1000) then
            Inc(Result.Lime);
          if (C.Red > $F000) and (C.Green > $F000) and (C.Blue > $F000) then
            Inc(Result.White);
        end;
    finally
      Image.Free;
    end;
  finally
    Bitmap.Free;
  end;
end;

procedure CheckLooks;
var
  Down, Enabled, Key, Hot, Pressed: Boolean;
  Look: TSymbolButtonLook;
  Name: string;
begin
  // The cases the SwiftUI reference shows.
  Look := SymbolButtonLook(True, True, True, False, False);
  Check((Look.Icon = sbiSelected) and (Look.Background = sbSelected),
    'an on button is in the accent colour on grey');
  Look := SymbolButtonLook(True, False, True, False, False);
  Check((Look.Icon = sbiFaded) and (Look.Background = sbSelectedDisabled),
    'a disabled on button is faded on faint grey');
  Look := SymbolButtonLook(True, True, False, False, False);
  Check((Look.Icon = sbiFaded) and (Look.Background = sbSelectedInactive),
    'an on button in an inactive window is faded on light grey');
  Look := SymbolButtonLook(False, False, True, False, False);
  Check((Look.Icon = sbiFaded) and (Look.Background = sbNone), 'a disabled button is faded');
  Look := SymbolButtonLook(False, True, False, True, False);
  Check((Look.Icon = sbiFaded) and (Look.Background = sbNone),
    'a button in an inactive window is faded and shows no hover');
  Look := SymbolButtonLook(False, True, True, False, False);
  Check((Look.Icon = sbiNormal) and (Look.Background = sbNone), 'an off button is plain');
  Look := SymbolButtonLook(False, True, True, True, False);
  Check((Look.Icon = sbiNormal) and (Look.Background = sbHover), 'hover shows a capsule');
  Look := SymbolButtonLook(False, True, True, True, True);
  Check((Look.Icon = sbiNormal) and (Look.Background = sbPressed), 'pressing darkens it');
  Look := SymbolButtonLook(False, True, True, False, True);
  Check(Look.Background = sbNone, 'a press dragged off the button shows nothing');

  // Every state: on buttons always have a capsule; off buttons never use the
  // selected icon; only enabled buttons in the key window are drawn normally.
  for Down := False to True do
    for Enabled := False to True do
      for Key := False to True do
        for Hot := False to True do
          for Pressed := False to True do
          begin
            Look := SymbolButtonLook(Down, Enabled, Key, Hot, Pressed);
            Name := Format('down=%s enabled=%s key=%s hot=%s pressed=%s',
              [BoolToStr(Down, True), BoolToStr(Enabled, True), BoolToStr(Key, True),
              BoolToStr(Hot, True), BoolToStr(Pressed, True)]);
            Check(Down = (Look.Background in [sbSelected, sbSelectedDisabled,
              sbSelectedInactive]), 'capsule for ' + Name);
            Check(Down or (Look.Icon <> sbiSelected), 'icon for ' + Name);
            Check((Look.Icon = sbiNormal) = (not Down and Enabled and Key),
              'normal icon for ' + Name);
          end;
end;

function CurrentList(Button: TCelesteToolButton): TCustomImageList;
var
  Index: Integer;
  Effect: TGraphicsDrawEffect;
begin
  Result := nil;
  Index := -1;
  Effect := gdeNormal;
  Button.GetCurrentIcon(Result, Index, Effect);
end;

function CentreAndCorner(Kind: TSymbolBackground; out Drawn: Boolean): TPoint;
var
  Bitmap: TBitmap;
  Image: TLazIntfImage;
begin
  // X: centre red channel; Y: corner red channel, in 0..255.
  Bitmap := TBitmap.Create;
  try
    Bitmap.SetSize(40, 20);
    Bitmap.Canvas.Brush.Color := clWhite;
    Bitmap.Canvas.FillRect(0, 0, 40, 20);
    Drawn := DrawSymbolBackground(Bitmap.Canvas, Rect(0, 0, 40, 20), Kind, False);
    Image := Bitmap.CreateIntfImage;
    try
      Result := Point(Image.Colors[20, 10].Red shr 8, Image.Colors[0, 0].Red shr 8);
    finally
      Image.Free;
    end;
  finally
    Bitmap.Free;
  end;
end;

var
  Form: TForm;
  Bar: TCelesteToolBar;
  Button: TCelesteToolButton;
  List, Selected, Faded: TImageList;
  Fill: TBitmap;
  I: Integer;
  Linked, Key, Drawn: Boolean;
  Icon: TPixelStats;
  Background: TPoint;
begin
  Application.Initialize;
  Linked := NSClassFromString(NSStr('CDCSymbolImages')) <> nil;
  CheckLooks;

  Form := TForm.CreateNew(nil);
  List := TImageList.Create(Form);
  Fill := TBitmap.Create;
  try
    List.Width := 16;
    List.Height := 16;
    Fill.SetSize(16, 16);
    Fill.Canvas.Brush.Color := clLime;
    Fill.Canvas.FillRect(0, 0, 16, 16);
    for I := 0 to 135 do
      List.Add(Fill, nil);
    ApplySFSymbols(List, False);

    Form.SetBounds(100, 100, 300, 80);
    Bar := TCelesteToolBar.Create(Form);
    Bar.Parent := Form;
    Bar.Images := List;
    Button := TCelesteToolButton.Create(Bar);
    Button.Parent := Bar;
    Button.Style := tbsButton;
    Button.ImageIndex := MappedIcon;
    Form.Show;
    Application.ProcessMessages;
    Key := NSView(Bar.Handle).window.isKeyWindow;

    Selected := TImageList(SymbolStateImages(List, ssSelected));
    Faded := TImageList(SymbolStateImages(List, ssFaded));
    if not Linked then
    begin
      Check(not Button.SymbolStyled, 'no symbol states without Swift');
      Check((Selected = nil) and (Faded = nil), 'no state lists without Swift');
      Button.Down := True;
      Check(CurrentList(Button) = List, 'an on button keeps the theme list');
      Button.Down := False;
      Button.Enabled := False;
      Check(CurrentList(Button) = List, 'a disabled button keeps the theme list');
      CentreAndCorner(sbSelected, Drawn);
      Check(not Drawn, 'no capsule without Swift');
      if Failures = 0 then
        WriteLn('PASS: without the Swift renderer toolbar buttons keep the Lazarus states');
    end
    else
    begin
      Check(Button.SymbolStyled, 'symbol states with Swift');
      Check((Selected <> nil) and (Faded <> nil), 'state lists with Swift');
      if (Selected <> nil) and (Faded <> nil) then
      begin
        Check(SymbolStateImages(List, ssSelected) = Selected, 'state lists are built once');
        Check((Selected.Count = 136) and (Faded.Count = 136), 'state lists hold every icon');
        Check(Selected.Scaled and Faded.Scaled, 'state lists are sharp on Retina');
        for I in [16, 32] do
        begin
          Icon := Stats(Selected, MappedIcon, I);
          Check((Icon.Visible > 5) and (Icon.Lime = 0) and (Icon.White = 0),
            Format('selected icon is in the accent colour at %d px', [I]));
          Icon := Stats(Faded, MappedIcon, I);
          Check((Icon.MaxAlpha > $1000) and (Icon.MaxAlpha < $6000),
            Format('faded icon is at 30%% opacity at %d px', [I]));
          Icon := Stats(Selected, SpacerIcon, I);
          Check(Icon.Lime = Icon.Visible, Format('spacer keeps its image at %d px', [I]));
        end;

        // The icon follows the window's key state, whichever it is here.
        Button.Down := True;
        if Key then
          Check(CurrentList(Button) = Selected, 'an on button is in the accent colour')
        else
          Check(CurrentList(Button) = Faded, 'an on button in an inactive window fades');
        Button.Enabled := False;
        Check(CurrentList(Button) = Faded, 'a disabled on button fades');
        Button.Down := False;
        Check(CurrentList(Button) = Faded, 'a disabled button fades');
        Button.Enabled := True;
        if Key then
          Check(CurrentList(Button) = List, 'an off button is drawn normally')
        else
          Check(CurrentList(Button) = Faded, 'an off button in an inactive window fades');

        Button.ImageIndex := -1;
        Check(not Button.SymbolStyled, 'a button without an icon has no symbol states');
        Button.ImageIndex := MappedIcon;
        Button.Style := tbsDivider;
        Check(not Button.SymbolStyled, 'a divider has no symbol states');
        Button.Style := tbsButton;
      end;

      Background := CentreAndCorner(sbSelected, Drawn);
      Check(Drawn and (Background.X > 220) and (Background.X < 240) and (Background.Y > 250),
        'the on capsule is a light grey with round ends');
      Background := CentreAndCorner(sbHover, Drawn);
      Check(Drawn and (Background.X > 225) and (Background.X < 250),
        'the hover capsule is a faint grey');
      CentreAndCorner(sbNone, Drawn);
      Check(not Drawn, 'no capsule for no background');
      if Failures = 0 then
        WriteLn(Format('PASS: %d toolbar button state checks with SF Symbols', [Checks]));
    end;
  finally
    Fill.Free;
    Form.Free;
  end;
  if Failures > 0 then
    Halt(1);
end.
