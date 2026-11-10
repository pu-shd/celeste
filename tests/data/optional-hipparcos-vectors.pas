// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program OptionalHipparcosVectors;
{$mode objfpc}{$H+}
uses Classes, SysUtils, IniFiles, BaseUnix, cu_filehash, cu_hipparcos;
var Root, InputName, Destination, Name, LinkName: String;
    Spec, BadSpec: THipSourceSpec; Summary: THipConversionSummary;
    Lines: TStringList; Project: TMemIniFile;
    Checks, Mutation: Integer; OriginalSHA: String;
procedure Require(Value: Boolean; const Description: String);
begin
  if not Value then raise Exception.Create(Description);
  Inc(Checks);
end;
procedure Field(var Row: String; First, Width: Integer; const Value: String);
var I: Integer;
begin
  if Length(Value) > Width then raise Exception.Create('Invalid owned fixture field');
  for I := First to First + Width - 1 do Row[I] := ' ';
  for I := 1 to Length(Value) do Row[First + Width - Length(Value) + I - 1] := Value[I];
end;
function FixtureRow(HIP: Integer; Blank: Boolean): String;
begin
  Result := 'H' + StringOfChar(' ', 449);
  Field(Result, 9, 6, IntToStr(HIP));
  if Blank then Exit;
  if HIP = 1 then begin
    Field(Result, 42, 5, '-1.44'); Field(Result, 52, 12, '359.99');
    Field(Result, 65, 12, '-30'); Field(Result, 80, 7, '-0.25');
    Field(Result, 88, 8, '-500'); Field(Result, 97, 8, '300');
  end else begin
    Field(Result, 42, 5, '8.25'); Field(Result, 52, 12, '10');
    Field(Result, 65, 12, '90'); Field(Result, 80, 7, '0');
    Field(Result, 88, 8, '0'); Field(Result, 97, 8, '0');
  end;
end;
procedure WriteFixture(const Filename: String; Change: Integer);
var Text, Row: String; Stream: TFileStream;
begin
  Text := FixtureRow(1, False) + #10;
  Row := FixtureRow(42, False);
  case Change of
    1: Field(Row, 9, 6, '1');
    2: Field(Row, 52, 12, 'NaN');
    3: Field(Row, 52, 12, '360');
    4: Field(Row, 97, 8, '');
    5: Delete(Row, Length(Row), 1);
    6: Field(Row, 52, 12, '');
  end;
  Text := Text + Row + #10 + FixtureRow(333, True) + #10;
  Stream := TFileStream.Create(Filename, fmCreate);
  try Stream.WriteBuffer(Text[1], Length(Text)); finally Stream.Free; end;
end;
function OwnedSpec(const Filename: String): THipSourceSpec;
var Stream: TFileStream;
begin
  Result := ProductionHipparcosSource;
  Result.SourceSHA256 := FileSHA256(Filename);
  Stream := TFileStream.Create(Filename, fmOpenRead);
  try Result.SourceBytes := Stream.Size; finally Stream.Free; end;
  Result.SourceRows := 3; Result.SelectedRows := 2;
  Result.MissingPositionRows := 1; Result.MissingMagnitudeRows := 1; Result.SkippedRows := 1;
end;
procedure Reject(const Filename, Target: String; const SourceSpec: THipSourceSpec);
var RaisedError: Boolean;
begin
  RaisedError := False;
  try Summary := PrepareHipparcos(Filename, Target, SourceSpec);
  except on E: Exception do RaisedError := True; end;
  Require(RaisedError, 'Invalid source or unsafe output rejected: ' + Target);
