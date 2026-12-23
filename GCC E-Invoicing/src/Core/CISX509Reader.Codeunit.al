namespace CloudIT.EInvoicing.Core;

/// <summary>
/// Reads the fields ZATCA needs from a DER X.509 certificate:
/// serial number (decimal), issuer name, public key info and the CA's signature.
/// </summary>
codeunit 70827577 "CIS X509 Reader"
{
    Access = Public;

    var
        Der: Codeunit "CIS DER";
        Bytes: Codeunit "CIS Bytes";
        CertDer: List of [Integer];
        TbsPosition: Integer;
        SerialPosition: Integer;
        IssuerPosition: Integer;
        ValidityPosition: Integer;
        SpkiPosition: Integer;
        SignatureValuePosition: Integer;
        XmlDateTimeTxt: Label '%1-%2-%3T%4:%5:%6Z', Locked = true;

    /// <summary>Loads a certificate from Base64 DER (ZATCA's binarySecurityToken decoded once).</summary>
    procedure LoadFromBase64(CertificateBase64: Text)
    var
        Tag: Integer;
        ContentStart: Integer;
        ContentLength: Integer;
        Position: Integer;
        SignatureAlgPosition: Integer;
    begin
        Bytes.FromBase64(CertificateBase64, CertDer);
        Der.ReadHeader(CertDer, 1, Tag, ContentStart, ContentLength); // Certificate SEQUENCE
        TbsPosition := ContentStart;
        SignatureAlgPosition := Der.NextPosition(CertDer, TbsPosition);
        SignatureValuePosition := Der.NextPosition(CertDer, SignatureAlgPosition);

        Der.ReadHeader(CertDer, TbsPosition, Tag, ContentStart, ContentLength); // TBSCertificate SEQUENCE
        Position := ContentStart;
        if CertDer.Get(Position) = 160 then // [0] version
            Position := Der.NextPosition(CertDer, Position);
        SerialPosition := Position;
        Position := Der.NextPosition(CertDer, Position); // signature AlgorithmIdentifier
        IssuerPosition := Der.NextPosition(CertDer, Position);
        ValidityPosition := Der.NextPosition(CertDer, IssuerPosition);
        Position := Der.NextPosition(CertDer, ValidityPosition); // subject
        SpkiPosition := Der.NextPosition(CertDer, Position);
    end;

    procedure SerialNumberDecimal(): Text
    var
        Serial: List of [Integer];
    begin
        Der.ContentAt(CertDer, SerialPosition, Serial);
        exit(Bytes.ToDecimalText(Serial));
    end;

    /// <summary>Issuer as "CN=..., DC=..., DC=..." (last RDN first), the form used in ZATCA's samples.</summary>
    procedure IssuerName(): Text
    var
        Parts: List of [Text];
        Result: TextBuilder;
        Tag: Integer;
        ContentStart: Integer;
        ContentLength: Integer;
        Position: Integer;
        EndPosition: Integer;
        i: Integer;
    begin
        Der.ReadHeader(CertDer, IssuerPosition, Tag, ContentStart, ContentLength);
        Position := ContentStart;
        EndPosition := ContentStart + ContentLength;
        while Position < EndPosition do begin
            Parts.Add(ReadRdn(Position));
            Position := Der.NextPosition(CertDer, Position);
        end;
        for i := Parts.Count() downto 1 do begin
            Result.Append(Parts.Get(i));
            if i > 1 then
                Result.Append(', ');
        end;
        exit(Result.ToText());
    end;

    /// <summary>The certificate's notBefore date and time (UTC): when it was issued.</summary>
    procedure ValidFrom(): DateTime
    begin
        exit(ValidityTime(false));
    end;

    /// <summary>The certificate's notAfter date and time (UTC).</summary>
    procedure ValidTo(): DateTime
    begin
        exit(ValidityTime(true));
    end;

    local procedure ValidityTime(NotAfter: Boolean): DateTime
    var
        TimeBytes: List of [Integer];
        Tag: Integer;
        ContentStart: Integer;
        ContentLength: Integer;
        TimePosition: Integer;
        Value: Text;
        Result: DateTime;
    begin
        Der.ReadHeader(CertDer, ValidityPosition, Tag, ContentStart, ContentLength); // Validity SEQUENCE
        TimePosition := ContentStart; // notBefore
        if NotAfter then
            TimePosition := Der.NextPosition(CertDer, ContentStart);
        Der.ReadHeader(CertDer, TimePosition, Tag, ContentStart, ContentLength);
        Der.ContentAt(CertDer, TimePosition, TimeBytes);
        Value := AsciiText(TimeBytes);
        if Tag = 23 then // UTCTime YYMMDDHHMMSSZ: years 50-99 are 19xx
            if CopyStr(Value, 1, 2) >= '50' then
                Value := '19' + Value
            else
                Value := '20' + Value;
        // GeneralizedTime YYYYMMDDHHMMSSZ -> XML dateTime
        Value := StrSubstNo(XmlDateTimeTxt, CopyStr(Value, 1, 4), CopyStr(Value, 5, 2), CopyStr(Value, 7, 2), CopyStr(Value, 9, 2), CopyStr(Value, 11, 2), CopyStr(Value, 13, 2));
        if not Evaluate(Result, Value, 9) then
            exit(0DT);
        exit(Result);
    end;

    procedure PublicKeyInfo(var Result: List of [Integer])
    begin
        Der.ElementAt(CertDer, SpkiPosition, Result);
    end;

    /// <summary>The CA signature bytes (DER ECDSA) without the BIT STRING padding byte; QR tag 9.</summary>
    procedure CertificateSignature(var Result: List of [Integer])
    var
        Content: List of [Integer];
    begin
        Der.ContentAt(CertDer, SignatureValuePosition, Content);
        Bytes.Slice(Content, 2, Content.Count() - 1, Result);
    end;

    local procedure ReadRdn(SetPosition: Integer): Text
    var
        Tag: Integer;
        ContentStart: Integer;
        ContentLength: Integer;
        OidBytes: List of [Integer];
        ValueBytes: List of [Integer];
        SeqPosition: Integer;
        OidPosition: Integer;
    begin
        Der.ReadHeader(CertDer, SetPosition, Tag, ContentStart, ContentLength); // SET
        SeqPosition := ContentStart;
        Der.ReadHeader(CertDer, SeqPosition, Tag, ContentStart, ContentLength); // SEQUENCE
        OidPosition := ContentStart;
        Der.ContentAt(CertDer, OidPosition, OidBytes);
        Der.ContentAt(CertDer, Der.NextPosition(CertDer, OidPosition), ValueBytes);
        exit(AttributeName(Bytes.ToHex(OidBytes)) + '=' + AsciiText(ValueBytes));
    end;

    local procedure AttributeName(OidHex: Text): Text
    begin
        case OidHex of
            '550403':
                exit('CN');
            '55040a':
                exit('O');
            '55040b':
                exit('OU');
            '550406':
                exit('C');
            '0992268993f22c640119':
                exit('DC');
            else
                exit('OID.' + OidHex);
        end;
    end;

    local procedure AsciiText(Value: List of [Integer]): Text
    var
        Result: TextBuilder;
        C: Char;
        B: Integer;
    begin
        foreach B in Value do begin
            C := B;
            Result.Append(Format(C));
        end;
        exit(Result.ToText());
    end;
}
