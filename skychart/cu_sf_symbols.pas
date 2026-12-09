// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_sf_symbols;

{ Draw SF Symbols into the main window's theme image lists on macOS 13 and later.

  The PNG theme still loads first on every system. This unit then replaces only the
  icons that docs/specs/sf-symbols-icon-map.md maps to an Exact or Close symbol, so
  every other icon, and every icon on Linux, Windows and older macOS, keeps its PNG. }

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

interface

uses
  Classes, SysUtils, Graphics, ImgList, CocoaAll;

type
  { How a toolbar icon is drawn besides normally: white for a button that is on,
    or faded for a disabled button or a button in an inactive window. }
  TSymbolState = (ssSelected, ssFaded);
  { Backgrounds drawn behind a toolbar icon, as SwiftUI draws toggle buttons. }
  TSymbolBackground = (sbNone, sbSelected, sbSelectedDisabled, sbSelectedInactive,
    sbHover, sbPressed);

{ Replace mapped icons in List with symbols at the list's width and at twice that
  width for Retina screens. Light draws for dark backgrounds. Does nothing when the
  system cannot draw the symbols or the Swift renderer is not linked in. }
procedure ApplySFSymbols(List: TCustomImageList; Light: Boolean);

{ A list with List's icons drawn in State, built on first use. Icons without a
  symbol keep their image. Returns nil unless ApplySFSymbols drew symbols into List. }
function SymbolStateImages(List: TCustomImageList; State: TSymbolState): TCustomImageList;

{ Fill R on Canvas with a toolbar button background. Dark picks the dark
  appearance. Returns False, drawing nothing, without the Swift renderer. }
function DrawSymbolBackground(Canvas: TCanvas; const R: TRect;
  Kind: TSymbolBackground; Dark: Boolean): Boolean;

implementation

uses Controls, MacOSAll, CocoaGDIObjects;

const
  // IconState in skychart/macos/Symbols.swift.
  SwiftStates: array[TSymbolState] of NSInteger = (1, 2);

type
  TCelesteSymbolImages = objcclass external name 'CDCSymbolImages' (NSObject)
    class function available: ObjCBOOL; message 'available';
    class function pngDataWithIndex_pixels_light_state(Index, Pixels: NSInteger;
      Light: ObjCBOOL; State: NSInteger): NSData;
      message 'pngDataWithIndex:pixels:light:state:';
    class procedure drawBackground_x_y_width_height_kind_dark(Context: CGContextRef;
      X, Y, Width, Height: CGFloat; Kind: NSInteger; Dark: ObjCBOOL);
      message 'drawBackground:x:y:width:height:kind:dark:';
  end;

  { Owned by a list that has symbols: remembers how they were drawn and holds the
    lists of the same icons in each TSymbolState. }
  TSymbolStates = class(TComponent)
  public
    Light: Boolean;
    Lists: array[TSymbolState] of TImageList;
  end;
  TCelesteSymbolImagesClass = class of TCelesteSymbolImages;

var
  SymbolClass: TCelesteSymbolImagesClass = nil;
  SymbolClassChecked: Boolean = False;

{ Native tools reuse the application's units without linking the Swift object, so
  find the Swift class at run time instead of linking to it. }
function SymbolImages: TCelesteSymbolImagesClass;
begin
  if not SymbolClassChecked then
  begin
    SymbolClass := TCelesteSymbolImagesClass(NSClassFromString(NSStr('CDCSymbolImages')));
    SymbolClassChecked := True;
  end;
  Result := SymbolClass;
end;

{ State 0 draws the icon normally; otherwise SwiftStates gives the state. }
function SymbolImage(Index, Pixels: Integer; Light: Boolean;
  State: NSInteger = 0): TPortableNetworkGraphic;
var
  Data: NSData;
  Stream: TMemoryStream;
