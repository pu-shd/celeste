// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program sqlite_vectors;
{$mode objfpc}{$H+}
uses Interfaces, Forms, StdCtrls, Classes, SysUtils, Math, passqlite, cu_database, cu_catalog, u_constant;
var Raw: TLiteDB; App: TCDCdb; Memo: TMemo; Root, RawPath, AppPath: string;
    Kind, Lat, Lon, Elev, TZ, Name, Element: string;
    Catalog: Tcatalog; AliasRows: TStringList; AliasPath: string;
    TP,Q,EC,AP,AN,IC,H,G,EQ: double; Count: integer=0;
procedure Check(OK: boolean; const Message: string);
begin
  Inc(Count); if not OK then raise Exception.Create('FAILED: '+Message);
  Writeln('PASS ',Message);
end;
begin
  Raw:=nil; App:=nil;
  try
    Check(ParamCount=1,'one isolated scratch folder required');
    Root:=IncludeTrailingPathDelimiter(ParamStr(1));
    Check(DirectoryExists(Root),'scratch parent exists');
    RawPath:=Root+'raw.db'; AppPath:=Root+'application.db';
    if FileExists(RawPath) or FileExists(AppPath) then raise Exception.Create('Refuse existing database');
    Application.Initialize;
    DefaultFormatSettings.DecimalSeparator:='.';
    Raw:=TLiteDB.Create(nil); Raw.SQLiteVersion:=sv3;
    Check(Raw.Use(RawPath),'actual SQLite backend opens');
    Check(Raw.Query('CREATE TABLE fixture (id INTEGER PRIMARY KEY, name TEXT, value REAL)'),'create synthetic table');
    Check(Raw.Query('INSERT INTO fixture VALUES (1,''O''''Brien'',1.25)'),'insert fixed quote-bearing value');
    Check(Raw.QueryOne('SELECT count(*) FROM fixture')='1','count inserted row');
    Check(Raw.Query('SELECT name,value FROM fixture WHERE id=1'),'select row');
    Check(Raw.RowCount=1,'one result row');
    Check((Raw.Results[0][0]='O''Brien') and (Raw.Results[0][1]='1.25'),'exact quoted text and numeric read');
    Raw.StartTransaction;
    Check(Raw.Query('UPDATE fixture SET value=2.5 WHERE id=1'),'transaction update');
    Check(Raw.QueryOne('SELECT value FROM fixture WHERE id=1')='2.5','transaction sees update');
    Raw.Rollback;
    Check(Raw.QueryOne('SELECT value FROM fixture WHERE id=1')='1.25','rollback restores row');
    Check(Raw.Query('DELETE FROM fixture WHERE id=1'),'delete row');
    Check(Raw.QueryOne('SELECT count(*) FROM fixture')='0','delete persisted');
    Raw.Free; Raw:=nil;
    App:=TCDCdb.Create(nil);
    Check(App.ConnectDB(AppPath),'actual application connects SQLite');
    Check(App.CheckDB,'application creates its unchanged schema');
    DBDir:=Root;
    Memo:=TMemo.Create(nil);
    try
      Check(App.LoadCountryList('tools/data/sample/country.dat',Memo),'import reviewed country sample');
      Check(App.LoadWorldLocation('tools/data/sample/world.dat','',true,Memo),'import reviewed world sample');
      Check(App.LoadUSLocation('tools/data/sample/us.dat',true,Memo),'import reviewed US sample');
      Check(App.LoadCometFile('tools/data/sample/Cometsample.dat',Memo),'import reviewed comet sample');
      Check(App.LoadCometFile('tools/data/sample/historical_comet.txt',Memo),'import reviewed historical comet sample');
    finally
      Memo.Free;
    end;
    App.GetCountryISOCode('US-CA',Name);
    Check(Name='US','US state key matches the country import');
    Check(App.GetCityLoc('2988507',Kind,Lat,Lon,Elev,TZ),'read Paris from the world sample');
    Check((Kind='PPLC') and SameValue(StrToFloat(Lat),48.85341) and
      SameValue(StrToFloat(Lon),2.3488),'Paris coordinates and type survive SQLite import');
    Check(App.GetCityLoc('5391959',Kind,Lat,Lon,Elev,TZ),'read San Francisco from the US sample');
    Check((Kind='Populated Place') and SameValue(StrToFloat(Lat),37.77493) and
      SameValue(StrToFloat(Lon),-122.41942) and (StrToFloat(Elev)=16),
      'San Francisco coordinates and elevation survive SQLite import');
    Check(App.GetComElem('0001P',2439875.5,TP,Q,EC,AP,AN,IC,H,G,EQ,Name,Element),'read Halley from the historical sample');
    Check((Name='1P/Halley') and SameValue(Q,0.574864) and SameValue(EC,0.967936) and
      SameValue(H,5.5) and SameValue(G,3.2) and (EQ=2000),
      'Halley orbit and photometry survive SQLite import');
    Check(App.UpdateCity(0,'ZZ','Synthetic Observatory','P','12.5','-45.25','100','0')='','application adds observatory');
    Check(App.GetCityLoc(CdcMinLocid,Kind,Lat,Lon,Elev,TZ),'application reads observatory');
    Check((Kind='P') and (StrToFloat(Lat)=12.5) and (StrToFloat(Lon)=-45.25) and
      (StrToFloat(Elev)=100),'observatory coordinates round trip');
    Check(App.UpdateCity(StrToInt(CdcMinLocid),'ZZ','Synthetic Observatory','P','13.5','-44.25','101','0')='','application updates observatory');
    Check(App.GetCityLoc(CdcMinLocid,Kind,Lat,Lon,Elev,TZ),'reads updated observatory');
    Check((StrToFloat(Lat)=13.5) and (StrToFloat(Elev)=101),'updated numeric values');
    Check(App.DeleteCity(StrToInt(CdcMinLocid))='','application deletes observatory');
    Check(not App.GetCityLoc(CdcMinLocid,Kind,Lat,Lon,Elev,TZ),'deleted observatory absent');
    Check(App.AddCom('W7TEST','2026.1.2.5','2461042.5','1.25','0.5','20','30','40','8','4','Synthetic Comet','2000')='OK!','application inserts comet elements');
    Check(App.GetComElem('W7TEST',2461042.5,TP,Q,EC,AP,AN,IC,H,G,EQ,Name,Element),'application reads comet elements');
    Check((Q=1.25) and (EC=0.5) and (AP=20) and (AN=30) and (IC=40) and
      (H=8) and (G=4) and (EQ=2000),'comet numeric values round trip');
    Check((Name='Synthetic Comet') and (Element='3'),'comet name and element identity');
    App.Free; App:=TCDCdb.Create(nil);
    Check(App.ConnectDB(AppPath),'application reopens database');
    Check(App.CheckDB,'unchanged schema remains valid');
    Check(App.GetComElem('W7TEST',2461042.5,TP,Q,EC,AP,AN,IC,H,G,EQ,Name,Element),'comet persists across reopen');
    App.Free; App:=nil;
    AliasPath:=Root+'varcross.txt';
    Catalog:=TCatalog.Create(nil);
    AliasRows:=TStringList.Create;
    try
      AliasRows.Add('# observer fixture');
      AliasRows.Add('GCVS RT Sgr = My_RT_Sgr');
      AliasRows.Add('invalid designation=should_not_match');
      AliasRows.Add('GCVS =empty_designation');
      AliasRows.SaveToFile(AliasPath);
      Catalog.LoadVariableAlias(Root);
      Check(Catalog.SearchVarAlias('my_rt_sgr',Name) and (Name='RT SGR'),'read private variable alias');
      Check(not Catalog.SearchVarAlias('should_not_match',Name),'skip a malformed variable alias');
      Check(not Catalog.SearchVarAlias('empty_designation',Name),'skip an empty variable designation');
      DeleteFile(AliasPath);
      Catalog.LoadVariableAlias(Root);
      Check(not Catalog.SearchVarAlias('my_rt_sgr',Name),'clear aliases when the file is absent');
    finally
      AliasRows.Free;
      Catalog.Free;
    end;
    Check(Count=47,'exact nonempty check count');
    Writeln('PASS: SQLite application suite checks=',Count);
  except on E: Exception do begin Writeln(StdErr,E.ClassName,': ',E.Message); Halt(1); end; end;
  Raw.Free; App.Free;
  if FileExists(RawPath) then if not DeleteFile(RawPath) then Halt(1);
  if FileExists(AppPath) then if not DeleteFile(AppPath) then Halt(1);
  DeleteFile(Root+'LoadCountryList.log');
  DeleteFile(Root+'LoadWorldLocation.log');
  DeleteFile(Root+'LoadUSLocation.log');
  DeleteFile(Root+'LoadCometFile.log');
end.
