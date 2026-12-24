namespace CloudIT.EInvoicing.KSA;

using System.Utilities;

/// <summary>ZATCA data per E-Document: chain position, hash, UUID, ZATCA's answer and the cleared XML.</summary>
table 70827579 "CIS ZATCA Submission"
{
    Caption = 'ZATCA Submission';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "E-Document Entry No."; Integer) { Caption = 'E-Document Entry No.'; }
        field(2; "EGS Unit Code"; Code[20]) { Caption = 'EGS Unit'; TableRelation = "CIS ZATCA EGS Unit"; }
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
        field(16; "Earlier Signature"; Text[250]) { Caption = 'Earlier signature'; Editable = false; }
        field(17; "Earlier Signed XML"; Blob) { Caption = 'Earlier signed XML'; }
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

    /// <summary>
    /// Lets a document that ZATCA never accepted be signed again by the current default EGS unit, for example when
    /// its unit can no longer sign in (HTTP 401). The earlier signed XML is kept in Earlier Signed XML for audit; the
    /// next export (Recreate Document on the e-document) signs it with the default unit's next counter value.
    /// A document ZATCA cleared or reported can never be released, nor one whose outcome is unknown (timeout,
    /// outage, no answer), because ZATCA may have accepted it without the app getting the reply.
    /// </summary>
    procedure ReleaseForDefaultUnit()
    var
        Setup: Record "CIS ZATCA Setup";
        DefaultUnit: Record "CIS ZATCA EGS Unit";
        InStr: InStream;
        OutStr: OutStream;
        AcceptedErr: Label 'ZATCA already accepted document %1 (%2, HTTP %3). An accepted document must never be signed again.', Comment = '%1 = document no., %2 = ZATCA status, %3 = HTTP status';
        SameUnitErr: Label 'Document %1 was signed by EGS unit %2, which is still the default EGS unit. Make a working EGS unit the default in ZATCA Setup first.', Comment = '%1 = document no., %2 = EGS unit code';
        UnknownOutcomeErr: Label 'ZATCA''s answer for document %1 does not prove it was refused (HTTP %2). After a timeout, an outage or no answer, ZATCA may still have accepted it, and signing it again could submit the invoice twice. Send it again with its own EGS unit first; only a rejection (HTTP 400) or a sign-in failure (HTTP 401 or 403) allows signing it again.', Comment = '%1 = document no., %2 = HTTP status';
        NotSignedErr: Label 'Document %1 has not been signed yet, so there is nothing to release.', Comment = '%1 = document no.';
        ReleaseQst: Label 'Document %1 was signed by EGS unit %2 with counter %3 and was not accepted by ZATCA (HTTP %4). Sign it again with EGS unit %5? The earlier signed XML is kept for audit. Then run Recreate Document and Send Document on the e-document.', Comment = '%1 = document no., %2 = old unit, %3 = old counter, %4 = HTTP status, %5 = default unit';
        EarlierTxt: Label '%1 counter %2, HTTP %3, released %4 by %5', Comment = '%1 = EGS unit, %2 = counter, %3 = HTTP status, %4 = date and time, %5 = user', Locked = true;
    begin
        if (UpperCase("ZATCA Status") in ['CLEARED', 'REPORTED']) or ("HTTP Status" in [200, 202]) then
            Error(AcceptedErr, "Document No.", "ZATCA Status", "HTTP Status");
        // Only answers that prove ZATCA did not accept the document: a rejection or a failed sign-in.
        if not ("HTTP Status" in [400, 401, 403]) then
            Error(UnknownOutcomeErr, "Document No.", "HTTP Status");
        CalcFields("Signed XML");
        if not "Signed XML".HasValue() then
            Error(NotSignedErr, "Document No.");
        Setup.GetRecordOnce();
        if Setup."Default EGS Unit" = "EGS Unit Code" then
            Error(SameUnitErr, "Document No.", "EGS Unit Code");
        DefaultUnit.Get(Setup."Default EGS Unit");
        if not Confirm(ReleaseQst, false, "Document No.", "EGS Unit Code", ICV, "HTTP Status", DefaultUnit.Code) then
            exit;

        "Signed XML".CreateInStream(InStr, TextEncoding::UTF8);
        "Earlier Signed XML".CreateOutStream(OutStr, TextEncoding::UTF8);
        CopyStream(OutStr, InStr);
        "Earlier Signature" := CopyStr(StrSubstNo(EarlierTxt, "EGS Unit Code", ICV, "HTTP Status", CurrentDateTime(), UserId()), 1, MaxStrLen("Earlier Signature"));
        Clear("Signed XML");
        Clear("Last Response");
        "ZATCA Status" := '';
        "HTTP Status" := 0;
        Modify();
    end;

    /// <summary>
    /// Stores a new signature for an e-document. A submission that already exists (one released with
    /// ReleaseForDefaultUnit) is updated in place, so Earlier Signature and Earlier Signed XML are kept for audit.
    /// </summary>
    procedure StoreSignature(EDocumentEntryNo: Integer; EGSUnitCode: Code[20]; NewICV: BigInteger; NewInvoiceHash: Text[100]; NewDocumentUuid: Guid; IsSimplified: Boolean; DocumentNo: Code[20]; SignedXml: Text)
    var
        OutStr: OutStream;
        Exists: Boolean;
    begin
        Exists := Get(EDocumentEntryNo);
        if not Exists then begin
            Init();
            "E-Document Entry No." := EDocumentEntryNo;
        end;
        "EGS Unit Code" := EGSUnitCode;
        ICV := NewICV;
        "Invoice Hash" := NewInvoiceHash;
        "Document UUID" := NewDocumentUuid;
        Simplified := IsSimplified;
        "Document No." := DocumentNo;
        "Signed XML".CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(SignedXml);
        if Exists then
            Modify()
        else
            Insert();
    end;
}
