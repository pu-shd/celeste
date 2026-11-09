// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program record_vectors;
{$mode objfpc}{$H+}
uses Classes, SysUtils, IniFiles, Process, BaseUnix, fpjson, jsonparser, cu_filehash;
type TBytes = array of byte;
const Lines: array[0..5] of string = (
  '010.0 +10.0 B001 001.500', '010.0 +10.0 A001 -01.000',
  '010.0 +10.0 C001 001.500', '010.0 +10.0 D001 000.000',
  '010.0 +10.0 E001 040.000', '010.0 +10.0 F001 invalid');
var Checks, Failures: integer;
    Root, BinaryPath: string;
    Report: TJSONObject;
    Cases: TJSONArray;
    Oracle: TJSONData;
procedure Check(OK: boolean; const Message: string);
begin
  Inc(Checks);
  if not OK then begin Inc(Failures); Writeln('FAIL: ',Message); end;
end;
function Hex(const Data: TBytes): string;
const Digits='0123456789abcdef';
var I: integer;
begin
  SetLength(Result,Length(Data)*2);
  for I:=0 to High(Data) do begin
    Result[I*2+1]:=Digits[(Data[I] shr 4)+1];
    Result[I*2+2]:=Digits[(Data[I] and 15)+1];
  end;
end;
{$I cleanroom/record_mismatch.inc}
function Unhex(const Text: string): TBytes;
var I: integer;
begin
  SetLength(Result,Length(Text) div 2);
  for I:=0 to High(Result) do Result[I]:=StrToInt('$'+Copy(Text,2*I+1,2));
end;
function ReadBytes(const Filename: string): TBytes;
var Stream: TFileStream;
begin
  Result:=nil;
  if not FileExists(Filename) then begin Check(false,'missing '+Filename); exit; end;
  Stream:=TFileStream.Create(Filename,fmOpenRead);
  try
    if Stream.Size>2000000 then raise Exception.Create('unexpected fixture output size');
    SetLength(Result,Stream.Size);
    if Length(Result)>0 then Stream.ReadBuffer(Result[0],Length(Result));
  finally Stream.Free; end;
end;
procedure PutInt(var Data: TBytes; Offset: integer; Value: longword; Width: integer);
var I: integer;
begin
  for I:=0 to Width-1 do Data[Offset+I]:=(Value shr (8*I)) and 255;
end;
procedure PutFloat(var Data: TBytes; Offset: integer; Value: double);
begin Move(Value,Data[Offset],8); end;
procedure PutText(var Data: TBytes; Offset, Width: integer; const Value: string);
var I: integer;
begin
  for I:=0 to Width-1 do
    if I<Length(Value) then Data[Offset+I]:=Ord(Value[I+1]) else Data[Offset+I]:=32;
end;
function Header: TBytes;
var I: integer; LabelText: string;
begin
  SetLength(Result,1251); FillChar(Result[0],Length(Result),0);
  PutInt(Result,0,1251,4); PutText(Result,4,8,'CDCSTAR1');
  PutText(Result,12,4,'W5A'); PutText(Result,16,50,'W5 sort fixture');
  PutInt(Result,66,14,4); PutInt(Result,70,50,4);
  PutFloat(Result,74,2000); PutFloat(Result,82,2000); PutFloat(Result,90,20);
  Result[115]:=4;
  for I:=0 to 3 do begin
    PutInt(Result,206+I*4,1+4*I,4);
    if I=3 then PutInt(Result,426+I*4,2,4) else PutInt(Result,426+I*4,4,4);
  end;
  for I:=1 to 35 do begin
    case I of
      1: LabelText:='RA'; 2: LabelText:='DEC'; 3: LabelText:='Id';
      4: LabelText:='mV'; 14: LabelText:=''; else LabelText:='NA';
    end;
    PutText(Result,646+(I-1)*11,11,LabelText);
  end;
end;
function RecordFor(const ID: string): TBytes;
var Suffix: string;
begin
  if ID='A001' then Suffix:='18fc' else if ID='D001' then Suffix:='0000'
  else if (ID='B001') or (ID='C001') then Suffix:='dc05' else Suffix:='ff7f';
  Result:=Unhex('00512502002a7515'+IntToHex(Ord(ID[1]),2)+'303031'+Suffix);
end;
procedure AddBytes(var Data: TBytes; const More: TBytes);
var Size: integer;
begin
  Size:=Length(Data); SetLength(Data,Size+Length(More));
  if Length(More)>0 then Move(More[0],Data[Size],Length(More));
