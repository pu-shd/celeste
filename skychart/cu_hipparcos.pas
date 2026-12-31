// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
unit cu_hipparcos;
{$mode objfpc}{$H+}
interface

type
  THipSourceSpec = record
    URL, SourceSHA256: String;
    { Tried in order after URL. Every copy must match SourceSHA256, so a
      mirror changes where the bytes come from, never which bytes are used. }
    Mirrors: array of String;
    SourceBytes: Int64;
    SourceRows, SelectedRows, MissingPositionRows, MissingMagnitudeRows, SkippedRows: Integer;
  end;
  THipConversionSummary = record
    SourceRows, SelectedRows, MissingPositionRows, MissingMagnitudeRows, SkippedRows: Integer;
  end;
const
  OptionalHipTitle = 'Original Hipparcos I/239 (optional)';
procedure RequireSafePath(const Filename: String; Directory: Boolean; MustExist: Boolean);
function ProductionHipparcosSource: THipSourceSpec;
function PrepareHipparcos(const InputFilename, OutputDirectory: String;
  const Spec: THipSourceSpec): THipConversionSummary;

implementation
uses Classes, SysUtils, Math, IniFiles, BaseUnix, FileUtil, cu_filehash;

function ProductionHipparcosSource: THipSourceSpec;
begin
  Result.URL := 'https://vizier.cfa.harvard.edu/ftp/cats/I/239/hip_main.dat';
  SetLength(Result.Mirrors, 1);
  Result.Mirrors[0] := 'https://vizier.china-vo.org/ftp/cats/I/239/hip_main.dat';
  Result.SourceSHA256 := '58ceabb104d647160d9437ce6e513a02a036bb4ad9f8879a5a22fd52943616e0';
  Result.SourceBytes := 53316318;
  Result.SourceRows := 118218;
  Result.SelectedRows := 117955;
  Result.MissingPositionRows := 263;
  Result.MissingMagnitudeRows := 1;
  Result.SkippedRows := 263;
end;

