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

{ Replace mapped icons in List with symbols at the list's width and at twice that
  width for Retina screens. Light draws for dark backgrounds. Does nothing when the
  system cannot draw the symbols or the Swift renderer is not linked in. }
procedure ApplySFSymbols(List: TCustomImageList; Light: Boolean);

implementation

type
  TCelesteSymbolImages = objcclass external name 'CDCSymbolImages' (NSObject)
    class function available: ObjCBOOL; message 'available';
    class function pngDataWithIndex_pixels_light(Index, Pixels: NSInteger;
      Light: ObjCBOOL): NSData; message 'pngDataWithIndex:pixels:light:';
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

function SymbolImage(Index, Pixels: Integer; Light: Boolean): TPortableNetworkGraphic;
var
  Data: NSData;
  Stream: TMemoryStream;
begin
  Result := nil;
  Data := SymbolImages.pngDataWithIndex_pixels_light(Index, Pixels,
    ObjCBOOL(Light));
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
end;

end.
