// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
program native_view;

{$mode objfpc}{$H+}
{$modeswitch objectivec1}

uses cthreads, Interfaces, Forms, Controls, Classes, SysUtils, CocoaAll, fpjson,
  jsonparser, cu_htmlview;

type
  TObserver = class
    Links: TStringList;
    procedure OnLink(Sender: TObject; const URL: string);
  end;

var Checks: Integer = 0;

procedure Require(Condition: Boolean; const Name: string);
begin
  if not Condition then begin
    WriteLn(StdErr, 'FAILED: native HTML ', Name);
    Halt(1);
  end;
  Inc(Checks);
end;

procedure TObserver.OnLink(Sender: TObject; const URL: string);
begin
  Links.Add(URL);
end;

function FindTextView(View: NSView): NSTextView;
var Index: NSUInteger; Child: NSTextView; Children: NSArray;
begin
  if View.isKindOfClass(NSTextView) then Exit(NSTextView(View));
  Children := View.subviews;
  if Children.count > 0 then
    for Index := 0 to Children.count - 1 do begin
      Child := FindTextView(NSView(Children.objectAtIndex(Index)));
      if Child <> nil then Exit(Child);
    end;
  Result := nil;
end;

var
  Form: TForm;
  View: TCatoHTMLView;
  Observer: TObserver;
  Text: NSTextView;
  Storage: NSTextStorage;
  Range: NSRange;
  Attribute: id;
  Index: NSUInteger;
  Images, IndexValue: Integer;
  Fixture, Report, Source, ImagePath, Extra: string;
  Input, Output: TStringList;
  Stream: TStringStream;
  Expected: TJSONData;
  Data: TJSONObject;
  Image: NSImage;
  Bitmap: NSBitmapImageRep;
  PNG: NSData;
  Paste: NSString;
begin
  if ParamCount <> 3 then begin
    WriteLn(StdErr, 'FAILED: native HTML fixture, expectations and report required');
    Halt(2);
  end;
  Fixture := ExpandFileName(ParamStr(1));
  Report := ExpandFileName(ParamStr(3));
  Application.Initialize;
  Input := TStringList.Create;
  Output := TStringList.Create;
  Observer := TObserver.Create;
  Observer.Links := TStringList.Create;
  Form := TForm.CreateNew(nil);
  Expected := nil;
  Data := TJSONObject.Create;
  try
    Input.LoadFromFile(ParamStr(2));
    Expected := GetJSON(Input.Text);
    ImagePath := ExtractFilePath(Report) + 'object.png';
    Image := NSImage.alloc.initWithSize(NSMakeSize(32, 32));
    try
      Image.lockFocus;
      NSColor.blueColor.set_;
      NSBezierPath.fillRect(NSMakeRect(0, 0, 32, 32));
      Image.unlockFocus;
      Bitmap := NSBitmapImageRep(NSBitmapImageRep.imageRepWithData(Image.TIFFRepresentation));
      PNG := Bitmap.representationUsingType_properties(NSPNGFileType, NSDictionary.dictionary);
      Require(PNG <> nil, 'PNG fixture encoded');
      Require(PNG.writeToFile_atomically(NSString.stringWithUTF8String(PChar(ImagePath)), True),
        'PNG fixture written');
    finally
      Image.release;
    end;
    Input.LoadFromFile(Fixture);
    Source := StringReplace(Input.Text, '/work/tests/html/object.svg', ImagePath, [rfReplaceAll]);
    Extra := '';
    for IndexValue := 1 to 120 do Extra := Extra + '<p>Scroll row ' + IntToStr(IndexValue) + '</p>';
    Source := StringReplace(Source, '</body>', Extra + '</body>', []);
    Form.SetBounds(0, 0, 640, 480);
    View := TCatoHTMLView.Create(Form);
    View.Parent := Form;
    View.Align := alClient;
    View.OnLink := @Observer.OnLink;
    Form.Show;
    Application.ProcessMessages;
    Stream := TStringStream.Create(Source);
    try View.SetHtmlFromStream(Stream); finally Stream.Free; end;
    Application.ProcessMessages;
    Text := FindTextView(NSView(View.Handle));
    Require(Text <> nil, 'real AppKit NSTextView hosted in LCL');
    Require(not Text.isEditable and Text.isSelectable, 'read-only selectable content');
    Storage := Text.textStorage;
    Require(Storage.length > 0, 'imported content is nonempty');
    Require(Pos('Test object', string(Text.string_.UTF8String)) > 0, 'object heading rendered');
    Require(Pos('12h 34m', string(Text.string_.UTF8String)) > 0, 'object data rendered');
    Require(Text.delegate <> nil, 'native link delegate installed');
    Index := 0;
    Images := 0;
    while Index < Storage.length do begin
      Attribute := Storage.attribute_atIndex_effectiveRange(NSAttachmentAttributeName, Index, @Range);
      Require(Range.length > 0, 'attachment attribute range parsed');
      if Attribute <> nil then Inc(Images);
      Inc(Index, Range.length);
    end;
    Require(Images = 1, 'local image imported as attachment');
    Index := 0;
    while Index < Storage.length do begin
      Attribute := Storage.attribute_atIndex_effectiveRange(NSLinkAttributeName, Index, @Range);
      Require(Range.length > 0, 'link attribute range parsed');
      if Attribute <> nil then
        Require(NSTextViewDelegateProtocol(Text.delegate).textView_clickedOnLink_atIndex(Text, Attribute, Index),
          'native delegate consumes link navigation');
      Inc(Index, Range.length);
    end;
    Require(Observer.Links.Count = Expected.FindPath('links').Count, 'all native links dispatched');
    for IndexValue := 0 to Observer.Links.Count - 1 do
      Require(Observer.Links[IndexValue] = Expected.FindPath('links').Items[IndexValue].AsString,
        'native callback matches original IPro vector');
    View.SelectAll;
    Require(Text.selectedRange.length = Storage.length, 'select all');
    View.CopyToClipboard;
    Paste := NSPasteboard.generalPasteboard.stringForType(NSPasteboardTypeString);
    Require((Paste <> nil) and (string(Paste.UTF8String) = string(Text.string_.UTF8String)),
      'copy selection to guest pasteboard');
    Text.layoutManager.ensureLayoutForTextContainer(Text.textContainer);
    View.VScrollPos := 100;
    Application.ProcessMessages;
    Require(View.VScrollPos > 0, 'vertical scroll retained');
    View.DefaultFontSize := 18;
    Require(View.DefaultFontSize = 18, 'font size update');
    Form.SetBounds(0, 0, 480, 320);
    Application.ProcessMessages;
    Require(View.ClientWidth > 0, 'resized hosted control');
    Data.Add('result', 'pass');
    Data.Add('checks', Checks);
    Data.Add('links', Observer.Links.Count);
    Data.Add('images', Images);
    Data.Add('backend', 'AppKit NSTextView HTML import');
    Output.Text := Data.FormatJSON;
    Output.SaveToFile(Report);
    WriteLn('CATOASTRO_HTML_TEST ', Data.AsJSON);
    WriteLn('OK: native HTML checks=', Checks, ' failures=0');
  finally
    Form.Free;
    Observer.Links.Free;
    Observer.Free;
    Expected.Free;
    Data.Free;
    Input.Free;
    Output.Free;
  end;
end.
