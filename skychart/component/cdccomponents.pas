{
 SPDX-License-Identifier: GPL-2.0-or-later
 SPDX-FileCopyrightText: Patrick Chevalley
 Modified by catoastro contributors, 2026.
 Metadata only; original source body preserved.
 Project grant and authorship: docs/provenance/project-wrappers.md
 CATOASTRO PROJECT NOTICE END }
{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit CDCcomponents;

interface

uses
  LazarusPackageIntf;

implementation

procedure Register;
begin
end;

initialization
  RegisterPackage('CDCcomponents', @Register);
end.