end;
function DataExpected(Fixture: integer): TBytes;
var I: integer; A,B,C: TBytes;
begin
  Result:=nil;
  if Fixture=5 then exit;
  if Fixture=2 then begin Result:=RecordFor('B001'); exit; end;
  if Fixture=4 then begin
    SetLength(Result,420000); A:=RecordFor('A001');B:=RecordFor('B001');C:=RecordFor('C001');
    for I:=0 to 9999 do begin
      Move(A[0],Result[I*14],14);Move(B[0],Result[140000+I*28],14);Move(C[0],Result[140014+I*28],14);
    end;
  end else begin
    AddBytes(Result,RecordFor('A001')); AddBytes(Result,RecordFor('D001'));
    AddBytes(Result,RecordFor('B001')); AddBytes(Result,RecordFor('C001'));
    AddBytes(Result,RecordFor('E001')); AddBytes(Result,RecordFor('F001'));
  end;
end;
function IndexExpected(Fixture: integer): TBytes;
const Positions: array[0..5] of integer = (0,2,3,1,4,5);
var I, Position: integer; Row: TBytes;
begin
  Result:=nil;
  if Fixture=2 then exit(Unhex('01000000000042303031'));
  for I:=0 to 5 do begin
    SetLength(Row,10); FillChar(Row[0],10,0); Row[0]:=1; Position:=Positions[I];
    PutInt(Row,2,Position,4); PutText(Row,6,4,Chr(Ord('A')+I)+'001'); AddBytes(Result,Row);
  end;
end;
procedure WriteProject(const Folder: string; Fixture: integer);
var Ini: TIniFile; Input, Second: TStringList; I, N: integer; LabelText: string;
begin
  ForceDirectories(Folder+'/out'); ForceDirectories(Folder+'/home');
  Input:=TStringList.Create; Second:=TStringList.Create;
  try
    if Fixture=5 then Input.Add('000.0 +00.0 Z001 001.000')
    else if Fixture=4 then for I:=1 to 10000 do begin Input.Add(Lines[0]);Input.Add(Lines[1]);Input.Add(Lines[2]);end
    else if Fixture=2 then Input.Add(Lines[0])
    else for I:=0 to 5 do
      if (Fixture=3) and (I>=2) then Second.Add(Lines[I]) else Input.Add(Lines[I]);
    Input.LineBreak:=#10; Second.LineBreak:=#10;
    Input.SaveToFile(Folder+'/input.txt');
    if Fixture=3 then Second.SaveToFile(Folder+'/second.txt');
  finally Input.Free; Second.Free; end;
  Ini:=TIniFile.Create(Folder+'/fixture.prj');
  try
    Ini.WriteInteger('Page1','binarycat',0); Ini.WriteInteger('Page1','type',0);
    Ini.WriteString('Page1','shortname','W5A'); Ini.WriteString('Page1','longname','W5 sort fixture');
    Ini.WriteString('Page1','caturl',''); N:=1; if Fixture=3 then N:=2;
    Ini.WriteInteger('Page1','numfiles',N); Ini.WriteString('Page1','inputfiles0','input.txt');
    if Fixture=3 then Ini.WriteString('Page1','inputfiles1','second.txt');
    Ini.WriteInteger('Page2','ratype',3); Ini.WriteInteger('Page2','dectype',1);
    Ini.WriteInteger('Page2','equinox',2000); Ini.WriteInteger('Page2','epoch',2000);
    Ini.WriteInteger('Page2','magmax',20); Ini.WriteInteger('Page2','identifierformat',0);
    Ini.WriteBool('Page2','highprecpm',false); Ini.WriteInteger('Page2','stardrawing',0);
    Ini.WriteInteger('Page2','stardrawingsize',15); Ini.WriteInteger('Page3','numitem',33);
    Ini.WriteBool('Page3','idprefix',false);
    for I:=0 to 40 do begin
      if I<33 then Ini.WriteBool('Page3','field'+IntToStr(I),I<4);
      Ini.WriteInteger('Page3','fieldindex'+IntToStr(I),0);
      Ini.WriteInteger('Page3','fieldlength'+IntToStr(I),0);
      Ini.WriteFloat('Page3','calcA'+IntToStr(I),1); Ini.WriteFloat('Page3','calcB'+IntToStr(I),0);
    end;
    for I:=0 to 3 do begin
      Ini.WriteInteger('Page3','fieldindex'+IntToStr(I),1+6*I);
      case I of 0,1: N:=5; 2: N:=4; else N:=7; end;
      Ini.WriteInteger('Page3','fieldlength'+IntToStr(I),N);
    end;
    Ini.WriteInteger('Page3','fieldindex3',18);
    for I:=1 to 35 do begin
      case I of 1: LabelText:='RA'; 2: LabelText:='DEC';3:LabelText:='Id';4:LabelText:='mV';else LabelText:='NA';end;
      Ini.WriteString('Page3','label'+IntToStr(I),LabelText);
    end;
    for I:=1 to 10 do begin Ini.WriteInteger('Page3','altname'+IntToStr(I),0);Ini.WriteInteger('Page3','altprefix'+IntToStr(I),0);end;
    Ini.WriteInteger('Page4','numfile',0); Ini.WriteString('Page4','ouputdir','out');
    Ini.WriteBool('Page4','index',Fixture<4); Ini.WriteBool('Page4','altindex',false);
    Ini.WriteBool('Page4','prefname',false); Ini.WriteBool('Page4','append',false);
    Ini.UpdateFile;
  finally Ini.Free; end;
