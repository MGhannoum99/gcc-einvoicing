namespace CloudIT.EInvoicing.KSA;

/// <summary>Fills data that earlier versions left empty.</summary>
codeunit 70827595 "CIS ZATCA Upgrade"
{
    Subtype = Upgrade;
    Access = Internal;

    trigger OnUpgradePerCompany()
    begin
        FillCertificateExpiry();
    end;

    local procedure FillCertificateExpiry()
    var
        EGSUnit: Record "CIS ZATCA EGS Unit";
    begin
        // Earlier versions did not read the expiry date, issue date or serial number from the production certificate.
        EGSUnit.SetRange("Certificate Issued On", 0DT);
        if EGSUnit.FindSet(true) then
            repeat
                EGSUnit.UpdateCertificateExpiry();
                if EGSUnit."Certificate Issued On" <> 0DT then
                    EGSUnit.Modify();
            until EGSUnit.Next() = 0;
    end;
}
