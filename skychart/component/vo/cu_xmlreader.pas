// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
unit cu_xmlreader;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils;
type
  TXMLAttributes = class
  private
    FItems: TStringList;
    function GetCount: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(const AName, AValue: string);
    function Name(Index: Integer): string;
    function Value(Index: Integer): string; overload;
    function Value(const AName: string): string; overload;
    property Count: Integer read GetCount;
  end;
  TXMLStartEvent = procedure(Sender: TObject; Tag: string; Attributes: TXMLAttributes) of object;
  TXMLTextEvent = procedure(Sender: TObject; Text: string) of object;
  TCatoXMLScanner = class(TComponent)
  private
    FInput: TMemoryStream;
  public
    StopParser: Boolean;
    OnStartTag: TXMLStartEvent;
    OnContent, OnEndTag: TXMLTextEvent;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure LoadFromFile(const Filename: string);
    procedure LoadFromString(const Text: string);
    procedure LoadFromBuffer(Buffer: PChar);
    procedure Execute;
  end;
implementation
uses XMLReader, XMLTextReader, XMLUtils;
constructor TXMLAttributes.Create;
begin inherited Create; FItems := TStringList.Create; FItems.CaseSensitive := True; end;
destructor TXMLAttributes.Destroy;
begin FItems.Free; inherited Destroy; end;
procedure TXMLAttributes.Add(const AName, AValue: string);
begin FItems.Add(AName + '=' + AValue); end;
function TXMLAttributes.GetCount: Integer;
begin Result := FItems.Count; end;
function TXMLAttributes.Name(Index: Integer): string;
begin Result := FItems.Names[Index]; end;
function TXMLAttributes.Value(Index: Integer): string;
begin Result := FItems.ValueFromIndex[Index]; end;
function TXMLAttributes.Value(const AName: string): string;
begin Result := FItems.Values[AName]; end;
constructor TCatoXMLScanner.Create(AOwner: TComponent);
begin inherited Create(AOwner); FInput := TMemoryStream.Create; end;
destructor TCatoXMLScanner.Destroy;
begin FInput.Free; inherited Destroy; end;
procedure TCatoXMLScanner.LoadFromFile(const Filename: string);
begin FInput.Clear; FInput.LoadFromFile(Filename); end;
procedure TCatoXMLScanner.LoadFromString(const Text: string);
begin
  FInput.Clear;
  if Length(Text) > 0 then FInput.WriteBuffer(Text[1], Length(Text));
end;
procedure TCatoXMLScanner.LoadFromBuffer(Buffer: PChar);
begin LoadFromString(StrPas(Buffer)); end;
procedure TCatoXMLScanner.Execute;
var
  Reader: TXMLTextReader;
  Settings: TXMLReaderSettings;
  Attributes: TXMLAttributes;
  Text: string;
  procedure FlushText;
  begin
    if (Text <> '') and Assigned(OnContent) and not StopParser then OnContent(Self, Text);
    Text := '';
  end;
begin
  StopParser := False;
  FInput.Position := 0;
  Settings := TXMLReaderSettings.Create;
  Reader := nil;
  try
    // DTDs are unnecessary for the supported VO and XML-RPC documents. Reject
    // them before resolution, including internal entities; no file/network resolver.
    Settings.DisallowDoctype := True;
    Settings.PreserveWhitespace := True;
    Settings.ExpandEntities := True;
    Settings.IgnoreComments := True;
    Settings.CDSectionsAsText := True;
    Settings.Namespaces := False;
    Reader := TXMLTextReader.Create(FInput, '', Settings);
    Text := '';
    while not StopParser and Reader.Read do
      case Reader.NodeType of
        ntText, ntCDATA, ntWhitespace, ntSignificantWhitespace:
          Text := Text + UTF8Encode(Reader.Value);
        ntElement:
          begin
            FlushText;
            if StopParser then Break;
            Attributes := TXMLAttributes.Create;
            try
              if Reader.MoveToFirstAttribute then
                repeat
                  Attributes.Add(UTF8Encode(Reader.Name), UTF8Encode(Reader.Value));
                until not Reader.MoveToNextAttribute;
              Reader.MoveToElement;
              if Assigned(OnStartTag) then OnStartTag(Self, UTF8Encode(Reader.Name), Attributes);
            finally Attributes.Free; end;
          end;
        ntEndElement:
          begin
            FlushText;
            if not StopParser and Assigned(OnEndTag) then OnEndTag(Self, UTF8Encode(Reader.Name));
          end;
      end;
    FlushText;
  finally Reader.Free; Settings.Free; end;
end;
end.
