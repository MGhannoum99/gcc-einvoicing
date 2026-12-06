namespace CloudIT.EInvoicing.Core;

/// <summary>
/// Writes XML that is already in canonical form (W3C C14N 1.1) so that hashing our own
/// output equals hashing the canonicalized document:
/// no XML declaration, no whitespace between elements, start and end tags for empty
/// elements, namespace declarations sorted (default first, then by prefix), attributes
/// sorted by name, and C14N escaping. Business Central has no canonicalizer, so we never
/// parse and re-serialize: the text we write is the text we hash.
/// </summary>
codeunit 70100003 "CIT Canonical Xml Writer"
{
    Access = Public;

    var
        Output: TextBuilder;
        OpenElements: List of [Text];
        PendingName: Text;
        PendingNamespacePrefixes: List of [Text];
        PendingNamespaceUris: Dictionary of [Text, Text];
        PendingAttributeNames: List of [Text];
        PendingAttributeValues: Dictionary of [Text, Text];
        StartTagOpen: Boolean;
        NoOpenStartTagErr: Label 'Attributes and namespaces can only be added right after StartElement.';

    procedure Reset()
    begin
        Clear(Output);
        Clear(OpenElements);
        ClearPending();
    end;

    procedure StartElement(QualifiedName: Text)
    begin
        FlushStartTag();
        PendingName := QualifiedName;
        StartTagOpen := true;
    end;

    /// <summary>Declares a namespace on the element just started. Use an empty prefix for the default namespace.</summary>
    procedure AddNamespace(Prefix: Text; Uri: Text)
    begin
        if not StartTagOpen then
            Error(NoOpenStartTagErr);
        PendingNamespacePrefixes.Add(Prefix);
        PendingNamespaceUris.Set(Prefix, Uri);
    end;

    procedure AddAttribute(Name: Text; Value: Text)
    begin
        if not StartTagOpen then
            Error(NoOpenStartTagErr);
        PendingAttributeNames.Add(Name);
        PendingAttributeValues.Set(Name, Value);
    end;

    procedure WriteText(Value: Text)
    begin
        FlushStartTag();
        Output.Append(EscapeText(Value));
    end;

    procedure EndElement()
    var
        Name: Text;
    begin
        FlushStartTag();
        Name := OpenElements.Get(OpenElements.Count());
        OpenElements.RemoveAt(OpenElements.Count());
        Output.Append('</' + Name + '>');
    end;

    /// <summary>Writes a complete element with a text value.</summary>
    procedure Element(QualifiedName: Text; Value: Text)
    begin
        StartElement(QualifiedName);
        WriteText(Value);
        EndElement();
    end;

    procedure ElementWithAttribute(QualifiedName: Text; AttributeName: Text; AttributeValue: Text; Value: Text)
    begin
        StartElement(QualifiedName);
        AddAttribute(AttributeName, AttributeValue);
        WriteText(Value);
        EndElement();
    end;

    /// <summary>Appends a fragment that the caller already wrote in canonical form.</summary>
    procedure WriteCanonicalFragment(Fragment: Text)
    begin
        FlushStartTag();
        Output.Append(Fragment);
    end;

    procedure GetText(): Text
    begin
        FlushStartTag();
        exit(Output.ToText());
    end;

    local procedure FlushStartTag()
    var
        Name: Text;
    begin
        if not StartTagOpen then
            exit;
        Output.Append('<' + PendingName);
        SortTexts(PendingNamespacePrefixes); // '' (default namespace) sorts first
        foreach Name in PendingNamespacePrefixes do
            if Name = '' then
                Output.Append(' xmlns="' + EscapeAttribute(PendingNamespaceUris.Get(Name)) + '"')
            else
                Output.Append(' xmlns:' + Name + '="' + EscapeAttribute(PendingNamespaceUris.Get(Name)) + '"');
        SortTexts(PendingAttributeNames);
        foreach Name in PendingAttributeNames do
            Output.Append(' ' + Name + '="' + EscapeAttribute(PendingAttributeValues.Get(Name)) + '"');
        Output.Append('>');
        OpenElements.Add(PendingName);
        ClearPending();
    end;

    local procedure ClearPending()
    begin
        StartTagOpen := false;
        PendingName := '';
        Clear(PendingNamespacePrefixes);
        Clear(PendingNamespaceUris);
        Clear(PendingAttributeNames);
        Clear(PendingAttributeValues);
    end;

    procedure EscapeText(Value: Text): Text
    var
        CR: Text[1];
    begin
        CR[1] := 13;
        exit(Value.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace(CR, '&#xD;'));
    end;

    procedure EscapeAttribute(Value: Text): Text
    var
        Tab: Text[1];
        LF: Text[1];
        CR: Text[1];
    begin
        Tab[1] := 9;
        LF[1] := 10;
        CR[1] := 13;
        exit(Value.Replace('&', '&amp;').Replace('<', '&lt;').Replace('"', '&quot;')
            .Replace(Tab, '&#x9;').Replace(LF, '&#xA;').Replace(CR, '&#xD;'));
    end;

    /// <summary>Insertion sort by UTF-16 code unit, as C14N requires (AL text comparison is not ordinal).</summary>
    local procedure SortTexts(var Values: List of [Text])
    var
        i: Integer;
        j: Integer;
        Current: Text;
    begin
        for i := 2 to Values.Count() do begin
            Current := Values.Get(i);
            j := i - 1;
            while (j >= 1) and (CompareOrdinal(Values.Get(j), Current) > 0) do begin
                Values.Set(j + 1, Values.Get(j));
                j -= 1;
            end;
            Values.Set(j + 1, Current);
        end;
    end;

    local procedure CompareOrdinal(A: Text; B: Text): Integer
    var
        i: Integer;
        CodeA: Integer;
        CodeB: Integer;
    begin
        for i := 1 to StrLen(A) do begin
            if i > StrLen(B) then
                exit(1);
            CodeA := A[i];
            CodeB := B[i];
            if CodeA <> CodeB then
                exit(CodeA - CodeB);
        end;
        if StrLen(A) < StrLen(B) then
            exit(-1);
        exit(0);
    end;
}
