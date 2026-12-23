namespace CloudIT.EInvoicing.KSA.Test;

using CloudIT.EInvoicing.KSA;
using System.TestLibraries.Utilities;

/// <summary>
/// Storing a newly issued production CSID. Reproduces the EGS02 renewal of 23 Dec 2026, where the
/// certificate had been read (CalcFields) before the new one was set, so the old certificate was
/// saved next to the new secret and ZATCA answered 401.
/// </summary>
codeunit 70828075 "CIS ZATCA Renewal Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        // Self-signed secp256k1 test certificates (Base64 DER). A: issued 20 Dec 2026, serial 1001. B: issued 23 Dec 2026, serial 1002.
        CertificateATxt: Label 'MIIBGDCBv6ADAgECAgID6TAKBggqhkjOPQQDAjAXMRUwEwYDVQQDDAxDSVMgVGVzdCBFR1MwHhcNMjYxMjIwMTMyNzAwWhcNMjgxMjE5MTMyNzAwWjAXMRUwEwYDVQQDDAxDSVMgVGVzdCBFR1MwVjAQBgcqhkjOPQIBBgUrgQQACgNCAAQKfY9ZoR8wYhhcyOdY2Or9IfjB2738RMJmeSRQ4inp9nqfeinzIBvBZq/sH6m4z4wXWjs0R8r+CIavGqr9bEk9MAoGCCqGSM49BAMCA0gAMEUCIDAvxkHpWGm1nTdzKUE3bqGjzH0d7cf8bHgJAyHjvjfSAiEA5eik/KA0M3Kg1vXwEC42bEAPJONWJwF2cfBWNLHGyhM=', Locked = true;
        CertificateBTxt: Label 'MIIBGDCBv6ADAgECAgID6jAKBggqhkjOPQQDAjAXMRUwEwYDVQQDDAxDSVMgVGVzdCBFR1MwHhcNMjYxMjIzMTEwMDAwWhcNMjgxMjIyMTEwMDAwWjAXMRUwEwYDVQQDDAxDSVMgVGVzdCBFR1MwVjAQBgcqhkjOPQIBBgUrgQQACgNCAAQKfY9ZoR8wYhhcyOdY2Or9IfjB2738RMJmeSRQ4inp9nqfeinzIBvBZq/sH6m4z4wXWjs0R8r+CIavGqr9bEk9MAoGCCqGSM49BAMCA0gAMEUCIQCiXYAxOIfgXw8RYT5Is7wr4KgdbGHhFgDlesoIiJPPIgIgfSL72OtAeXeiEDJFGpXzs/wEshbUpcwyndWIls9VPaU=', Locked = true;
        UnitCodeTxt: Label 'TEST-RENEW', Locked = true;

    [Test]
    procedure RenewalStoresNewCertificateAfterOldOneWasRead()
    var
        EGSUnit: Record "CIS ZATCA EGS Unit";
        StoredUnit: Record "CIS ZATCA EGS Unit";
        Onboarding: Codeunit "CIS ZATCA Onboarding";
        Secret: SecretText;
    begin
        // [GIVEN] an active unit with production certificate A
        CreateActiveUnit(EGSUnit);
        // [GIVEN] the renewal has read certificate A to authenticate (CalcFields on the BLOB)
        EGSUnit.Get(UnitCodeTxt);
        Assert.AreEqual(CertificateATxt, EGSUnit.GetCertificate(true), 'Setup: certificate A should be stored.');

        // [WHEN] ZATCA's new certificate B is stored
        Secret := SecretStrSubstNo('test-secret-b');
        Onboarding.StoreProductionCsid(EGSUnit, CertificateBTxt, Secret);

        // [THEN] the database holds certificate B with its issue date and serial number
        StoredUnit.Get(UnitCodeTxt);
        Assert.AreEqual(CertificateBTxt, StoredUnit.GetCertificate(true), 'The new production certificate must be stored.');
        Assert.AreEqual('1002', StoredUnit."Certificate Serial No.", 'Serial number must come from the new certificate.');
        Assert.IsTrue(StoredUnit."Certificate Issued On" > CreateDateTime(DMY2Date(21, 12, 2026), 0T), 'Issue date must come from the new certificate.');
        Assert.IsTrue(StoredUnit."Certificate Expires On" > CreateDateTime(DMY2Date(21, 12, 2028), 0T), 'Expiry must come from the new certificate.');
        Assert.IsFalse(StoredUnit."Renewal Pending", 'Renewal Pending must be cleared.');
    end;

    local procedure CreateActiveUnit(var EGSUnit: Record "CIS ZATCA EGS Unit")
    begin
        if EGSUnit.Get(UnitCodeTxt) then
            EGSUnit.Delete();
        EGSUnit.Init();
        EGSUnit.Code := UnitCodeTxt;
        EGSUnit.Status := EGSUnit.Status::Active;
        EGSUnit."Renewal Pending" := true;
        EGSUnit.SetCertificate(true, CertificateATxt);
        EGSUnit.UpdateCertificateExpiry(CertificateATxt);
        EGSUnit.Insert();
    end;
}
