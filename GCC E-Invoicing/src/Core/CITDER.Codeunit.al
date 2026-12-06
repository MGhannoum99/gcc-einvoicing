namespace CloudIT.EInvoicing.Core;

/// <summary>
/// Minimal ASN.1 DER encoder and reader: enough for a PKCS#10 certificate request,
/// an EC public key, an ECDSA signature and reading fields from an X.509 certificate.
/// </summary>
codeunit 70100001 "CIT DER"
{
    Access = Public;

    var
        Bytes: Codeunit "CIT Bytes";
        InvalidDerErr: Label 'The certificate data is not valid DER at position %1.', Comment = '%1 = byte position';

    procedure Tlv(Tag: Integer; Content: List of [Integer]; var Result: List of [Integer])
    begin
        Clear(Result);
        Result.Add(Tag);
        AppendLength(Content.Count(), Result);
        Bytes.Append(Result, Content);
    end;

    local procedure AppendLength(Length: Integer; var Result: List of [Integer])
    var
        LengthBytes: List of [Integer];
        i: Integer;
    begin
        if Length < 128 then begin
            Result.Add(Length);
            exit;
        end;
        while Length > 0 do begin
            LengthBytes.Insert(1, Length mod 256);
            Length := Length div 256;
        end;
        Result.Add(128 + LengthBytes.Count());
        for i := 1 to LengthBytes.Count() do
            Result.Add(LengthBytes.Get(i));
    end;

    procedure Sequence(Content: List of [Integer]; var Result: List of [Integer])
    begin
        Tlv(48, Content, Result); // 0x30
    end;

    procedure SetOf(Content: List of [Integer]; var Result: List of [Integer])
    begin
        Tlv(49, Content, Result); // 0x31
    end;

    procedure ContextConstructed(TagNumber: Integer; Content: List of [Integer]; var Result: List of [Integer])
    begin
        Tlv(160 + TagNumber, Content, Result); // 0xA0 + n
    end;

    /// <summary>Encodes an unsigned big-endian value as a DER INTEGER.</summary>
    procedure UnsignedInteger(Value: List of [Integer]; var Result: List of [Integer])
    var
        Content: List of [Integer];
        i: Integer;
        Started: Boolean;
    begin
        for i := 1 to Value.Count() do begin
            if Value.Get(i) <> 0 then
                Started := true;
            if Started then
                Content.Add(Value.Get(i));
        end;
        if Content.Count() = 0 then
            Content.Add(0);
        if Content.Get(1) >= 128 then
            Content.Insert(1, 0);
        Tlv(2, Content, Result);
    end;

    procedure SmallInteger(Value: Integer; var Result: List of [Integer])
    var
        Content: List of [Integer];
    begin
        Content.Add(Value);
        Tlv(2, Content, Result);
    end;

    procedure ObjectIdentifier(Oid: Text; var Result: List of [Integer])
    var
        Parts: List of [Text];
        Content: List of [Integer];
        Arc: BigInteger;
        Encoded: List of [Integer];
        First: Integer;
        Second: Integer;
        i: Integer;
    begin
        Parts := Oid.Split('.');
        Evaluate(First, Parts.Get(1));
        Evaluate(Second, Parts.Get(2));
        Content.Add(First * 40 + Second);
        for i := 3 to Parts.Count() do begin
            Evaluate(Arc, Parts.Get(i));
            Clear(Encoded);
            Encoded.Add(Arc mod 128);
            Arc := Arc div 128;
            while Arc > 0 do begin
                Encoded.Insert(1, 128 + (Arc mod 128));
                Arc := Arc div 128;
            end;
            Bytes.Append(Content, Encoded);
        end;
        Tlv(6, Content, Result);
    end;

    procedure Utf8String(Value: Text; var Result: List of [Integer])
    var
        Content: List of [Integer];
    begin
        Bytes.FromTextUtf8(Value, Content);
        Tlv(12, Content, Result);
    end;

    procedure PrintableString(Value: Text; var Result: List of [Integer])
    var
        Content: List of [Integer];
    begin
        Bytes.FromTextUtf8(Value, Content);
        Tlv(19, Content, Result);
    end;

    procedure OctetString(Content: List of [Integer]; var Result: List of [Integer])
    begin
        Tlv(4, Content, Result);
    end;

    procedure BitString(Content: List of [Integer]; var Result: List of [Integer])
    var
        WithPadding: List of [Integer];
    begin
        WithPadding.Add(0); // no unused bits
        Bytes.Append(WithPadding, Content);
        Tlv(3, WithPadding, Result);
    end;

    /// <summary>One relative distinguished name: SET { SEQUENCE { OID, value } }.</summary>
    procedure Rdn(Oid: Text; Value: Text; Printable: Boolean; var Result: List of [Integer])
    var
        AttrType: List of [Integer];
        AttrValue: List of [Integer];
        Pair: List of [Integer];
        Seq: List of [Integer];
    begin
        ObjectIdentifier(Oid, AttrType);
        if Printable then
            PrintableString(Value, AttrValue)
        else
            Utf8String(Value, AttrValue);
        Bytes.Append(Pair, AttrType);
        Bytes.Append(Pair, AttrValue);
        Sequence(Pair, Seq);
        SetOf(Seq, Result);
    end;

    /// <summary>Converts a raw ECDSA signature (R || S, 64 bytes, as Azure Key Vault returns it) to DER.</summary>
    procedure EcdsaRawToDer(Raw: List of [Integer]; var Result: List of [Integer])
    var
        R: List of [Integer];
        S: List of [Integer];
        RInt: List of [Integer];
        SInt: List of [Integer];
        Content: List of [Integer];
        Half: Integer;
    begin
        Half := Raw.Count() div 2;
        Bytes.Slice(Raw, 1, Half, R);
        Bytes.Slice(Raw, Half + 1, Half, S);
        UnsignedInteger(R, RInt);
        UnsignedInteger(S, SInt);
        Bytes.Append(Content, RInt);
        Bytes.Append(Content, SInt);
        Sequence(Content, Result);
    end;

    /// <summary>SubjectPublicKeyInfo for a secp256k1 key from its X and Y coordinates.</summary>
    procedure Secp256k1PublicKeyInfo(X: List of [Integer]; Y: List of [Integer]; var Result: List of [Integer])
    var
        AlgOid: List of [Integer];
        CurveOid: List of [Integer];
        AlgContent: List of [Integer];
        AlgSeq: List of [Integer];
        Point: List of [Integer];
        PointBits: List of [Integer];
        Content: List of [Integer];
    begin
        ObjectIdentifier('1.2.840.10045.2.1', AlgOid); // id-ecPublicKey
        ObjectIdentifier('1.3.132.0.10', CurveOid); // secp256k1
        Bytes.Append(AlgContent, AlgOid);
        Bytes.Append(AlgContent, CurveOid);
        Sequence(AlgContent, AlgSeq);
        Point.Add(4); // uncompressed point
        Bytes.Append(Point, X);
        Bytes.Append(Point, Y);
        BitString(Point, PointBits);
        Bytes.Append(Content, AlgSeq);
        Bytes.Append(Content, PointBits);
        Sequence(Content, Result);
    end;

    // ---------- Reading ----------

    /// <summary>Reads the TLV header at Position (1-based). Returns the content start and length.</summary>
    procedure ReadHeader(Data: List of [Integer]; Position: Integer; var Tag: Integer; var ContentStart: Integer; var ContentLength: Integer)
    var
        LengthByte: Integer;
        LengthBytes: Integer;
        i: Integer;
    begin
        if Position > Data.Count() then
            Error(InvalidDerErr, Position);
        Tag := Data.Get(Position);
        LengthByte := Data.Get(Position + 1);
        if LengthByte < 128 then begin
            ContentLength := LengthByte;
            ContentStart := Position + 2;
            exit;
        end;
        LengthBytes := LengthByte - 128;
        ContentLength := 0;
        for i := 1 to LengthBytes do
            ContentLength := ContentLength * 256 + Data.Get(Position + 1 + i);
        ContentStart := Position + 2 + LengthBytes;
    end;

    /// <summary>Position of the element after the one starting at Position.</summary>
    procedure NextPosition(Data: List of [Integer]; Position: Integer): Integer
    var
        Tag: Integer;
        ContentStart: Integer;
        ContentLength: Integer;
    begin
        ReadHeader(Data, Position, Tag, ContentStart, ContentLength);
        exit(ContentStart + ContentLength);
    end;

    /// <summary>The whole element (header and content) starting at Position.</summary>
    procedure ElementAt(Data: List of [Integer]; Position: Integer; var Result: List of [Integer])
    begin
        Bytes.Slice(Data, Position, NextPosition(Data, Position) - Position, Result);
    end;

    procedure ContentAt(Data: List of [Integer]; Position: Integer; var Result: List of [Integer])
    var
        Tag: Integer;
        ContentStart: Integer;
        ContentLength: Integer;
    begin
        ReadHeader(Data, Position, Tag, ContentStart, ContentLength);
        Bytes.Slice(Data, ContentStart, ContentLength, Result);
    end;
}
