// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
unit cu_htmlview;

{$mode objfpc}{$H+}
{$ifdef LCLCocoa}{$modeswitch objectivec1}{$endif}

interface

uses Classes, SysUtils, Controls, StdCtrls, ExtCtrls
  {$ifndef LCLCocoa}, Forms{$endif};

type
  THTMLLinkEvent = procedure(Sender: TObject; const URL: string) of object;

  TCatoHTMLView = class(TCustomControl)
  private
    FHTML: string;
    FLinks: TStringList;
    FFontSize, FScrollPosition: Integer;
    FOnLink: THTMLLinkEvent;
    {$ifdef LCLCocoa}
    FNativeScroll, FNativeText, FNativeDelegate: Pointer;
    procedure CreateNative;
    procedure ReleaseNative;
    {$else}
    FPortableText: TMemo;
    FPortableLinks: TScrollBox;
    procedure PortableLinkClick(Sender: TObject);
    {$endif}
    procedure Render;
    procedure SetHTML(const Value: string);
    procedure SetFontSize(Value: Integer);
    function GetScrollPosition: Integer;
    procedure SetScrollPosition(Value: Integer);
    procedure ActivateToken(const Token: string);
  protected
    procedure CreateWnd; override;
    procedure DestroyWnd; override;
    procedure Resize; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SetHtmlFromStream(Stream: TStream);
    procedure SelectAll;
    procedure CopyToClipboard;
    property HTML: string read FHTML write SetHTML;
    property VScrollPos: Integer read GetScrollPosition write SetScrollPosition;
  published
    property Align;
    property Anchors;
    property BorderSpacing;
    property Color;
    property DefaultFontSize: Integer read FFontSize write SetFontSize default 12;
    property Font;
    property ParentColor;
    property ParentFont;
    property PopupMenu;
    property TabOrder;
    property TabStop;
    property Visible;
    property OnLink: THTMLLinkEvent read FOnLink write FOnLink;
  end;

implementation

uses Graphics, LCLIntf, cu_htmlcontent
  {$ifdef LCLCocoa}, CocoaAll{$endif};

{$ifdef LCLCocoa}
type
  TCatoHTMLDelegate = objcclass(NSObject, NSTextViewDelegateProtocol)
    ViewOwner: Pointer;
    function textView_clickedOnLink_atIndex(TextView: NSTextView;
      Link: id; CharacterIndex: NSUInteger): ObjCBOOL;
      message 'textView:clickedOnLink:atIndex:';
  end;

function TCatoHTMLDelegate.textView_clickedOnLink_atIndex(TextView: NSTextView;
  Link: id; CharacterIndex: NSUInteger): ObjCBOOL;
var Token: string;
begin
  // Always consume navigation. Only tokens from the current document can
  // reach the application's existing link handler.
  Result := True;
  if (ViewOwner = nil) or (Link = nil) then Exit;
  if Link.isKindOfClass(NSURL) then
    Token := string(NSURL(Link).absoluteString.UTF8String)
  else if Link.isKindOfClass(NSString) then
    Token := string(NSString(Link).UTF8String)
  else Exit;
  TCatoHTMLView(ViewOwner).ActivateToken(Token);
end;

procedure TCatoHTMLView.CreateNative;
var Scroll: NSScrollView; NativeText: NSTextView; Handler: TCatoHTMLDelegate;
  Frame: NSRect;
begin
  if FNativeScroll <> nil then Exit;
  Frame := NSMakeRect(0, 0, ClientWidth, ClientHeight);
  Scroll := NSScrollView.alloc.initWithFrame(Frame);
  FNativeScroll := Pointer(Scroll);
  Scroll.setAutoresizingMask(NSViewWidthSizable or NSViewHeightSizable);
  Scroll.setHasVerticalScroller(True);
  Scroll.setHasHorizontalScroller(False);
  NativeText := NSTextView.alloc.initWithFrame(Frame);
  FNativeText := Pointer(NativeText);
  NativeText.setEditable(False);
  NativeText.setSelectable(True);
  NativeText.setRichText(True);
  NativeText.setImportsGraphics(True);
  NativeText.setVerticallyResizable(True);
  NativeText.setHorizontallyResizable(False);
  NativeText.setMinSize(NSMakeSize(0, ClientHeight));
  NativeText.setMaxSize(NSMakeSize(10000000, 10000000));
  NativeText.setAutoresizingMask(NSViewWidthSizable);
  NativeText.textContainer.setContainerSize(NSMakeSize(ClientWidth, 10000000));
  NativeText.textContainer.setWidthTracksTextView(True);
  Handler := TCatoHTMLDelegate.alloc.init;
  Handler.ViewOwner := Pointer(Self);
  FNativeDelegate := Pointer(Handler);
  NativeText.setDelegate(NSTextDelegateProtocol(Handler));
  Scroll.setDocumentView(NativeText);
  NSView(Handle).addSubview(Scroll);
end;

