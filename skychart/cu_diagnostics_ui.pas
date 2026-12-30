// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
unit cu_diagnostics_ui;

{ Error alerts that say what failed and what to try, with a Copy Report
  button that puts a diagnostic report (cu_diagnostics) on the clipboard.

  Upstream shows a bare exception message, such as "Access violation", when
  an error reaches the application. On macOS Celeste catches it here, logs
  it, and offers the report, so a user can send support something useful
  instead of a screenshot of one line. The same alert serves the catalog
  installer, which names the step that failed. }

{$mode objfpc}{$H+}

interface

uses Classes, SysUtils, Forms, Controls, Dialogs, Clipbrd, cu_diagnostics;

type
  TCatalogInstallStep = (cisDownload, cisUnpack, cisActivate);

procedure ShowDiagnosticError(const Summary, Advice, Detail: string);
procedure ShowCatalogInstallError(const Catalog, Url: string; Step: TCatalogInstallStep;
  const Detail: string);
procedure CopyDiagnosticReport;
procedure InstallDiagnosticExceptionHandler;
function CatalogInstallSummary(const Catalog: string; Step: TCatalogInstallStep): string;
function CatalogInstallAdvice(Step: TCatalogInstallStep): string;

implementation

uses cu_branding;

const
  ReportHint = 'Choose Copy Report to copy details you can paste into an email to support.';
  // The same error again within this many seconds is logged but not shown,
  // so an error raised on every redraw cannot stack alerts.
  RepeatSeconds = 3;

type
  TDiagnosticExceptionHandler = class
    procedure HandleException(Sender: TObject; E: Exception);
  end;

var
  Handler: TDiagnosticExceptionHandler = nil;
  Showing: boolean = False;
  LastMessage: string = '';
  LastShown: TDateTime = 0;

function FirstLine(const Text: string): string;
var P: integer;
begin
  Result := Text;
  P := Pos(LineEnding, Result);
  if P > 0 then Result := Copy(Result, 1, P - 1);
end;

procedure ShowDiagnosticError(const Summary, Advice, Detail: string);
var Body: string;
begin
  LogDiagnostic('Error', Summary + LineEnding + Detail);
  if Showing then Exit;
  Showing := True;
  try
    Body := Advice;
    if Detail <> '' then
      Body := Body + LineEnding + LineEnding + 'Error: ' + RedactPaths(FirstLine(Detail));
    Body := Body + LineEnding + LineEnding + ReportHint;
    if QuestionDlg(Summary, Body, mtError,
      [mrOK, 'OK', 'IsDefault', mrYes, 'Copy Report'], 0) = mrYes then
      Clipboard.AsText := DiagnosticReport(Summary, Detail);
  finally
    Showing := False;
  end;
end;

function CatalogInstallSummary(const Catalog: string; Step: TCatalogInstallStep): string;
begin
  case Step of
    cisDownload: Result := ProductName + ' couldn''t download “' + Catalog + '”.';
    cisUnpack: Result := ProductName + ' downloaded “' + Catalog + '” but couldn''t unpack it.';
  else
    Result := ProductName + ' installed the files for “' + Catalog +
      '” but couldn''t add the catalog to your charts.';
  end;
end;

function CatalogInstallAdvice(Step: TCatalogInstallStep): string;
begin
  case Step of
    cisDownload: Result := 'Check your internet connection and try again. If it keeps ' +
      'failing, the catalog server may be unavailable for a while.';
    cisUnpack: Result := 'Make sure your Mac has free disk space, then try again.';
  else
    Result := 'Quit and reopen ' + ProductName + ', then install the catalog again. ' +
      'Keep only one copy of ' + ProductName + ' open while you do.';
  end;
end;

procedure ShowCatalogInstallError(const Catalog, Url: string; Step: TCatalogInstallStep;
  const Detail: string);
var Full: string;
begin
  Full := Detail;
  if Url <> '' then
    Full := Full + LineEnding + 'Source: ' + Url;
  ShowDiagnosticError(CatalogInstallSummary(Catalog, Step), CatalogInstallAdvice(Step), Full);
end;

procedure CopyDiagnosticReport;
begin
  LogDiagnostic('Report', 'Copied from the Help menu');
  Clipboard.AsText := DiagnosticReport('', '');
  QuestionDlg('The diagnostic report is on the clipboard.',
    'Paste it into an email to support, with a note about what you were doing. ' +
    'It lists the ' + ProductName + ' and macOS versions and recent errors, ' +
    'not your location or settings.',
    mtInformation, [mrOK, 'OK', 'IsDefault'], 0);
end;

procedure TDiagnosticExceptionHandler.HandleException(Sender: TObject; E: Exception);
var Detail: string;
begin
  Detail := ExceptionDetail(E);
  if (E.Message = LastMessage) and ((Now - LastShown) * SecsPerDay < RepeatSeconds) then
  begin
    LogDiagnostic('Repeated error', Detail);
    LastShown := Now;
    Exit;
  end;
  LastMessage := E.Message;
  LastShown := Now;
  ShowDiagnosticError(ProductName + ' ran into an unexpected problem.',
    'You can keep working. If it happens again, quit and reopen ' + ProductName + '.',
    Detail);
end;

procedure InstallDiagnosticExceptionHandler;
begin
  if Handler = nil then Handler := TDiagnosticExceptionHandler.Create;
  Application.OnException := @Handler.HandleException;
end;

finalization
  Handler.Free;

end.
