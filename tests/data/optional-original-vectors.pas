// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program OptionalOriginalVectors;
{$mode objfpc}{$H+}{$codepage utf8}
uses cthreads, Interfaces, Forms, Controls, StdCtrls, Classes, SysUtils, Math, FileUtil,
     pu_about, u_constant, cu_optionalstars_ui, cu_optionalstars, cu_hipparcos, cu_filehash, gcatunit;
type
  TObservation = record
    Present, Seen: Boolean;
    RA, Dec, V, PMRA, PMDec, PX: Double;
  end;
  TDecider = class
    Accept: Boolean;
    Current: TForm;
    procedure Shown(Sender: TObject);
    procedure Decide(Data: PtrInt);
  end;
  TMirror = class
    Source: String;
    Calls: Integer;
    procedure Download(const URL, Destination: String);
  end;
var Observations: array[1..120416] of TObservation;
    Decider: TDecider; Mirror: TMirror; Downloader: TOriginalDownloader;
    Dialog: TForm; Memo: TMemo; About: Tf_about; Spec: THipSourceSpec;
    Root, Catalog, Original, Line, IDText: String; Stream: TFileStream;
    Header: TCatHeader; Info: TCatHdrInfo; Version, Region, HIP, Count, Negative, Zero: Integer;
    Filter, OK: Boolean; Row: GCatRec; Settings: TFormatSettings;
    MaxPosition, MaxMagnitude, MaxMotion, MaxParallax, ErrorRA, ErrorDec: Double;
procedure Require(Value: Boolean; const Description: String);
begin if not Value then raise Exception.Create(Description); end;
procedure TDecider.Shown(Sender: TObject);
begin Current := TForm(Sender); Application.QueueAsyncCall(@Decide, 0); end;
procedure TDecider.Decide(Data: PtrInt);
begin
  if Accept then TButton(Current.FindComponent('AcceptHipTerms')).Click
  else TButton(Current.FindComponent('DeclineHipTerms')).Click;
end;
procedure TMirror.Download(const URL, Destination: String);
begin
  Inc(Calls);
  Require(URL = ProductionHipparcosSource.URL, 'Production original-source URL');
  Require(FileSHA256(ExtractFileDir(Destination) + '/TERMS.txt') = OptionalHipTermsSHA256,
    'Acceptance recorded before download');
  Require(CopyFile(Source, Destination, False), 'Pinned private original mirror copied');
end;
function Decision(Accept: Boolean): Boolean;
begin
  Decider.Accept := Accept; Dialog := CreateHipTermsDialog(nil);
  try Dialog.OnShow := @Decider.Shown; Result := Dialog.ShowModal = mrYes;
  finally Dialog.Free; end;
end;
function Value(First, Width: Integer): Double;
begin Result := StrToFloat(Trim(Copy(Line, First, Width)), Settings); end;
procedure Compare(Actual, Expected, Bound: Double; var Maximum: Double);
var Error: Double;
begin
  Require(not IsNan(Actual) and not IsInfinite(Actual), 'Finite native observation');
  Error := Abs(Actual - Expected); Maximum := Max(Maximum, Error);
  Require(Error <= Bound, 'Original-source observation exceeds recorded numeric bound');
