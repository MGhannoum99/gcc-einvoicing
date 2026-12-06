namespace CloudIT.EInvoicing.KSA;

page 70100001 "CIT ZATCA EGS Units"
{
    Caption = 'ZATCA EGS Units';
    PageType = List;
    SourceTable = "CIT ZATCA EGS Unit";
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
                field("Last ICV"; Rec."Last ICV") { ToolTip = 'Specifies the last invoice counter value used.'; }
                field("Certificate Expires On"; Rec."Certificate Expires On") { ToolTip = 'Specifies when the production CSID expires.'; }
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
                    Onboarding: Codeunit "CIT ZATCA Onboarding";
                begin
                    Onboarding.CreateKey(Rec);
                end;
            }
            action(ProductionCsid)
            {
                Caption = 'Get production CSID';
                ToolTip = 'Request the production CSID after the compliance checks have passed.';
                Image = Approve;

                trigger OnAction()
                var
                    Onboarding: Codeunit "CIT ZATCA Onboarding";
                begin
                    Onboarding.RequestProductionCsid(Rec);
                end;
            }
        }
    }
}
