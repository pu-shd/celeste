// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 catoastro contributors
unit cu_htmlcontent;

{$mode objfpc}{$H+}

interface

uses Classes;

const HTMLLinkPrefix = 'catoastro-link:';

function DecodeHTMLAttribute(const Value: string): string;
function PrepareHTML(const HTML: string; Links: TStrings): string;
function ResolveLink(const Token: string; Links: TStrings; out URL: string): Boolean;
function HTMLPlainText(const HTML: string): string;
function CSSFontFamily(const Name: string): string;

type
  TLocalImage = record
    Path: string;
    Width, Height: Integer;
  end;
  TLocalImages = array of TLocalImage;

function LocalImageMarker(Index: Integer): string;
function ExtractLocalImages(const HTML: string; out Images: TLocalImages): string;

implementation

uses SysUtils, StrUtils, HTMLDefs, LazUTF8;

function CSSFontFamily(const Name: string): string;
var Index: SizeInt; Family: string; Output: TStringBuilder;
begin
  Family := Name;
  if (Family = '') or SameText(Family, 'default') then Family := '-apple-system';
  Output := TStringBuilder.Create;
  try
    Output.Append('"');
    for Index := 1 to Length(Family) do begin
      case Family[Index] of
        #0..#31, '<', '>', '&': Output.Append('\' + IntToHex(Ord(Family[Index]), 1) + ' ');
        '"', '\': begin Output.Append('\'); Output.Append(Family[Index]); end;
      else
        Output.Append(Family[Index]);
      end;
    end;
    Output.Append('"');
    Result := Output.ToString;
  finally
    Output.Free;
  end;
end;

function DecodeHTMLAttribute(const Value: string): string;
var
  Index, Finish, Digit: SizeInt;
  Name, Number, Replacement: string;
  CodePoint: QWord;
  Character: WideChar;
  Valid: Boolean;
  Output: TStringBuilder;
