namespace CloudIT.EInvoicing.KSA;

page 70827576 "CIS ZATCA EGS Units"
{
    Caption = 'ZATCA EGS Units';
    PageType = List;
    SourceTable = "CIS ZATCA EGS Unit";
    ApplicationArea = All;
    UsageCategory = Lists;

    layout
    {
        area(Content)
        {
            repeater(Units)
            {
                field("Code"; Rec."Code") { ToolTip = 'Specifies the EGS unit code.'; }
                field(Description; Rec.Description) { ToolTip = 'Specifies a description of the EGS unit.'; }
                field("Serial Number"; Rec."Serial Number") { ToolTip = 'Specifies the EGS serial number sent to ZATCA.'; }
                field("Organization Unit"; Rec."Organization Unit") { ToolTip = 'Specifies the branch name, or the 10-digit TIN for VAT groups.'; }
                field("Invoice Types"; Rec."Invoice Types") { ToolTip = 'Specifies which invoice types the unit issues: 1100 = standard and simplified.'; }
                field(Location; Rec.Location) { ToolTip = 'Specifies the registered address of the unit.'; }
                field(Status; Rec.Status) { ToolTip = 'Specifies how far onboarding has progressed.'; }
                field(Environment; Rec.Environment) { ToolTip = 'Specifies the Fatoora environment this EGS unit got its CSIDs from. Its certificates only work there. It is filled in when the compliance CSID is requested.'; HideValue = NotOnboarded; }
                field("Last ICV"; Rec."Last ICV") { ToolTip = 'Specifies the last invoice counter value used.'; }
                field("Certificate Expires On"; Rec."Certificate Expires On") { ToolTip = 'Specifies when the production CSID expires.'; }
                field("Certificate Issued On"; Rec."Certificate Issued On") { ToolTip = 'Specifies when ZATCA issued the production CSID certificate. It changes when the CSID is renewed.'; }
                field("Certificate Serial No."; Rec."Certificate Serial No.") { ToolTip = 'Specifies the serial number of the production CSID certificate. It changes when the CSID is renewed.'; }
                field("Renewal Pending"; Rec."Renewal Pending") { ToolTip = 'Specifies that ZATCA has issued a compliance CSID for a renewal and the unit still has to pass the compliance checks and get the new production CSID. The current production CSID stays in use until then. Run Renew production CSID again to continue without a new OTP.'; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(CreateKey)
            {
                Caption = 'Create signing key';
                ToolTip = 'Create the secp256k1 signing key for this unit in Azure Key Vault.';
                Image = EncryptionKeys;

                trigger OnAction()
                var
                    Onboarding: Codeunit "CIS ZATCA Onboarding";
                begin
                    Onboarding.CreateKey(Rec);
                end;
            }
            action(ComplianceCsid)
            {
                Caption = 'Request compliance CSID';
                ToolTip = 'Send the CSR with the OTP from the Fatoora portal to get the compliance CSID.';
                Image = Certificate;

                trigger OnAction()
                var
                    Onboarding: Codeunit "CIS ZATCA Onboarding";
                    OtpDialog: Page "CIS ZATCA OTP Dialog";
                begin
                    if OtpDialog.RunModal() <> Action::OK then
                        exit;
                    Onboarding.RequestComplianceCsid(Rec, OtpDialog.GetOtp());
                end;
            }
            action(ComplianceChecks)
            {
                Caption = 'Run compliance checks';
                ToolTip = 'Send the sample invoice, credit note and debit note ZATCA requires before the production CSID.';
                Image = TestReport;

                trigger OnAction()
                var
                    Onboarding: Codeunit "CIS ZATCA Onboarding";
                begin
                    Onboarding.RunComplianceChecks(Rec);
                end;
            }
            action(RenewCsid)
            {
                Caption = 'Renew production CSID';
                ToolTip = 'Renew the production CSID before it expires, with a new OTP from the Fatoora portal. ZATCA first issues a compliance CSID, so the compliance checks run again before the new production CSID is stored. The current CSID keeps working until then.';
                Image = Refresh;

                trigger OnAction()
                var
                    Onboarding: Codeunit "CIS ZATCA Onboarding";
                    OtpDialog: Page "CIS ZATCA OTP Dialog";
                begin
                    // A renewal that already has its compliance CSID resumes without a new OTP.
                    if not Rec."Renewal Pending" then
                        if OtpDialog.RunModal() <> Action::OK then
                            exit;
                    Onboarding.RenewProductionCsid(Rec, OtpDialog.GetOtp());
                    CurrPage.Update(false);
                end;
            }
            action(DownloadComplianceRequest)
            {
                Caption = 'Download compliance test request';
                ToolTip = 'Download the request the compliance checks send for the first document, without credentials, for troubleshooting. Nothing is sent to ZATCA.';
                Image = ExportFile;

                trigger OnAction()
                var
                    Onboarding: Codeunit "CIS ZATCA Onboarding";
                begin
                    Onboarding.DownloadComplianceRequest(Rec);
                end;
            }
            action(ProductionCsid)
            {
                Caption = 'Get production CSID';
                ToolTip = 'Request the production CSID after the compliance checks have passed.';
                Image = Approve;

                trigger OnAction()
                var
                    Onboarding: Codeunit "CIS ZATCA Onboarding";
                begin
                    Onboarding.RequestProductionCsid(Rec);
                end;
            }
        }
    }

    var
        NotOnboarded: Boolean;

    trigger OnOpenPage()
    var
        EGSUnit: Record "CIS ZATCA EGS Unit";
    begin
        // Units whose production certificate has passed its end date show as Expired.
        EGSUnit.SetRange(Status, EGSUnit.Status::Active);
        if EGSUnit.FindSet(true) then
            repeat
                EGSUnit.MarkExpiredIfNeeded();
            until EGSUnit.Next() = 0;
    end;

    trigger OnAfterGetRecord()
    begin
        NotOnboarded := Rec.Status in [Rec.Status::New, Rec.Status::"Key Created"];
    end;
}
