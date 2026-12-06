namespace CloudIT.EInvoicing.Core;

using System.Utilities;
using System.Text;
using System.Security.Encryption;

/// <summary>
/// Byte helpers. A byte sequence is a List of [Integer] with values 0..255,
/// because AL has no byte array type that works in cloud extensions.
/// </summary>
codeunit 70100000 "CIT Bytes"
{
    Access = Public;

    procedure FromTextUtf8(Value: Text; var Bytes: List of [Integer])
    var
        i: Integer;
        CodePoint: Integer;
        Low: Integer;
    begin
        Clear(Bytes);
        i := 1;
        while i <= StrLen(Value) do begin
            CodePoint := Value[i];
            // Combine UTF-16 surrogate pairs into one code point.
            if (CodePoint >= 55296) and (CodePoint <= 56319) and (i < StrLen(Value)) then begin
                Low := Value[i + 1];
                CodePoint := 65536 + (CodePoint - 55296) * 1024 + (Low - 56320);
                i += 1;
            end;
            AppendUtf8CodePoint(CodePoint, Bytes);
            i += 1;
        end;
    end;

    local procedure AppendUtf8CodePoint(CodePoint: Integer; var Bytes: List of [Integer])
    begin
        case true of
            CodePoint < 128:
                Bytes.Add(CodePoint);
            CodePoint < 2048:
                begin
                    Bytes.Add(192 + (CodePoint div 64));
                    Bytes.Add(128 + (CodePoint mod 64));
                end;
            CodePoint < 65536:
                begin
                    Bytes.Add(224 + (CodePoint div 4096));
                    Bytes.Add(128 + ((CodePoint div 64) mod 64));
                    Bytes.Add(128 + (CodePoint mod 64));
                end;
            else begin
                Bytes.Add(240 + (CodePoint div 262144));
                Bytes.Add(128 + ((CodePoint div 4096) mod 64));
                Bytes.Add(128 + ((CodePoint div 64) mod 64));
                Bytes.Add(128 + (CodePoint mod 64));
            end;
        end;
    end;

    procedure WriteToStream(Bytes: List of [Integer]; var OutStr: OutStream)
    var
        B: Byte;
        Value: Integer;
    begin
        foreach Value in Bytes do begin
            B := Value;
            OutStr.Write(B);
        end;
    end;

    procedure ReadFromStream(var InStr: InStream; var Bytes: List of [Integer])
    var
        B: Byte;
    begin
        Clear(Bytes);
        while not InStr.EOS() do
            if InStr.Read(B) = 1 then
                Bytes.Add(B);
    end;

    procedure ToBase64(Bytes: List of [Integer]): Text
    var
        TempBlob: Codeunit "Temp Blob";
        Base64Convert: Codeunit "Base64 Convert";
        OutStr: OutStream;
        InStr: InStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        WriteToStream(Bytes, OutStr);
        TempBlob.CreateInStream(InStr);
        exit(Base64Convert.ToBase64(InStr));
    end;

    procedure FromBase64(Base64Text: Text; var Bytes: List of [Integer])
    var
        TempBlob: Codeunit "Temp Blob";
        Base64Convert: Codeunit "Base64 Convert";
        OutStr: OutStream;
        InStr: InStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Base64Convert.FromBase64(Base64Text, OutStr);
        TempBlob.CreateInStream(InStr);
        ReadFromStream(InStr, Bytes);
    end;

    procedure Base64UrlToBase64(Value: Text): Text
    begin
        Value := Value.Replace('-', '+').Replace('_', '/');
        case StrLen(Value) mod 4 of
            2:
                Value += '==';
            3:
                Value += '=';
        end;
        exit(Value);
    end;

    procedure Base64ToBase64Url(Value: Text): Text
    begin
        exit(Value.Replace('+', '-').Replace('/', '_').TrimEnd('='));
    end;

    procedure ToHex(Bytes: List of [Integer]): Text
    var
        Result: TextBuilder;
        Value: Integer;
    begin
        foreach Value in Bytes do
            Result.Append(HexDigit(Value div 16) + HexDigit(Value mod 16));
        exit(Result.ToText());
    end;

    procedure FromHex(Hex: Text; var Bytes: List of [Integer])
    var
        i: Integer;
    begin
        Clear(Bytes);
        Hex := LowerCase(DelChr(Hex, '=', ' '));
        for i := 1 to StrLen(Hex) div 2 do
            Bytes.Add(HexValue(Hex[2 * i - 1]) * 16 + HexValue(Hex[2 * i]));
    end;

    procedure Sha256(Bytes: List of [Integer]; var Digest: List of [Integer])
    var
        TempBlob: Codeunit "Temp Blob";
        CryptographyManagement: Codeunit "Cryptography Management";
        OutStr: OutStream;
        InStr: InStream;
        HashAlgorithmType: Option MD5,SHA1,SHA256,SHA384,SHA512;
    begin
        TempBlob.CreateOutStream(OutStr);
        WriteToStream(Bytes, OutStr);
        TempBlob.CreateInStream(InStr);
        FromHex(CryptographyManagement.GenerateHash(InStr, HashAlgorithmType::SHA256), Digest);
    end;

    procedure Sha256OfTextUtf8(Value: Text; var Digest: List of [Integer])
    var
        Bytes: List of [Integer];
    begin
        FromTextUtf8(Value, Bytes);
        Sha256(Bytes, Digest);
    end;

    procedure Append(var Target: List of [Integer]; Source: List of [Integer])
    var
        Value: Integer;
    begin
        foreach Value in Source do
            Target.Add(Value);
    end;

    procedure Slice(Source: List of [Integer]; StartIndex: Integer; Length: Integer; var Result: List of [Integer])
    var
        i: Integer;
    begin
        Clear(Result);
        for i := StartIndex to StartIndex + Length - 1 do
            Result.Add(Source.Get(i));
    end;

    /// <summary>Converts an unsigned big-endian byte sequence to a decimal string (for X.509 serial numbers).</summary>
    procedure ToDecimalText(Bytes: List of [Integer]): Text
    var
        Digits: List of [Integer];
        Value: Integer;
        Carry: Integer;
        i: Integer;
        Result: TextBuilder;
    begin
        Digits.Add(0); // little-endian base-10 digits
        foreach Value in Bytes do begin
            Carry := Value;
            for i := 1 to Digits.Count() do begin
                Carry += Digits.Get(i) * 256;
                Digits.Set(i, Carry mod 10);
                Carry := Carry div 10;
            end;
            while Carry > 0 do begin
                Digits.Add(Carry mod 10);
                Carry := Carry div 10;
            end;
        end;
        for i := Digits.Count() downto 1 do
            Result.Append(Format(Digits.Get(i)));
        exit(Result.ToText());
    end;

    local procedure HexDigit(Value: Integer): Text[1]
    begin
        exit(CopyStr('0123456789abcdef', Value + 1, 1));
    end;

    local procedure HexValue(C: Char): Integer
    begin
        exit(StrPos('0123456789abcdef', Format(C)) - 1);
    end;
}
