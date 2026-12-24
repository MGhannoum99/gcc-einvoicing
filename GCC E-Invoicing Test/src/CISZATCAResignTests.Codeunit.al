namespace CloudIT.EInvoicing.KSA.Test;

using CloudIT.EInvoicing.KSA;
using System.TestLibraries.Utilities;

/// <summary>
/// Signing a document again with another EGS unit (PSI-23000032 case, 23 Dec 2026): allowed only for
/// documents ZATCA did not accept, and only when another unit is the default.
/// </summary>
codeunit 70828076 "CIS ZATCA Resign Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        OldUnitTxt: Label 'TEST-OLD', Locked = true;
        NewUnitTxt: Label 'TEST-NEW', Locked = true;

    [Test]
    [HandlerFunctions('ConfirmYes')]
    procedure FailedDocumentIsReleasedForDefaultUnit()
    var
        Submission: Record "CIS ZATCA Submission";
    begin
        // [GIVEN] a document signed by the old unit that ZATCA answered with 401, and a new default unit
        CreateSubmission(Submission, -1, '', 401);
        SetDefaultUnit(NewUnitTxt);

        // [WHEN] it is released
        Submission.ReleaseForDefaultUnit();

        // [THEN] the signature is cleared for re-signing and the earlier one is kept
        Submission.Get(-1);
        Submission.CalcFields("Signed XML", "Earlier Signed XML");
        Assert.IsFalse(Submission."Signed XML".HasValue(), 'Signed XML must be cleared so the default unit signs again.');
        Assert.IsTrue(Submission."Earlier Signed XML".HasValue(), 'The earlier signed XML must be kept.');
        Assert.IsTrue(StrPos(Submission."Earlier Signature", OldUnitTxt) = 1, 'Earlier signature must name the old unit.');
        Assert.AreEqual(0, Submission."HTTP Status", 'HTTP status must be reset.');
    end;

    [Test]
    [HandlerFunctions('ConfirmYes')]
    procedure SigningAgainKeepsEarlierSignature()
    var
        Submission: Record "CIS ZATCA Submission";
        InStr: InStream;
        SignedXml: Text;
    begin
        // [GIVEN] a failed document released for the new default unit
        CreateSubmission(Submission, -6, '', 401);
        SetDefaultUnit(NewUnitTxt);
        Submission.ReleaseForDefaultUnit();

        // [WHEN] Recreate Document signs it with the new unit (what CIS ZATCA Format.Create stores)
        Submission.StoreSignature(-6, NewUnitTxt, 3, 'new-hash', CreateGuid(), false, 'TEST-6', '<Invoice>new</Invoice>');

        // [THEN] the new signature is stored and the earlier one is still there for audit
        Submission.Get(-6);
        Submission.CalcFields("Signed XML", "Earlier Signed XML");
        Assert.AreEqual(NewUnitTxt, Submission."EGS Unit Code", 'The new unit must be stored.');
        Assert.AreEqual(3, Submission.ICV, 'The new counter must be stored.');
        Submission."Signed XML".CreateInStream(InStr, TextEncoding::UTF8);
        InStr.Read(SignedXml);
        Assert.AreEqual('<Invoice>new</Invoice>', SignedXml, 'The new signed XML must be stored.');
        Assert.IsTrue(StrPos(Submission."Earlier Signature", OldUnitTxt) = 1, 'Earlier signature must survive signing again.');
        Assert.IsTrue(Submission."Earlier Signed XML".HasValue(), 'Earlier signed XML must survive signing again.');
    end;

    [Test]
    procedure AcceptedDocumentIsNeverReleased()
    var
        Submission: Record "CIS ZATCA Submission";
    begin
        // [GIVEN] a document ZATCA cleared
        CreateSubmission(Submission, -2, 'CLEARED', 202);
        SetDefaultUnit(NewUnitTxt);

        // [WHEN] it is released [THEN] it is refused
        asserterror Submission.ReleaseForDefaultUnit();
        // asserterror rolls back the test transaction, so the refusal itself is the check: it is raised
        // before anything is changed.
        Assert.ExpectedError('must never be signed again');
    end;

    [Test]
    procedure DocumentOfDefaultUnitIsNotReleased()
    var
        Submission: Record "CIS ZATCA Submission";
    begin
        // [GIVEN] a failed document whose unit is still the default
        CreateSubmission(Submission, -3, '', 401);
        SetDefaultUnit(OldUnitTxt);

        // [WHEN] it is released [THEN] it is refused
        asserterror Submission.ReleaseForDefaultUnit();
        Assert.ExpectedError('still the default EGS unit');
    end;

    [Test]
    procedure UnknownOutcomeIsNotReleased()
    var
        Submission: Record "CIS ZATCA Submission";
    begin
        // [GIVEN] a document whose send timed out or hit an outage (no answer, or 503)
        CreateSubmission(Submission, -4, '', 0);
        SetDefaultUnit(NewUnitTxt);

        // [WHEN] it is released [THEN] it is refused: ZATCA may have accepted it
        asserterror Submission.ReleaseForDefaultUnit();
        Assert.ExpectedError('does not prove it was refused');

        CreateSubmission(Submission, -5, '', 503);
        asserterror Submission.ReleaseForDefaultUnit();
        Assert.ExpectedError('does not prove it was refused');
    end;

    local procedure CreateSubmission(var Submission: Record "CIS ZATCA Submission"; EntryNo: Integer; ZatcaStatus: Text; HttpStatus: Integer)
    var
        OutStr: OutStream;
    begin
        if Submission.Get(EntryNo) then
            Submission.Delete();
        Submission.Init();
        Submission."E-Document Entry No." := EntryNo;
        Submission."Document No." := 'TEST-' + Format(-EntryNo);
        Submission."EGS Unit Code" := OldUnitTxt;
        Submission.ICV := 8;
        Submission."ZATCA Status" := CopyStr(ZatcaStatus, 1, MaxStrLen(Submission."ZATCA Status"));
        Submission."HTTP Status" := HttpStatus;
        Submission."Signed XML".CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText('<Invoice/>');
        Submission.Insert();
    end;

    local procedure SetDefaultUnit(UnitCode: Code[20])
    var
        Setup: Record "CIS ZATCA Setup";
        EGSUnit: Record "CIS ZATCA EGS Unit";
    begin
        if not EGSUnit.Get(UnitCode) then begin
            EGSUnit.Init();
            EGSUnit.Code := UnitCode;
            EGSUnit.Insert();
        end;
        Setup.GetRecordOnce();
        Setup."Default EGS Unit" := UnitCode;
        Setup.Modify();
    end;

    [ConfirmHandler]
    procedure ConfirmYes(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;
}