procedure TCatoHTMLView.ReleaseNative;
begin
  if FNativeText <> nil then begin
    NSTextView(FNativeText).setDelegate(nil);
    NSTextView(FNativeText).release;
    FNativeText := nil;
  end;
  if FNativeDelegate <> nil then begin
    TCatoHTMLDelegate(FNativeDelegate).ViewOwner := nil;
    TCatoHTMLDelegate(FNativeDelegate).release;
    FNativeDelegate := nil;
  end;
  if FNativeScroll <> nil then begin
    NSScrollView(FNativeScroll).removeFromSuperview;
    NSScrollView(FNativeScroll).release;
    FNativeScroll := nil;
  end;
end;
{$endif}

constructor TCatoHTMLView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FLinks := TStringList.Create;
  FFontSize := 12;
  TabStop := True;
  {$ifndef LCLCocoa}
  // Non-macOS compile targets have a portable text/link control. The shipped
  // Apple Silicon application always uses AppKit HTML import above.
  FPortableText := TMemo.Create(Self);
  FPortableText.Parent := Self;
  FPortableText.Align := alClient;
  FPortableText.ReadOnly := True;
  FPortableText.ScrollBars := ssAutoVertical;
  FPortableLinks := TScrollBox.Create(Self);
  FPortableLinks.Parent := Self;
  FPortableLinks.Align := alBottom;
  FPortableLinks.Height := 0;
  {$endif}
end;

destructor TCatoHTMLView.Destroy;
begin
  {$ifdef LCLCocoa}ReleaseNative;{$endif}
  FreeAndNil(FLinks);
  inherited Destroy;
end;

procedure TCatoHTMLView.CreateWnd;
begin
  inherited CreateWnd;
  {$ifdef LCLCocoa}
  CreateNative;
  Render;
  {$endif}
end;

procedure TCatoHTMLView.DestroyWnd;
begin
  {$ifdef LCLCocoa}ReleaseNative;{$endif}
  inherited DestroyWnd;
end;

procedure TCatoHTMLView.Resize;
begin
  inherited Resize;
  {$ifdef LCLCocoa}
  if FNativeScroll <> nil then begin
    NSScrollView(FNativeScroll).setFrame(NSMakeRect(0, 0, ClientWidth, ClientHeight));
    NSTextView(FNativeText).setMinSize(NSMakeSize(0, ClientHeight));
  end;
  {$endif}
end;

procedure TCatoHTMLView.SetHtmlFromStream(Stream: TStream);
var Value: string; Remaining: Int64;
begin
  Remaining := Stream.Size - Stream.Position;
  if (Remaining < 0) or (Remaining > 8 * 1024 * 1024) then
    raise EConvertError.Create('HTML document exceeds the supported size');
  SetLength(Value, SizeInt(Remaining));
  if Remaining > 0 then Stream.ReadBuffer(Value[1], SizeInt(Remaining));
  SetHTML(Value);
end;

procedure TCatoHTMLView.SetHTML(const Value: string);
begin
  if Length(Value) > 8 * 1024 * 1024 then
    raise EConvertError.Create('HTML document exceeds the supported size');
  FHTML := Value;
  Render;
end;

procedure TCatoHTMLView.SetFontSize(Value: Integer);
begin
  // A zero value is the legacy form's not-yet-initialized default.
  if Value = 0 then Value := 12;
  if (Value < 1) or (Value > 256) then
    raise EConvertError.Create('Invalid HTML font size');
  if Value = FFontSize then Exit;
  FFontSize := Value;
  if FHTML <> '' then Render;
end;

{$ifdef LCLCocoa}
// Issue #47: replace each marker ExtractLocalImages left with an attachment
// read from the file, so thumbnails outside the base URL load and a reused
// file name (info.png) always shows the current picture.
function LocalImageAttachment(const Image: TLocalImage): NSAttributedString;
var Data: NSData; Wrapper: NSFileWrapper; Attachment: NSTextAttachment;
  Picture: NSImage; Cell: NSTextAttachmentCell; Path: NSString;
begin
  Result := nil;
  Path := NSString.stringWithUTF8String(PChar(Image.Path));
  Data := NSData.dataWithContentsOfFile(Path);
  if Data = nil then Exit;
  Picture := NSImage.alloc.initWithData(Data);
  if Picture = nil then Exit;
  Wrapper := NSFileWrapper.alloc.initRegularFileWithContents(Data);
  Attachment := NSTextAttachment.alloc.initWithFileWrapper(Wrapper);
  Cell := nil;
  try
    Wrapper.setPreferredFilename(Path.lastPathComponent);
    if (Image.Width > 0) and (Image.Height > 0) then
      Picture.setSize(NSMakeSize(Image.Width, Image.Height));
    Cell := NSTextAttachmentCell.alloc.initImageCell(Picture);
    Attachment.setAttachmentCell(Cell);
    Result := NSAttributedString.attributedStringWithAttachment(Attachment);
  finally
    Cell.release;
    Attachment.release;
    Wrapper.release;
    Picture.release;
  end;
end;