end;
begin
  try
    Require(ParamCount = 1, 'Expected owned scratch root');
    Root := ExcludeTrailingPathDelimiter(ParamStr(1));
    Require(CreateDir(Root), 'Owned parser scratch created');
    Spec := ProductionHipparcosSource;
    Require((Spec.SourceBytes = 53316318) and (Spec.SourceRows = 118218) and
      (Spec.SelectedRows = 117955) and (Spec.MissingPositionRows = 263) and
      (Spec.MissingMagnitudeRows = 1) and (Spec.SkippedRows = 263) and
      (Spec.SourceSHA256 = '58ceabb104d647160d9437ce6e513a02a036bb4ad9f8879a5a22fd52943616e0'), 'Production source pins and overlap counts');
    InputName := Root + '/owned.dat'; WriteFixture(InputName, 0);
    OriginalSHA := FileSHA256(InputName); Spec := OwnedSpec(InputName);
    Destination := Root + '/valid'; Summary := PrepareHipparcos(InputName, Destination, Spec);
    Require((Summary.SourceRows = 3) and (Summary.SelectedRows = 2) and
      (Summary.SkippedRows = 1) and (Summary.MissingMagnitudeRows = 1), 'Exact selected and overlapping missing counts');
    Require(FileSHA256(InputName) = OriginalSHA, 'Original source bytes unchanged');
    Lines := TStringList.Create;
    try
      Lines.LoadFromFile(Destination + '/hipparcos.txt');
      Require((Lines.Count = 2) and (Length(Lines[0]) = 249) and (Length(Lines[1]) = 249), 'Complete fixed-width converter rows');
      Require((Trim(Copy(Lines[0], 1, 19)) = '1') and
        (StrToFloat(Trim(Copy(Lines[0], 20, 20))) = 359.99) and
        (StrToFloat(Trim(Copy(Lines[0], 96, 18))) = -0.25), 'Identifier, wrap position and negative measured parallax preserved');
      Require((StrToFloat(Trim(Copy(Lines[1], 60, 18))) = 0) and
        (StrToFloat(Trim(Copy(Lines[1], 78, 18))) = 0), 'Measured zero motion preserved');
    finally Lines.Free; end;
    Project := TMemIniFile.Create(Destination + '/hipparcos.prj');
    try
      Require((Project.ReadString('Page2', 'epoch', '') = '1991.25') and
        (Project.ReadString('Page3', 'label4', '') = 'mV') and
        (Project.ReadString('Page3', 'label3', '') = 'HIP') and
        (Project.ReadInteger('Page2', 'identifierformat', -1) = 0), 'Original epoch/V and full text search identifiers');
      Require((Project.ReadString('Page3', 'calcA8', '') = '0.001') and
        (Project.ReadString('Page3', 'calcA11', '') = '0.001'), 'Motion/parallax unit conversion is explicit');
    finally Project.Free; end;
    BadSpec := Spec; BadSpec.SourceSHA256 := StringOfChar('0', 64);
    Reject(InputName, Root + '/wrong-hash', BadSpec);
    BadSpec := Spec; Dec(BadSpec.SourceBytes);
    Reject(InputName, Root + '/wrong-size', BadSpec);
    for Mutation := 1 to 6 do begin
      Name := Root + '/invalid-' + IntToStr(Mutation) + '.dat';
      WriteFixture(Name, Mutation); BadSpec := OwnedSpec(Name);
      Reject(Name, Root + '/invalid-output-' + IntToStr(Mutation), BadSpec);
      Require(not DirectoryExists(Root + '/invalid-output-' + IntToStr(Mutation)), 'Failed parser does not install converter files');
    end;
    BadSpec := Spec; BadSpec.SelectedRows := 1; BadSpec.SkippedRows := 2;
    Reject(InputName, Root + '/wrong-count', BadSpec);
    LinkName := Root + '/linked-source.dat';
    Require(fpSymlink(PChar(InputName), PChar(LinkName)) = 0, 'Owned source link fixture');
    Reject(LinkName, Root + '/linked-output', Spec);
    Reject(InputName, Destination, Spec);
    Require(FileSHA256(InputName) = OriginalSHA, 'Collision leaves original source unchanged');
    Require(CreateDir(Root + '/real-parent'), 'Owned parent fixture created');
    Require(fpSymlink(PChar(Root + '/real-parent'), PChar(Root + '/linked-parent')) = 0, 'Owned parent link fixture');
    Reject(InputName, Root + '/linked-parent/converter', Spec);
    Require(not DirectoryExists(Root + '/real-parent/converter'), 'Linked parent cannot receive output');
    WriteLn('PASS: optional Hipparcos parser checks=', Checks);
  except on E: Exception do begin WriteLn(StdErr, 'FAILED: ', E.Message); Halt(1); end; end;
end.
