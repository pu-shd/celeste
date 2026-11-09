{ Modified by catoastro contributors, 2026. }
// SPDX-License-Identifier: GPL-2.0-or-later
{ This file was automatically created by Lazarus. Do not edit!
This source is only used to compile and install the package.
 }

unit zoomimage;

interface

uses
  cu_zoomimage, u_bitmap, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('cu_zoomimage', @cu_zoomimage.Register);
end;

initialization
  RegisterPackage('zoomimage', @Register);
end.