procedure InsertLocalImages(Document: NSMutableAttributedString; const Images: TLocalImages);
var Index: Integer; Range: NSRange; Replacement: NSAttributedString;
begin
  for Index := High(Images) downto 0 do begin
    Range := Document.string_.rangeOfString(
      NSString.stringWithUTF8String(PChar(LocalImageMarker(Index))));
    if Range.location = NSNotFound then Continue;
    Replacement := LocalImageAttachment(Images[Index]);
    if Replacement = nil then
      Document.deleteCharactersInRange(Range)
    else
      Document.replaceCharactersInRange_withAttributedString(Range, Replacement);
  end;
end;
{$endif}

procedure TCatoHTMLView.Render;
var Prepared: string;
  {$ifdef LCLCocoa}
  Bytes: NSData;
  Document: NSMutableAttributedString;
  Options: NSDictionary;
  Images: TLocalImages;
  {$else}
  Index: Integer;
  LinkLabel: TLabel;
  {$endif}
begin
  if FLinks = nil then Exit;
  Prepared := PrepareHTML(FHTML, FLinks);
  {$ifdef LCLCocoa}
  if FNativeText = nil then Exit;
  Prepared := ExtractLocalImages(Prepared, Images);
  Prepared := '<meta charset="utf-8"><style>body {font-family: ' + CSSFontFamily(Font.Name) + '; font-size: ' +
    IntToStr(FFontSize) + 'pt}</style>' + Prepared;
  Bytes := NSData.dataWithBytes_length(PChar(Prepared), Length(Prepared));
  Options := NSDictionary.dictionaryWithObject_forKey(
    NSURL.fileURLWithPath(NSString.stringWithUTF8String(PChar(GetCurrentDir + PathDelim))),
    NSBaseURLDocumentOption);
  Document := NSMutableAttributedString.alloc.initWithHTML_options_documentAttributes(Bytes, Options, nil);
  if Document = nil then raise EConvertError.Create('Native HTML import failed');
  try
    InsertLocalImages(Document, Images);
    NSTextView(FNativeText).textStorage.setAttributedString(Document);
    SetScrollPosition(FScrollPosition);
  finally
    Document.release;
  end;
  {$else}
  FPortableText.Text := HTMLPlainText(FHTML);
  FPortableText.Font.Assign(Font);
  FPortableText.Font.Size := FFontSize;
  while FPortableLinks.ControlCount > 0 do FPortableLinks.Controls[0].Free;
  for Index := 0 to FLinks.Count - 1 do begin
    LinkLabel := TLabel.Create(FPortableLinks);
    LinkLabel.Parent := FPortableLinks;
    LinkLabel.SetBounds(4, Index * 22, 600, 22);
    LinkLabel.AutoSize := False;
    LinkLabel.Caption := FLinks[Index];
    LinkLabel.Hint := FLinks[Index];
    LinkLabel.ShowHint := True;
    LinkLabel.Font.Color := clBlue;
    LinkLabel.Cursor := crHandPoint;
    LinkLabel.Tag := Index;
    LinkLabel.OnClick := @PortableLinkClick;
  end;
  if FLinks.Count = 0 then FPortableLinks.Height := 0
  else FPortableLinks.Height := 88;
  {$endif}
end;

procedure TCatoHTMLView.ActivateToken(const Token: string);
var URL: string;
begin
  if not ResolveLink(Token, FLinks, URL) then Exit;
  if Assigned(FOnLink) then FOnLink(Self, URL)
  else if (Copy(URL, 1, 7) = 'http://') or (Copy(URL, 1, 8) = 'https://') then
    OpenURL(URL);
end;

{$ifndef LCLCocoa}
procedure TCatoHTMLView.PortableLinkClick(Sender: TObject);
begin
  ActivateToken(HTMLLinkPrefix + IntToStr(TControl(Sender).Tag));
end;
{$endif}

function TCatoHTMLView.GetScrollPosition: Integer;
begin
  {$ifdef LCLCocoa}
  if FNativeScroll <> nil then
    FScrollPosition := Round(NSScrollView(FNativeScroll).contentView.bounds.origin.y);
  {$endif}
  Result := FScrollPosition;
end;

procedure TCatoHTMLView.SetScrollPosition(Value: Integer);
begin
  if Value < 0 then Value := 0;
  FScrollPosition := Value;
  {$ifdef LCLCocoa}
  if FNativeText <> nil then begin
    NSTextView(FNativeText).scrollPoint(NSMakePoint(0, Value));
    NSScrollView(FNativeScroll).reflectScrolledClipView(NSScrollView(FNativeScroll).contentView);
  end;
  {$endif}
end;

procedure TCatoHTMLView.SelectAll;
begin
  {$ifdef LCLCocoa}
  if FNativeText <> nil then NSTextView(FNativeText).selectAll(nil);
  {$else}
  FPortableText.SelectAll;
  {$endif}
end;

procedure TCatoHTMLView.CopyToClipboard;
begin
  {$ifdef LCLCocoa}
  if FNativeText <> nil then NSTextView(FNativeText).copy_(nil);
  {$else}
  FPortableText.CopyToClipboard;
  {$endif}
end;

initialization
  RegisterClass(TCatoHTMLView);

end.
