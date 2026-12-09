// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
program sf_symbols;

{ Checks cu_sf_symbols both with and without the Swift renderer linked in.
  Without it, every PNG icon must stay. With it, mapped and traced custom icons
  become symbols at 1x and 2x, while icons with neither keep their PNG. }

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

uses Interfaces, Forms, Classes, SysUtils, Graphics, Controls, ImgList, CocoaAll, cu_sf_symbols;

const
  MappedIcon = 0;   // doc.badge.plus
  CustomIcon = 61;  // comets: traced custom symbol
  UnusedIcon = 34;  // no symbol

var
  List: TImageList;
  Fill, Probe: TBitmap;
  Resolution: TCustomImageListResolution;
  Linked: Boolean;
  I: Integer;

function OnlyFill(Bitmap: TBitmap): Boolean;
var
  X, Y: Integer;
begin
  Result := True;
  for Y := 0 to Bitmap.Height - 1 do
    for X := 0 to Bitmap.Width - 1 do
      if Bitmap.Canvas.Pixels[X, Y] <> clLime then
        Exit(False);
end;

function Icon(Index, Width: Integer): Boolean;
begin
  Probe.SetSize(0, 0);
  if not List.FindResolution(Width, Resolution) then
    Halt(10);
  Resolution.GetBitmap(Index, Probe);
  if (Probe.Width <> Width) or (Probe.Height <> Width) then
    Halt(11);
  Result := OnlyFill(Probe);
end;

begin
  Application.Initialize;
  Linked := NSClassFromString(NSStr('CDCSymbolImages')) <> nil;
  List := TImageList.Create(nil);
  Fill := TBitmap.Create;
  Probe := TBitmap.Create;
  try
    List.Width := 16;
    List.Height := 16;
    Fill.SetSize(16, 16);
    Fill.Canvas.Brush.Color := clLime;
    Fill.Canvas.FillRect(0, 0, 16, 16);
    for I := 0 to 135 do
      List.Add(Fill, nil);

    ApplySFSymbols(List, False);

    if List.Count <> 136 then
      Halt(1);
    if not Linked then
    begin
      if List.Scaled or not Icon(MappedIcon, 16) then
        Halt(2);
      WriteLn('PASS: without the Swift renderer every PNG icon stays');
    end
    else
    begin
      if not List.Scaled then
        Halt(3);
      if Icon(MappedIcon, 16) or Icon(MappedIcon, 32) then
        Halt(4);
      if Icon(CustomIcon, 16) or Icon(CustomIcon, 32) then
        Halt(5);
      if not Icon(UnusedIcon, 16) or not Icon(UnusedIcon, 32) then
        Halt(6);
      WriteLn('PASS: mapped and custom icons become symbols at 1x and 2x; others keep PNG');
    end;
  finally
    Probe.Free;
    Fill.Free;
    List.Free;
  end;
end.
