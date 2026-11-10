// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 NavCeleste contributors
program NetworkBranding;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, SysUtils, DownloadDialog, cu_branding,
  LazHelpHTML_fix, HelpIntfs, LazHelpIntf, u_help, cu_branding_help;
type
  TCaptureViewer = class(THelpViewer)
  public
    LastURL: String;
    Calls: Integer;
    function ShowNode(Node: THelpNode; var ErrMsg: String): TShowHelpResult; override;
    function FindViewer(HelpDB: THelpDatabase; const MimeType: String;
      var ErrMsg: String; out Viewer: THelpViewer): TShowHelpResult;
  end;
var Checks: Integer = 0;
    Download: TDownloadDialog;
    Database: THTMLHelpDatabase;
    Capture: TCaptureViewer;
    Owner: TComponent;
    ErrorText, Directory: String;
    Page: TStringList;
procedure Require(Value: Boolean; const Description: String);
begin
  Inc(Checks);
  if not Value then raise Exception.Create(Description);
  WriteLn('PASS: ', Description);
end;
function TCaptureViewer.ShowNode(Node: THelpNode; var ErrMsg: String): TShowHelpResult;
begin
  LastURL := Node.URL;
  Inc(Calls);
  Result := shrSuccess;
end;
function TCaptureViewer.FindViewer(HelpDB: THelpDatabase; const MimeType: String;
  var ErrMsg: String; out Viewer: THelpViewer): TShowHelpResult;
begin
  Viewer := Self;
  Result := shrSuccess;
end;
begin
  try
    Require(ParamCount = 1, 'isolated test directory supplied');
    Directory := IncludeTrailingPathDelimiter(ExpandFileName(ParamStr(1)));
    Require(not DirectoryExists(Directory), 'fresh help test directory');
    Application.Initialize;
    DefaultDownloadUserAgent := ProductUserAgent('1.2-test');
    Download := TDownloadDialog.Create(nil);
    Require(Download.UserAgent = ProductName + '/1.2-test', 'actual dialog canonical user agent');
    Download.UserAgent := 'Skychart/4';
    Require(Download.UserAgent = DefaultDownloadUserAgent, 'legacy form placeholder resolves centrally');
    Download.UserAgent := 'Fixture/2';
    Require(Download.UserAgent = 'Fixture/2', 'explicit custom user agent preserved');
    Download.Free;
    Capture := TCaptureViewer.Create(nil);
    Owner := TComponent.Create(nil);
    Database := THTMLHelpDatabase.Create(Owner);
    Database.Name := 'TestHelp';
    Database.ID := 'test-help';
    Database.AutoRegister := True;
    Database.OnFindViewer := @Capture.FindViewer;
    UseProductHelpDatabase(Database);
    Require((Database is TProductHelpDatabase) and (Database.Name = 'TestHelp') and
      (Database.ID = 'test-help') and Database.AutoRegister and (Database.Owner = Owner) and
      (Owner.FindComponent('TestHelp') = Database),
      'help adapter preserves owner, component, database and registration identity');
    UseProductHelpDatabase(Database);
    HelpDir := Directory;
    SetHelpDB(Database);
    Require(UseOnlineHelp, 'missing local documentation chooses online help');
    Require(Database.BaseURL = ProductHelpURL, 'canonical online help base');
    ErrorText := '';
    Require(Database.ShowURL('file://old/topic.html', 'Topic', ErrorText) = shrSuccess,
      'actual HTML helper delivers online help');
    Require((Capture.Calls = 1) and (Capture.LastURL = ProductHelpURL),
      'online destination has no obsolete topic suffix: ' + Capture.LastURL);
    ForceDirectories(Directory + 'wiki_doc/en/documentation');
    Page := TStringList.Create;
    Page.Text := '<html><body>Test offline help</body></html>';
    Page.SaveToFile(Directory + 'wiki_doc/en/documentation/start.html');
    Page.Free;
    SetHelpDB(Database);
    Require(not UseOnlineHelp, 'available offline documentation retained');
    Require(Database.ShowURL('file://start.html', 'Topic', ErrorText) = shrSuccess,
      'actual HTML helper delivers local help');
    Require((Capture.Calls = 2) and (Pos('file://', Capture.LastURL) = 1) and
      (Pos('start.html', Capture.LastURL) > 0), 'offline page does not redirect online');
    Database.Free;
    Capture.Free;
    Owner.Free;
    WriteLn('PASS: ', Checks, ' actual network identity checks');
  except on E: Exception do begin WriteLn(StdErr, 'FAILED: ', E.Message); Halt(1); end; end;
end.