end;
procedure RunCatgen(const Folder: string);
var Child: TProcess; Log: TFileStream; Buffer: array[0..8191] of byte;
    Count, I: integer; Deadline: QWord; Messages: TStringList;
procedure Drain;
begin
  while Child.Output.NumBytesAvailable>0 do begin
    Count:=Child.Output.Read(Buffer,SizeOf(Buffer));
    if Count>0 then Log.WriteBuffer(Buffer,Count);
  end;
end;
begin
  Child:=TProcess.Create(nil); Log:=TFileStream.Create(Folder+'/catgen.log',fmCreate);
  try
    Child.Executable:=BinaryPath; Child.Parameters.Add('--project='+Folder+'/fixture.prj');
    Child.CurrentDirectory:=Folder; Child.Options:=[poUsePipes,poStderrToOutPut];
    for I:=1 to GetEnvironmentVariableCount do
      if Copy(GetEnvironmentString(I),1,5)<>'HOME=' then Child.Environment.Add(GetEnvironmentString(I));
    Child.Environment.Add('HOME='+Folder+'/home'); Child.Environment.Values['LC_ALL']:='C';
    Child.Execute; Deadline:=GetTickCount64+120000;
    while Child.Running and (GetTickCount64<Deadline) do begin Drain;Sleep(10);end;
    if Child.Running then begin fpKill(Child.ProcessID,9);Check(false,'catgen timeout');end;
    Child.WaitOnExit; Drain;
    Check(Child.ExitStatus=0,'catgen process status '+IntToStr(Child.ExitStatus));
    Log.Free; Log:=nil;
    Messages:=TStringList.Create;
    try
      Messages.LoadFromFile(Folder+'/catgen.log');
      Writeln('CATGEN_LOG ',ExtractFileName(Folder),' ',Copy(Messages.Text,1,12000));
    finally Messages.Free; end;
  finally Log.Free;Child.Free;end;
end;
procedure CheckRecorded(const Name: string; Actual: TJSONArray);
var Fixtures, Expected: TJSONArray; I,J: integer; Wanted,Got: TJSONObject;
begin
  Fixtures:=TJSONObject(Oracle).Arrays['fixtures'];
  Expected:=nil;
  for I:=0 to Fixtures.Count-1 do
    if Fixtures.Objects[I].Get('fixture','')=Name then Expected:=Fixtures.Objects[I].Arrays['files'];
  Check(Assigned(Expected),'recorded fixture exists');
  if not Assigned(Expected) then exit;
  Check(Expected.Count=Actual.Count,'recorded full file list count');
  if Expected.Count<>Actual.Count then exit;
  for J:=0 to Expected.Count-1 do begin
    Wanted:=Expected.Objects[J];Got:=Actual.Objects[J];
    Check(Wanted.Get('name','')=Got.Get('name',''),'recorded relative path');
    Check(Wanted.Get('size',Int64(-1))=Got.Get('size',Int64(-2)),'recorded byte count');
    Check(Wanted.Get('sha256','')=Got.Get('sha256',''),'recorded full SHA-256');
    Check(Wanted.Get('hex','')=Got.Get('hex',''),'recorded small-file bytes');
  end;
end;
procedure Capture(const Folder, Name: string; Fixture, RepeatRun: integer; Before: integer);
var Search: TSearchRec; Names: TStringList; Files: TJSONArray; Item, CaseReport: TJSONObject;
    Data, Expected: TBytes; I: integer; Filename, Encoded, Mismatch: string;
