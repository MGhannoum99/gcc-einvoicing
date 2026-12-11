namespace CloudIT.EInvoicing.KSA;

using System.Utilities;

/// <summary>ZATCA data per E-Document: chain position, hash, UUID, ZATCA's answer and the cleared XML.</summary>
table 70100004 "CIT ZATCA Submission"
{
    Caption = 'ZATCA Submission';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "E-Document Entry No."; Integer) { Caption = 'E-Document Entry No.'; }
        field(2; "EGS Unit Code"; Code[20]) { Caption = 'EGS Unit'; TableRelation = "CIT ZATCA EGS Unit"; }
        field(3; ICV; BigInteger) { Caption = 'Invoice Counter Value'; }
        field(4; "Invoice Hash"; Text[100]) { Caption = 'Invoice Hash'; }
        field(5; "Document UUID"; Guid) { Caption = 'Document UUID'; }
        field(6; Simplified; Boolean) { Caption = 'Simplified (reporting)'; }
        field(7; "Document No."; Code[20]) { Caption = 'Document No.'; }
        field(10; "ZATCA Status"; Text[50]) { Caption = 'ZATCA Status'; }
        field(11; "HTTP Status"; Integer) { Caption = 'HTTP Status'; }
        field(12; "Last Response"; Blob) { Caption = 'Last Response'; }
        field(13; "Cleared XML"; Blob) { Caption = 'Cleared XML'; }
        field(14; "Submitted At"; DateTime) { Caption = 'Submitted At'; }
        field(15; "Signed XML"; Blob) { Caption = 'Signed XML'; }
    }

    keys
    {
        key(PK; "E-Document Entry No.") { Clustered = true; }
        key(Chain; "EGS Unit Code", ICV) { }
    }

    procedure GetBlobText(FieldNo: Integer): Text
    var
        RecRef: RecordRef;
        FieldRef: FieldRef;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Value: Text;
    begin
        RecRef.GetTable(Rec);
        FieldRef := RecRef.Field(FieldNo);
        TempBlob.FromFieldRef(FieldRef);
        if not TempBlob.HasValue() then
            exit('');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        InStr.Read(Value);
        exit(Value);
    end;
}