begin
  Result := nil;
  Data := SymbolImages.pngDataWithIndex_pixels_light_state(Index, Pixels,
    ObjCBOOL(Light), State);
  if (Data = nil) or (Data.length = 0) then
    Exit;
  Stream := TMemoryStream.Create;
  try
    Stream.WriteBuffer(Data.bytes^, Data.length);
    Stream.Position := 0;
    Result := TPortableNetworkGraphic.Create;
    try
      Result.LoadFromStream(Stream);
    except
      FreeAndNil(Result);
    end;
  finally
    Stream.Free;
  end;
end;

function FindStates(List: TCustomImageList): TSymbolStates;
var
  I: Integer;
begin
  for I := 0 to List.ComponentCount - 1 do
    if List.Components[I] is TSymbolStates then
      Exit(TSymbolStates(List.Components[I]));
  Result := nil;
end;

procedure ApplySFSymbols(List: TCustomImageList; Light: Boolean);
var
  I, Width, Size: Integer;
  Image: TPortableNetworkGraphic;
begin
  if (List = nil) or (List.Count = 0) or (SymbolImages = nil) or
    not SymbolImages.available then
    Exit;
  Width := List.Width;
  // A second resolution lets toolbars draw sharp symbols on Retina screens.
  // Icons without a symbol get a scaled copy of their PNG, as they look today.
  List.RegisterResolutions([Width, 2 * Width]);
  List.Scaled := True;
  for I := 0 to List.Count - 1 do
    for Size in [Width, 2 * Width] do
    begin
      Image := SymbolImage(I, Size, Light);
      if Image <> nil then
        try
          List.Replace(I, Image, nil, False);
        finally
          Image.Free;
        end;
    end;
  if FindStates(List) = nil then
    TSymbolStates.Create(List).Light := Light;
end;

function SymbolStateImages(List: TCustomImageList; State: TSymbolState): TCustomImageList;
var
  States: TSymbolStates;
  Target: TImageList;
  Copy: TBitmap;
  Image: TPortableNetworkGraphic;
  I, Width, Size: Integer;
begin
  Result := nil;
  if List = nil then Exit;
  States := FindStates(List);
  if States = nil then Exit;
  if States.Lists[State] = nil then
  begin
    Width := List.Width;
    Target := TImageList.Create(States);
    Target.Width := Width;
    Target.Height := List.Height;
    Target.RegisterResolutions([Width, 2 * Width]);
    Target.Scaled := True;
    Copy := TBitmap.Create;
    try
      for I := 0 to List.Count - 1 do
      begin
        List.Resolution[Width].GetBitmap(I, Copy);
        Target.Add(Copy, nil);
        for Size in [Width, 2 * Width] do
        begin
          Image := SymbolImage(I, Size, States.Light, SwiftStates[State]);
          if Image <> nil then
            try
              Target.Replace(I, Image, nil, False);
            finally
              Image.Free;
            end
          else if Size <> Width then
          begin
            List.Resolution[Size].GetBitmap(I, Copy);
            Target.Replace(I, Copy, nil, False);
          end;
        end;
      end;
    finally
      Copy.Free;
    end;
    States.Lists[State] := Target;
  end;
  Result := States.Lists[State];
end;

function DrawSymbolBackground(Canvas: TCanvas; const R: TRect;
  Kind: TSymbolBackground; Dark: Boolean): Boolean;
begin
  Result := (Kind <> sbNone) and (SymbolImages <> nil) and SymbolImages.available and
    (Canvas <> nil) and (Canvas.HandleAllocated) and (R.Right > R.Left) and
    (R.Bottom > R.Top);
  if not Result then Exit;
  // Lazarus keeps the control's origin in the context's transform.
  SymbolImages.drawBackground_x_y_width_height_kind_dark(
    TCocoaContext(Canvas.Handle).CGContext, R.Left, R.Top, R.Right - R.Left,
    R.Bottom - R.Top, Ord(Kind), ObjCBOOL(Dark));
end;

end.