begin
  Names:=TStringList.Create;Files:=TJSONArray.Create;
  try
    if FindFirst(Folder+'/out/*',faAnyFile,Search)=0 then begin
      repeat if (Search.Name<>'.') and (Search.Name<>'..') then Names.Add(Search.Name);until FindNext(Search)<>0;
      FindClose(Search);
    end;
    Names.Sort;
    for I:=0 to Names.Count-1 do begin
      Filename:=Folder+'/out/'+Names[I]; Data:=ReadBytes(Filename);Encoded:='';
      if Length(Data)<=2048 then Encoded:=Hex(Data);
      Item:=TJSONObject.Create(['name',Names[I],'size',Length(Data),'sha256',FileSHA256(Filename),'hex',Encoded]);Files.Add(Item);
    end;
    CheckRecorded(Name,Files);
    CaseReport:=TJSONObject.Create(['fixture',Name,'repeat',RepeatRun,'files',Files]);
    Cases.Add(CaseReport); Files:=nil;
    if Fixture<4 then Check(Names.Count=52,'complete 52-file inventory')
    else if Fixture=5 then Check(Names.Count=52,'all-rejected inventory with reject.txt')
    else Check(Names.Count=51,'large no-index inventory');
    Data:=ReadBytes(Folder+'/out/w5a.hdr'); Expected:=Header;
    Check(Hex(Data)=Hex(Expected),'source-derived header prediction');
    for I:=1 to 50 do begin
      Filename:=Folder+'/out/w5a'+Format('%.2d',[I])+'.dat'; Data:=ReadBytes(Filename);
      Expected:=nil; if I=1 then Expected:=DataExpected(Fixture);
      Check(Hex(Data)=Hex(Expected),'exact catalog bytes '+ExtractFileName(Filename));
      Mismatch:=CatalogMismatch(Data,Expected);
      if Mismatch<>'' then Writeln('SORT_RECORD_MISMATCH ',Name,' run=',RepeatRun,
        ' file=',ExtractFileName(Filename),' ',Mismatch);
    end;
    if Fixture<4 then begin
      Data:=ReadBytes(Folder+'/out/w5a.ixr');Expected:=IndexExpected(Fixture);
      Check(Hex(Data)=Hex(Expected),'exact search index bytes');
    end else Check(not FileExists(Folder+'/out/w5a.ixr'),'no unrequested index');
    if Fixture=5 then begin
      Data:=ReadBytes(Folder+'/out/reject.txt');
      Check(Hex(Data)=Hex(Unhex('3030302e30202b30302e30205a303031203030312e3030300a')),'rejected line and LF');
    end;
    Check(not FileExists(Folder+'/out/sort.out') and not FileExists(Folder+'/out/SorTemp.mkw'),'no sorter temporary files');
    CaseReport.Add('result',BoolToStr(Failures=Before,'pass','fail'));
    Writeln('SORT_CAPTURE ',CaseReport.AsJSON);
    if Failures=Before then Writeln('PASS: ',Name,' run ',RepeatRun) else Writeln('FAIL: ',Name,' run ',RepeatRun);
  finally Files.Free;Names.Free;end;
end;
var Fixture, RepeatRun, Before: integer; Folder, Name: string; Output: TStringList;
begin
  if ParamCount<>3 then begin Writeln('FAILED: usage: record_vectors CATGEN ABSOLUTE-EMPTY-OUTPUT ORACLE');Halt(2);end;
  Output:=TStringList.Create;
  try Output.LoadFromFile(ParamStr(3));Oracle:=GetJSON(Output.Text);finally Output.Free;end;
  Check((Oracle is TJSONObject) and (TJSONObject(Oracle).Get('schema_version',0)=1),'valid recorded-vector schema');
  BinaryPath:=ExpandFileName(ParamStr(1));Root:=ExpandFileName(ParamStr(2));
  if DirectoryExists(Root) then begin Writeln('FAILED: recording directory must be fresh');Halt(2);end;
  ForceDirectories(Root);Report:=TJSONObject.Create;Cases:=TJSONArray.Create;
  Report.Add('cases',Cases); Report.Add('expected_baseline_source','961c7ad53db4bddba6f0a6afd930b3525cfe5057');
  Report.Add('executable_sha256',FileSHA256(BinaryPath));
  {$ifdef darwin}Report.Add('platform','macOS-arm64');{$else}Report.Add('platform','Linux-aarch64');{$endif}
  try
    for Fixture:=1 to 5 do for RepeatRun:=1 to 2 do begin
      Name:='F'+IntToStr(Fixture);Folder:=Root+'/'+Name+'-'+IntToStr(RepeatRun);Before:=Failures;
      try WriteProject(Folder,Fixture);RunCatgen(Folder);Capture(Folder,Name,Fixture,RepeatRun,Before);
      except on E:Exception do begin Check(false,Name+': '+E.Message);Writeln('FAIL: ',Name,' run ',RepeatRun);end;end;
    end;
    Check(Checks>0,'nonempty recording/check run');
    Report.Add('checks',Checks);Report.Add('failures',Failures);
    Output:=TStringList.Create;
    try Output.Text:=Report.FormatJSON;Output.SaveToFile(Root+'/report.json');finally Output.Free;end;
    Writeln('SORT_SUMMARY checks=',Checks,' failures=',Failures,' cases=',Cases.Count,
      ' executable_sha256=',Report.Get('executable_sha256',''));
    if Failures>0 then Halt(1);
    Writeln('PASS: recorded catgen F1-F5 twice; checks=',Checks);
  finally Oracle.Free;Report.Free;end;
end.
