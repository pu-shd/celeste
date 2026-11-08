// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program xml_events;
{$mode objfpc}{$H+}
uses Classes, SysUtils, cu_xmlreader;
type TObserver = class
  Events: TStringList;
  Scanner: TCatoXMLScanner;
  StopAtRoot: Boolean;
  procedure Start(Sender: TObject; Tag: string; Attrs: TXMLAttributes);
  procedure Content(Sender: TObject; Text: string);
  procedure Finish(Sender: TObject; Tag: string);
end;
var Checks: Integer = 0;
procedure Require(OK: Boolean; const LabelText: string);
begin
  if not OK then begin WriteLn(StdErr, 'FAILED: XML ', LabelText); Halt(1); end;
  Inc(Checks);
end;
procedure TObserver.Start(Sender: TObject; Tag: string; Attrs: TXMLAttributes);
begin
  Events.Add('+' + Tag);
  if Tag = 'root' then begin
    Require(Attrs.Count = 1, 'attribute count');
    Require(Attrs.Name(0) = 'a', 'attribute name');
    Require(Attrs.Value(0) = 'A&B', 'indexed attribute decoding');
    Require(Attrs.Value('a') = 'A&B', 'named attribute decoding');
    Require(Attrs.Value('absent') = '', 'missing attribute');
  end;
  if StopAtRoot then Scanner.StopParser := True;
end;
procedure TObserver.Content(Sender: TObject; Text: string);
begin Events.Add('=' + Text); end;
procedure TObserver.Finish(Sender: TObject; Tag: string);
begin Events.Add('-' + Tag); end;
procedure Parse(Observer: TObserver; const XML: string);
begin
  Observer.Events.Clear;
  Observer.Scanner.LoadFromString(XML);
  Observer.Scanner.Execute;
end;
procedure Reject(Observer: TObserver; const XML, LabelText: string);
var Failed: Boolean;
begin
  Failed := False;
  try Parse(Observer, XML); except on E: Exception do Failed := True; end;
  Require(Failed, LabelText);
end;
var O: TObserver;
begin
  O := TObserver.Create;
  O.Events := TStringList.Create;
  O.Scanner := TCatoXMLScanner.Create(nil);
  try
    O.Scanner.OnStartTag := @O.Start;
    O.Scanner.OnContent := @O.Content;
    O.Scanner.OnEndTag := @O.Finish;
    Parse(O, '<root a="A&amp;B">A<![CDATA[B]]>&amp;&#67;<empty/></root>');
    Require(O.Events.CommaText = '+root,=AB&C,+empty,-empty,-root', 'text coalescing and empty elements');
    Reject(O, '<root a="A&amp;B"><child></root>', 'mismatched tags fail');
    Reject(O, '<!DOCTYPE x SYSTEM "file:///must-never-be-read"><x/>', 'external DTD rejected');
    Reject(O, '<!DOCTYPE x [<!ENTITY e "text">]><x>&e;</x>', 'internal DTD rejected');
    Reject(O, '<x>&unknown;</x>', 'undefined entity rejected');
    Reject(O, '<x/><y/>', 'multiple roots rejected');
    O.StopAtRoot := True;
    Parse(O, '<root a="A&amp;B"><child/></root>');
    Require(O.Events.Count = 1, 'early stop prevents later callbacks');
    O.StopAtRoot := False;
    Parse(O, '<x/>');
    Require(O.Events.CommaText = '+x,-x', 'reuse resets stop state');
    WriteLn('CATOASTRO_XML_TEST result=pass checks=', Checks);
  finally O.Scanner.Free; O.Events.Free; O.Free; end;
end.