end;
begin
  try
    Require((ParamCount = 2) or (ParamCount = 3), 'Expected private root, converter and optional pinned mirror');
    Application.Initialize; Settings := DefaultFormatSettings; Settings.DecimalSeparator := '.';
    Root := ParamStr(1); Spec := ProductionHipparcosSource;
    LoadOptionalHipMetadata(ExtractFileDir(ExtractFileDir(ExtractFileDir(
      ExtractFileDir(ParamStr(2))))) + '/metadata/optional-hipparcos.json');
    Decider := TDecider.Create; Mirror := TMirror.Create; Downloader := TOriginalDownloader.Create;
    try
      Require(not Decision(False), 'Actual decline action');
      Require(InstallOptionalHipparcos(Root, ParamStr(2), False, nil, Spec) = hirDeclined,
        'Decline returns without work');
      Require(not DirectoryExists(Root) and (Mirror.Calls = 0), 'Decline leaves nothing installed');
      Memo := TMemo.Create(nil);
      try
        Memo.Lines.Text := 'Original authors preserved'; AppendOptionalHipCredit(Memo, Root);
        Require(Pos(OptionalHipTerms, Memo.Text) = 0, 'No installed credit before acceptance');
        Require(Decision(True), 'Actual accept action');
        if ParamCount = 3 then begin
          Mirror.Source := ParamStr(3);
          Require(InstallOptionalHipparcos(Root, ParamStr(2), True, @Mirror.Download, Spec) = hirInstalled,
            'Accepted original mirror converts privately');
          Require(Mirror.Calls = 1, 'Exactly one accepted mirror download');
        end else begin
          Downloader.Owner := nil;
          Require(InstallOptionalHipparcos(Root, ParamStr(2), True, @Downloader.Download, Spec) = hirInstalled,
            'Accepted original-source UI download converts privately');
        end;
        Require(OptionalHipparcosInstalled(Root), 'Complete production installation validates');
        PrivateCatalogDir := Root;
        About := Tf_about.Create(nil);
        try
          About.Show; Application.ProcessMessages;
          About.PageControl1.ActivePage := About.Page2; Application.ProcessMessages;
          Require(About.Memo1.IsVisible and (Pos(OptionalHipTerms, About.Memo1.Text) > 0),
            'Actual visible About Authors tab contains exact installed ESA credit');
          Require(Pos('Patrick Chevalley', About.Memo1.Text) > 0, 'Actual About retains original author');
          Require(About.ScriptCredit.Caption = 'made using RemObjects Pascal Script', 'Actual About retains required Script credit');
        finally About.Free; end;
        AppendOptionalHipCredit(Memo, Root);
        Require((Pos(OptionalHipTerms, Memo.Text) > 0) and
          (Pos('Original authors preserved', Memo.Text) > 0), 'Conditional actual memo credit retains authors');
      finally Memo.Free; end;
      Original := Root + '/' + OptionalHipDirectory + '/hip_main.dat';
      Require(FileSHA256(Original) = Spec.SourceSHA256, 'Original source bytes preserved');
      Stream := TFileStream.Create(Original, fmOpenRead);
      try
        SetLength(Line,451);
        while Stream.Position < Stream.Size do begin
          Stream.ReadBuffer(Line[1],451);
          if (Trim(Copy(Line,52,12)) = '') or (Trim(Copy(Line,42,5)) = '') then Continue;
          HIP := StrToInt(Trim(Copy(Line,9,6)));
          Require((HIP >= 1) and (HIP <= 120416) and not Observations[HIP].Present, 'Unique bounded original ID');
          with Observations[HIP] do begin
            Present := True; RA := Value(52,12); Dec := Value(65,12); V := Value(42,5);
            PMRA := Value(88,8) / 1000; PMDec := Value(97,8) / 1000; PX := Value(80,7) / 1000;
          end;
        end;
      finally Stream.Free; end;
      Catalog := OptionalHipCatalogPath(Root); SetGCatPath(Catalog,'star');
      GetGCatInfo(Header,Info,Version,Filter,OK);
      Require(OK and (Version = rtStar) and (Header.Epoch = 1991.25) and
        (Header.Equinox = 2000) and (Trim(Header.flabel[4]) = 'mV'), 'Original epoch and V frame');
      Count := 0;
      for Region := 1 to 50 do begin
        OpenGCatFileNum(Region,OK); Require(OK, 'Native region opens');
        while True do begin
          OK := True; ReadGCat(Row,OK,False); if not OK then Break;
          Require(Copy(Row.star.id,1,3) = 'HIP', 'Complete HIP identifier prefix');
          IDText := Trim(Copy(Row.star.id,4,Length(Row.star.id))); HIP := StrToInt(IDText);
          Require((HIP >= 1) and (HIP <= 120416) and (IntToStr(HIP) = IDText), 'Canonical complete identifier');
          with Observations[HIP] do begin
            Require(Present and not Seen, 'Every native ID matches exactly one original observation'); Seen := True;
            ErrorRA := Abs(Row.ra - RA); ErrorRA := Min(ErrorRA, Abs(ErrorRA - 360));
            ErrorDec := Abs(Row.dec - Dec); MaxPosition := Max(MaxPosition,Max(ErrorRA,ErrorDec));
            Require(Max(ErrorRA,ErrorDec) <= 0.5 / 3600000 + 5.1e-10, 'Half-milliarcsecond native position bound');
            Compare(Row.star.magv,V,0.00101,MaxMagnitude);
            Compare(Row.star.pmra,PMRA,Max(1e-6,Abs(PMRA)*2e-7),MaxMotion);
            Compare(Row.star.pmdec,PMDec,Max(1e-6,Abs(PMDec)*2e-7),MaxMotion);
            Compare(Row.star.px,PX,Max(1e-6,Abs(PX)*2e-7),MaxParallax);
            Require((Row.star.magb = 99) and (Row.star.magr = 99) and
              (Trim(Row.star.comment) = 'NO_BP NO_RP'), 'Unmeasured BP/RP remain unknown');
            if PX < 0 then begin Require(Row.star.px < 0, 'Negative parallax retained'); Inc(Negative); end;
            if (PMRA = 0) or (PMDec = 0) then Inc(Zero);
          end;
          Inc(Count);
        end;
        CloseGCat;
      end;
      for HIP := 1 to 120416 do Require(Observations[HIP].Present = Observations[HIP].Seen, 'No source row omitted');
      Require((Count = 117955) and (Negative > 0) and (Zero > 0), 'Full original source coverage');
      WriteLn('PASS: original optional observations=',Count,' negative_parallax=',Negative,' measured_zero_motion=',Zero);
      WriteLn('MAX position_deg=',MaxPosition:0:12,' magnitude=',MaxMagnitude:0:9,
        ' motion_arcsec_year=',MaxMotion:0:12,' parallax_arcsec=',MaxParallax:0:12);
      WriteLn('PASS: actual decline and accept, pinned private conversion, conditional credits, original bytes preserved');
      Flush(Output);
    finally Downloader.Free; Mirror.Free; Decider.Free; end;
  except on E: Exception do begin WriteLn(StdErr,'FAILED: ',E.Message); Halt(1); end; end;
end.