procedure RequireSafePath(const Filename: String; Directory: Boolean; MustExist: Boolean);
var Current: String; I: Integer; Info: Stat;
begin
  if (Filename = '') or (Filename[1] <> PathDelim) or (Pos(#0, Filename) > 0) or
     (ExpandFileName(Filename) <> Filename) or (Filename = PathDelim) then
    raise Exception.Create('Unsafe private catalog path');
  Current := '';
  for I := 1 to Length(Filename) do begin
    Current := Current + Filename[I];
    if ((Filename[I] = PathDelim) and (I > 1)) or (I = Length(Filename)) then begin
      if fpLStat(PChar(Current), Info) = 0 then begin
        if FPS_ISLNK(Info.st_mode) or not (FPS_ISREG(Info.st_mode) or FPS_ISDIR(Info.st_mode)) then
          raise Exception.Create('Linked or special catalog path');
        if (I < Length(Filename)) and not FPS_ISDIR(Info.st_mode) then
          raise Exception.Create('Non-directory catalog parent');
      end;
    end;
  end;
  if MustExist and ((Directory and not DirectoryExists(Filename)) or
    (not Directory and not FileExists(Filename))) then
    raise Exception.Create('Required catalog input or parent is missing');
end;

function Number(const Text: String; Low, High: Double; const Settings: TFormatSettings): Double;
begin
  if not TryStrToFloat(Trim(Text), Result, Settings) or IsNan(Result) or IsInfinite(Result) or
     (Result < Low) or (Result > High) then
    raise Exception.Create('Invalid original Hipparcos numeric field');
end;

function NumericField(Value: Double; Width: Integer; const Settings: TFormatSettings): String;
begin
  Result := FormatFloat('0.000000000', Value, Settings);
  if Length(Result) > Width then raise Exception.Create('Hipparcos observation exceeds fixed field');
  Result := StringOfChar(' ', Width - Length(Result)) + Result;
end;

procedure WriteProject(const Directory: String);
var Project: TMemIniFile; I, First, Width: Integer; Enabled: Boolean; LabelText: String;
begin
  Project := TMemIniFile.Create(IncludeTrailingPathDelimiter(Directory) + 'hipparcos.prj');
  try
    Project.WriteInteger('Page1', 'binarycat', 0);
    Project.WriteInteger('Page1', 'type', 0);
    Project.WriteString('Page1', 'shortname', 'star');
    Project.WriteString('Page1', 'longname', OptionalHipTitle);
    Project.WriteInteger('Page1', 'numfiles', 1);
    Project.WriteString('Page1', 'inputfiles0', 'hipparcos.txt');
    Project.WriteString('Page1', 'caturl', '');
    Project.WriteInteger('Page2', 'ratype', 3);
    Project.WriteInteger('Page2', 'dectype', 1);
    Project.WriteString('Page2', 'equinox', '2000');
    Project.WriteString('Page2', 'epoch', '1991.25');
    Project.WriteString('Page2', 'magmax', '15');
    Project.WriteInteger('Page2', 'identifierformat', 0);
    Project.WriteInteger('Page2', 'highprecpm', 1);
    Project.WriteInteger('Page3', 'numitem', 33);
    Project.WriteInteger('Page3', 'idprefix', 1);
    for I := 0 to 40 do begin
      First := 0; Width := 0; LabelText := '';
      Enabled := I in [0, 1, 2, 3, 8, 9, 11, 12];
      case I of
        0: begin First := 20; Width := 20; LabelText := 'RA'; end;
        1: begin First := 40; Width := 20; LabelText := 'DEC'; end;
        2: begin First := 1; Width := 19; LabelText := 'HIP'; end;
        3: begin First := 114; Width := 12; LabelText := 'mV'; end;
        8: begin First := 60; Width := 18; LabelText := 'pmRA'; end;
        9: begin First := 78; Width := 18; LabelText := 'pmDE'; end;
        11: begin First := 96; Width := 18; LabelText := 'px'; end;
        12: begin First := 150; Width := 100; LabelText := 'source/flags'; end;
      end;
      Project.WriteInteger('Page3', 'field' + IntToStr(I), Ord(Enabled));
      Project.WriteInteger('Page3', 'fieldindex' + IntToStr(I), First);
      Project.WriteInteger('Page3', 'fieldlength' + IntToStr(I), Width);
      Project.WriteString('Page3', 'label' + IntToStr(I + 1), LabelText);
      if I in [8, 9, 11] then Project.WriteString('Page3', 'calcA' + IntToStr(I), '0.001')
      else Project.WriteString('Page3', 'calcA' + IntToStr(I), '1');
      Project.WriteString('Page3', 'calcB' + IntToStr(I), '0');
    end;
    for I := 1 to 10 do begin
      Project.WriteInteger('Page3', 'altname' + IntToStr(I), 0);
      Project.WriteInteger('Page3', 'altprefix' + IntToStr(I), 0);
    end;
    Project.WriteInteger('Page4', 'numfile', 0);
    Project.WriteString('Page4', 'ouputdir', 'catalog/');
    Project.WriteInteger('Page4', 'index', 1);
    Project.WriteInteger('Page4', 'altindex', 0);
    Project.WriteInteger('Page4', 'prefname', 0);
    Project.WriteInteger('Page4', 'append', 0);
    Project.UpdateFile;
  finally Project.Free; end;
end;

function PrepareHipparcos(const InputFilename, OutputDirectory: String;
  const Spec: THipSourceSpec): THipConversionSummary;
var Input, Output: TFileStream; Info: Stat; Seen: array of Boolean;
    Row: AnsiString; Newline: Char; IDText, Encoded, Scratch: String;
    HIP, I: Integer; RA, Dec, V, PMRA, PMDec, Parallax: Double;
    MissingPosition, MissingMagnitude, Created: Boolean;
    Settings: TFormatSettings; GUID: TGUID;
begin
  FillChar(Result, SizeOf(Result), 0);
  if (Spec.SourceRows < 1) or (Spec.SourceRows > 120500) or (Spec.SelectedRows < 1) or
    (Spec.SelectedRows > Spec.SourceRows) or (Spec.SourceBytes <> Int64(Spec.SourceRows) * 451) or
    (Length(Spec.SourceSHA256) <> 64) or (Spec.MissingPositionRows < 0) or
    (Spec.MissingMagnitudeRows < 0) or (Spec.SkippedRows <> Spec.SourceRows - Spec.SelectedRows) then
    raise Exception.Create('Invalid bounded original-source specification');
  for I := 1 to Length(Spec.SourceSHA256) do
    if not (Spec.SourceSHA256[I] in ['0'..'9', 'a'..'f']) then
      raise Exception.Create('Invalid source SHA-256');
  RequireSafePath(InputFilename, False, True);
  if (fpLStat(PChar(InputFilename), Info) <> 0) or not FPS_ISREG(Info.st_mode) or
     ((Info.st_mode and &111) <> 0) or (Info.st_size <> Spec.SourceBytes) then
    raise Exception.Create('Hipparcos input is not the expected regular data file');
  if FileSHA256(InputFilename) <> Spec.SourceSHA256 then
    raise Exception.Create('Original Hipparcos source checksum mismatch');
  RequireSafePath(OutputDirectory, True, False);
  RequireSafePath(ExtractFileDir(OutputDirectory), True, True);
  if DirectoryExists(OutputDirectory) or FileExists(OutputDirectory) then
    raise Exception.Create('Refusing to overwrite an existing conversion destination');
  if CreateGUID(GUID) <> 0 then raise Exception.Create('Cannot create owned staging identity');
  Scratch := OutputDirectory + '.staging-' + GUIDToString(GUID);
  Created := False;
  try
    if not CreateDir(Scratch) then raise Exception.Create('Cannot create owned conversion staging');
    Created := True;
    if fpChmod(PChar(Scratch), &700) <> 0 then raise Exception.Create('Cannot protect conversion staging');
    if not CreateDir(IncludeTrailingPathDelimiter(Scratch) + 'catalog') then
      raise Exception.Create('Cannot create catalog output directory');
    Settings := DefaultFormatSettings; Settings.DecimalSeparator := '.';
    SetLength(Seen, 120417);
    Input := TFileStream.Create(InputFilename, fmOpenRead or fmShareDenyWrite);
    try
      Output := TFileStream.Create(IncludeTrailingPathDelimiter(Scratch) + 'hipparcos.txt', fmCreate);
      try
        SetLength(Row, 450);
        while Input.Position < Input.Size do begin
          if Input.Size - Input.Position < 451 then raise Exception.Create('Truncated Hipparcos record');
          Input.ReadBuffer(Row[1], 450); Input.ReadBuffer(Newline, 1);
          if (Newline <> #10) or (Row[1] <> 'H') then raise Exception.Create('Invalid original record boundary');
          for I := 1 to Length(Row) do if not (Row[I] in [#32..#126]) then
            raise Exception.Create('Non-ASCII or control byte in original record');
          Inc(Result.SourceRows);
          IDText := Trim(Copy(Row, 9, 6));
          if not TryStrToInt(IDText, HIP) or (HIP < 1) or (HIP > 120416) or (IntToStr(HIP) <> IDText) then
            raise Exception.Create('Invalid original HIP identifier');
          if Seen[HIP] then raise Exception.Create('Duplicate original HIP identifier');
          Seen[HIP] := True;
          MissingPosition := (Trim(Copy(Row, 52, 12)) = '') and (Trim(Copy(Row, 65, 12)) = '');
          if ((Trim(Copy(Row, 52, 12)) = '') <> (Trim(Copy(Row, 65, 12)) = '')) then
            raise Exception.Create('Partial original Hipparcos position');
          MissingMagnitude := Trim(Copy(Row, 42, 5)) = '';
          if MissingPosition then Inc(Result.MissingPositionRows);
          if MissingMagnitude then Inc(Result.MissingMagnitudeRows);
          if MissingPosition or MissingMagnitude then begin Inc(Result.SkippedRows); Continue; end;
          RA := Number(Copy(Row, 52, 12), 0, 360, Settings);
          if RA >= 360 then raise Exception.Create('RA outside the original coordinate range');
          Dec := Number(Copy(Row, 65, 12), -90, 90, Settings);
          V := Number(Copy(Row, 42, 5), -10, 15, Settings);
          PMRA := Number(Copy(Row, 88, 8), -100000, 100000, Settings);
          PMDec := Number(Copy(Row, 97, 8), -100000, 100000, Settings);
          Parallax := Number(Copy(Row, 80, 7), -100000, 100000, Settings);
          Encoded := IDText + StringOfChar(' ', 19 - Length(IDText)) +
            NumericField(RA, 20, Settings) + NumericField(Dec, 20, Settings) +
            NumericField(PMRA, 18, Settings) + NumericField(PMDec, 18, Settings) +
            NumericField(Parallax, 18, Settings) + NumericField(V, 12, Settings) +
            StringOfChar(' ', 24) + 'NO_BP NO_RP' + StringOfChar(' ', 89) + #10;
          if Length(Encoded) <> 250 then raise Exception.Create('Invalid converter input record width');
          Output.WriteBuffer(Encoded[1], Length(Encoded));
          Inc(Result.SelectedRows);
        end;
      finally Output.Free; end;
    finally Input.Free; end;
    if (Result.SourceRows <> Spec.SourceRows) or (Result.SelectedRows <> Spec.SelectedRows) or
      (Result.MissingPositionRows <> Spec.MissingPositionRows) or
      (Result.MissingMagnitudeRows <> Spec.MissingMagnitudeRows) or
      (Result.SkippedRows <> Spec.SkippedRows) then
      raise Exception.Create('Original source record counts differ from their pins');
    WriteProject(Scratch);
    if not RenameFile(Scratch, OutputDirectory) then raise Exception.Create('Cannot commit owned converter inputs');
    Created := False;
  finally
    if Created then begin
      if not DeleteDirectory(Scratch, False) then
        raise Exception.Create('Cannot remove owned failed-conversion staging');
    end;
  end;
end;
end.