begin
  Output := TStringBuilder.Create;
  try
    Index := 1;
    while Index <= Length(Value) do begin
      if Value[Index] = '&' then begin
        Finish := Index + 1;
        while (Finish <= Length(Value)) and (Finish - Index <= 32) and
          (Value[Finish] <> ';') and not (Value[Finish] in [#9, #10, #13, ' ', '&', '<']) do
          Inc(Finish);
        if (Finish <= Length(Value)) and (Value[Finish] = ';') then begin
          Name := Copy(Value, Index + 1, Finish - Index - 1);
          Replacement := '';
          if (Length(Name) > 1) and (Name[1] = '#') then begin
            Number := Copy(Name, 2, MaxInt);
            Valid := Number <> '';
            if Valid and (Number[1] in ['x', 'X']) then begin
              Delete(Number, 1, 1);
              Valid := Number <> '';
              for Digit := 1 to Length(Number) do
                Valid := Valid and (Number[Digit] in ['0'..'9', 'a'..'f', 'A'..'F']);
              Number := '$' + Number;
            end else
              for Digit := 1 to Length(Number) do
                Valid := Valid and (Number[Digit] in ['0'..'9']);
            if Valid and TryStrToQWord(Number, CodePoint) and
              (CodePoint > 0) and (CodePoint <= $10FFFF) and
              not ((CodePoint >= $D800) and (CodePoint <= $DFFF)) then
              Replacement := UnicodeToUTF8(Cardinal(CodePoint));
          end else if Name = 'apos' then
            Replacement := #39
          else if ResolveHTMLEntityReference(WideString(Name), Character) then
            Replacement := UnicodeToUTF8(Ord(Character));
          if Replacement <> '' then begin
            Output.Append(Replacement);
            Index := Finish + 1;
            Continue;
          end;
        end;
      end;
      Output.Append(Value[Index]);
      Inc(Index);
    end;
    Result := Output.ToString;
  finally
    Output.Free;
  end;
end;

function EndOfTag(const HTML: string; Start: SizeInt): SizeInt;
var Quote: Char;
begin
  Quote := #0;
  Result := Start + 1;
  while Result <= Length(HTML) do begin
    if Quote <> #0 then begin
      if HTML[Result] = Quote then Quote := #0;
    end else if HTML[Result] in [#39, '"'] then
      Quote := HTML[Result]
    else if HTML[Result] = '>' then
      Exit;
    Inc(Result);
  end;
  Result := 0;
end;

function TagName(const Tag: string): string;
var Index, Start: SizeInt;
begin
  Index := 2;
  if (Index <= Length(Tag)) and (Tag[Index] = '/') then Inc(Index);
  Start := Index;
  while (Index <= Length(Tag)) and (Tag[Index] in ['a'..'z', 'A'..'Z', '0'..'9']) do
    Inc(Index);
  Result := LowerCase(Copy(Tag, Start, Index - Start));
end;

function LinkTag(const Tag: string; Links: TStrings): string;
var
  Index, Start, ValueStart, ValueEnd, Cursor: SizeInt;
  Name, Value: string;
  Quote: Char;
  Found: Boolean;
  Output: TStringBuilder;
begin
  Result := Tag;
  if (Length(Tag) < 3) or (Tag[2] = '/') or
    not ((TagName(Tag) = 'a') or (TagName(Tag) = 'area')) then Exit;
  Index := 2 + Length(TagName(Tag));
  Cursor := 1;
  Found := False;
  Output := TStringBuilder.Create;
  try
    while Index < Length(Tag) do begin
      while (Index < Length(Tag)) and (Tag[Index] in [#9, #10, #13, ' ']) do Inc(Index);
      if Tag[Index] in ['/', '>'] then Break;
      Start := Index;
      while (Index < Length(Tag)) and not (Tag[Index] in [#9, #10, #13, ' ', '=', '/', '>']) do Inc(Index);
      if Start = Index then Break;
      Name := LowerCase(Copy(Tag, Start, Index - Start));
      while (Index < Length(Tag)) and (Tag[Index] in [#9, #10, #13, ' ']) do Inc(Index);
      if Tag[Index] <> '=' then Continue;
      Inc(Index);
      while (Index < Length(Tag)) and (Tag[Index] in [#9, #10, #13, ' ']) do Inc(Index);
      Quote := #0;
      if Tag[Index] in [#39, '"'] then begin Quote := Tag[Index]; Inc(Index); end;
      ValueStart := Index;
      if Quote <> #0 then begin
        while (Index < Length(Tag)) and (Tag[Index] <> Quote) do Inc(Index);
        if Tag[Index] <> Quote then raise EConvertError.Create('Unterminated HTML attribute');
      end else
        while (Index < Length(Tag)) and not (Tag[Index] in [#9, #10, #13, ' ', '>']) do Inc(Index);
      ValueEnd := Index;
      if Name = 'href' then begin
        if Found then raise EConvertError.Create('Duplicate HTML link attribute');
        Found := True;
        // IPro HRef retains entity and percent escapes verbatim.
        Value := Copy(Tag, ValueStart, ValueEnd - ValueStart);
        Output.Append(Copy(Tag, Cursor, ValueStart - Cursor));
        Output.Append(HTMLLinkPrefix + IntToStr(Links.Count));
        Links.Add(Value);
        Cursor := ValueEnd;
      end;
      if Quote <> #0 then Inc(Index);
    end;
    Output.Append(Copy(Tag, Cursor, MaxInt));
    Result := Output.ToString;
  finally
    Output.Free;
  end;
end;

function TagAttribute(const Tag, Wanted: string; out Value: string): Boolean;
var Index, Start, ValueStart: SizeInt; Name: string; Quote: Char;
begin
  Result := False;
  Value := '';
  Index := 2 + Length(TagName(Tag));
  while Index < Length(Tag) do begin
    while (Index < Length(Tag)) and (Tag[Index] in [#9, #10, #13, ' ']) do Inc(Index);
    if Tag[Index] in ['/', '>'] then Exit;
    Start := Index;
    while (Index < Length(Tag)) and not (Tag[Index] in [#9, #10, #13, ' ', '=', '/', '>']) do Inc(Index);
    if Start = Index then Exit;
    Name := LowerCase(Copy(Tag, Start, Index - Start));
    while (Index < Length(Tag)) and (Tag[Index] in [#9, #10, #13, ' ']) do Inc(Index);
    if Tag[Index] <> '=' then Continue;
    Inc(Index);
    while (Index < Length(Tag)) and (Tag[Index] in [#9, #10, #13, ' ']) do Inc(Index);
    Quote := #0;
    if Tag[Index] in [#39, '"'] then begin Quote := Tag[Index]; Inc(Index); end;
    ValueStart := Index;
    if Quote <> #0 then
      while (Index < Length(Tag)) and (Tag[Index] <> Quote) do Inc(Index)
    else
      while (Index < Length(Tag)) and not (Tag[Index] in [#9, #10, #13, ' ', '>']) do Inc(Index);
    if Name = Wanted then begin
      Value := DecodeHTMLAttribute(Copy(Tag, ValueStart, Index - ValueStart));
      Exit(True);
    end;
    if Quote <> #0 then Inc(Index);
  end;
end;

function LocalImageMarker(Index: Integer): string;
begin
  Result := 'catoastro-image-' + IntToStr(Index) + ';';
end;

function ImageDimension(const Tag, Name: string): Integer;
var Value: string;
begin
  if not TagAttribute(Tag, Name, Value) or not TryStrToInt(Trim(Value), Result) or
    (Result <= 0) or (Result > 4096) then
    Result := 0;
end;

// AppKit's HTML importer only reads ~/Library files that sit inside its base
// URL, so the macOS view draws the Details thumbnails itself (issue #47).
// Each <img> with an absolute local path becomes a marker that the view
// replaces with an attachment loaded from the file.
function ExtractLocalImages(const HTML: string; out Images: TLocalImages): string;
var Index, Finish, Closing: SizeInt; Tag, Name, Path, LowerHTML: string;
  Output: TStringBuilder;
begin
  Images := nil;
  LowerHTML := LowerCase(HTML);
  Output := TStringBuilder.Create;
  try
    Index := 1;
    while Index <= Length(HTML) do begin
      if Copy(HTML, Index, 4) = '<!--' then begin
        Finish := PosEx('-->', HTML, Index + 4);
        if Finish = 0 then Finish := Length(HTML) - 2;
        Output.Append(Copy(HTML, Index, Finish + 3 - Index));
        Index := Finish + 3;
        Continue;
      end;
      if HTML[Index] = '<' then begin
        Finish := EndOfTag(HTML, Index);
        if Finish = 0 then begin Output.Append(Copy(HTML, Index, MaxInt)); Break; end;
        Tag := Copy(HTML, Index, Finish - Index + 1);
        Name := TagName(Tag);
        Index := Finish + 1;
        if (Name = 'img') and (Tag[2] <> '/') and TagAttribute(Tag, 'src', Path) and
          (Copy(Path, 1, 1) = '/') and (Pos(#0, Path) = 0) then begin
          SetLength(Images, Length(Images) + 1);
          Images[High(Images)].Path := Path;
          Images[High(Images)].Width := ImageDimension(Tag, 'width');
          Images[High(Images)].Height := ImageDimension(Tag, 'height');
          Output.Append(LocalImageMarker(High(Images)));
          Continue;
        end;
        Output.Append(Tag);
        if (Tag[2] <> '/') and ((Name = 'script') or (Name = 'style') or
          (Name = 'textarea') or (Name = 'title')) then begin
          Closing := PosEx('</' + Name, LowerHTML, Index);
          if Closing = 0 then Closing := Length(HTML) + 1;
          Output.Append(Copy(HTML, Index, Closing - Index));
          Index := Closing;
        end;
      end else begin
        Finish := PosEx('<', HTML, Index);
        if Finish = 0 then Finish := Length(HTML) + 1;
        Output.Append(Copy(HTML, Index, Finish - Index));
        Index := Finish;
      end;
    end;
    Result := Output.ToString;
  finally
    Output.Free;
  end;
end;

function PrepareHTML(const HTML: string; Links: TStrings): string;
var Index, Finish, Closing: SizeInt; Tag, Name, LowerHTML: string;
  Output: TStringBuilder;
begin
  Links.Clear;
  LowerHTML := LowerCase(HTML);
  Output := TStringBuilder.Create;
  try
    Index := 1;
    while Index <= Length(HTML) do begin
      if Copy(HTML, Index, 4) = '<!--' then begin
        Finish := PosEx('-->', HTML, Index + 4);
        if Finish = 0 then Finish := Length(HTML) - 2;
        Output.Append(Copy(HTML, Index, Finish + 3 - Index));
        Index := Finish + 3;
        Continue;
      end;
      if HTML[Index] = '<' then begin
        Finish := EndOfTag(HTML, Index);
        if Finish = 0 then begin Output.Append(Copy(HTML, Index, MaxInt)); Break; end;
        Tag := Copy(HTML, Index, Finish - Index + 1);
        Name := TagName(Tag);
        Output.Append(LinkTag(Tag, Links));
        Index := Finish + 1;
        if (Tag[2] <> '/') and ((Name = 'script') or (Name = 'style') or
          (Name = 'textarea') or (Name = 'title')) then begin
          Closing := PosEx('</' + Name, LowerHTML, Index);
          if Closing = 0 then Closing := Length(HTML) + 1;
          Output.Append(Copy(HTML, Index, Closing - Index));
          Index := Closing;
        end;
      end else begin
        Finish := PosEx('<', HTML, Index);
        if Finish = 0 then Finish := Length(HTML) + 1;
        Output.Append(Copy(HTML, Index, Finish - Index));
        Index := Finish;
      end;
    end;
    Result := Output.ToString;
  finally
    Output.Free;
  end;
end;

function ResolveLink(const Token: string; Links: TStrings; out URL: string): Boolean;
var Number: string; Index, LinkIndex: Integer;
begin
  Result := False;
  URL := '';
  if Copy(Token, 1, Length(HTMLLinkPrefix)) <> HTMLLinkPrefix then Exit;
  Number := Copy(Token, Length(HTMLLinkPrefix) + 1, MaxInt);
  if Number = '' then Exit;
  for Index := 1 to Length(Number) do
    if not (Number[Index] in ['0'..'9']) then Exit;
  if not TryStrToInt(Number, LinkIndex) or (LinkIndex < 0) or
    (LinkIndex >= Links.Count) then Exit;
  URL := Links[LinkIndex];
  Result := True;
end;

function HTMLPlainText(const HTML: string): string;
var Index, Finish, Closing: SizeInt; Tag, Name, LowerHTML: string;
  Output: TStringBuilder;
begin
  LowerHTML := LowerCase(HTML);
  Output := TStringBuilder.Create;
  try
    Index := 1;
    while Index <= Length(HTML) do begin
      if Copy(HTML, Index, 4) = '<!--' then begin
        Finish := PosEx('-->', HTML, Index + 4);
        if Finish = 0 then Break;
        Index := Finish + 3;
      end else if HTML[Index] = '<' then begin
        Finish := EndOfTag(HTML, Index);
        if Finish = 0 then Break;
        Tag := Copy(HTML, Index, Finish - Index + 1);
        Name := TagName(Tag);
        Index := Finish + 1;
        if (Tag[2] <> '/') and ((Name = 'script') or (Name = 'style') or (Name = 'head')) then begin
          Closing := PosEx('</' + Name, LowerHTML, Index);
          if Closing = 0 then Break;
          Index := Closing;
        end else if (Name = 'br') or (Name = 'p') or (Name = 'div') or
          (Name = 'tr') or (Name = 'table') or ((Length(Name) = 2) and (Name[1] = 'h')) then
          Output.Append(LineEnding)
        else if (Name = 'td') or (Name = 'th') then Output.Append(#9);
      end else begin
        Finish := PosEx('<', HTML, Index);
        if Finish = 0 then Finish := Length(HTML) + 1;
        Output.Append(DecodeHTMLAttribute(Copy(HTML, Index, Finish - Index)));
        Index := Finish;
      end;
    end;
    Result := Output.ToString;
  finally
    Output.Free;
  end;
end;

end.
