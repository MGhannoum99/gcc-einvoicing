namespace CloudIT.EInvoicing.UAE;

page 70100200 "CIT UAE Setup"
{
    Caption = 'UAE E-Invoicing Setup';
    PageType = Card;
    SourceTable = "CIT UAE Setup";
    ApplicationArea = All;
    UsageCategory = Administration;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(Seller)
            {
                Caption = 'Seller';
                field("Seller TIN"; Rec."Seller TIN") { }
                field("Seller Legal Reg. Type"; Rec."Seller Legal Reg. Type") { ToolTip = 'Specifies the type of the seller''s legal registration: trade license, Emirates ID, passport or cabinet decision.'; }
                field("Seller Legal Reg. ID"; Rec."Seller Legal Reg. ID") { }
                field("Seller Legal Reg. Authority"; Rec."Seller Legal Reg. Authority") { }
                field("Seller Emirate"; Rec."Seller Emirate") { }
                field("Payment Means Code"; Rec."Payment Means Code") { }
            }
            group(Provider)
            {
                Caption = 'Accredited Service Provider';
                field(ASP; Rec.ASP) { ToolTip = 'Specifies the Accredited Service Provider that sends and receives this company''s e-invoices.'; }
                field("ASP Environment"; Rec."ASP Environment") { ToolTip = 'Specifies whether to use the ASP''s test or production environment.'; }
                field("ASP API URL"; Rec."ASP API URL") { ToolTip = 'Specifies the base URL of the ASP API.'; }
                field("ASP Client ID"; Rec."ASP Client ID") { ToolTip = 'Specifies the client or account ID that the ASP issued.'; }
                field("ASP Company ID"; Rec."ASP Company ID") { }
                field(ApiSecret; ApiSecretInput)
                {
                    Caption = 'API secret';
                    ToolTip = 'Specifies the API secret or key from the ASP. It is stored in isolated storage; the field shows dots once a secret is stored.';
                    ExtendedDatatype = Masked;

                    trigger OnValidate()
                    begin
                        if ApiSecretInput = StoredPlaceholderTxt then
                            exit;
                        Rec.SetApiSecret(ApiSecretInput);
                        ShowSecretState();
                    end;
                }
                field(ApiSecretStored; ApiSecretStored)
                {
                    Caption = 'API secret stored';
                    ToolTip = 'Specifies whether an API secret is stored for this company.';
                    Editable = false;
                }
                field("ASP Authorize URL"; Rec."ASP Authorize URL") { }
                field("ASP Token URL"; Rec."ASP Token URL") { }
                field("ASP Redirect URL"; Rec."ASP Redirect URL") { }
                field("ASP Inbound API URL"; Rec."ASP Inbound API URL") { }
                field("Receive Incoming Documents"; Rec."Receive Incoming Documents") { ToolTip = 'Specifies whether supplier e-invoices are received from the ASP and turned into draft purchase invoices.'; }
            }
        }
    }

    actions
    {
        area(Navigation)
        {
            action(Submissions)
            {
                Caption = 'Submissions';
                ToolTip = 'Shows the e-invoices sent to and received from the ASP, with their status.';
                Image = Log;
                RunObject = page "CIT UAE Submissions";
            }
        }
        area(Processing)
        {
            action(ConnectAsp)
            {
                Caption = 'Connect to ASP';
                ToolTip = 'Signs in to the ASP and connects this company. For Pagero, a browser tab opens to sign in; then paste the code from the address bar.';
                Image = LinkWeb;

                trigger OnAction()
                var
                    PageroAdapter: Codeunit "CIT UAE Pagero Adapter";
                begin
                    if Rec.ASP <> Rec.ASP::Pagero then
                        Error(NoSignInErr, Rec.ASP);
                    PageroAdapter.Connect(Rec);
                end;
            }
        }
        area(Promoted)
        {
            actionref(Submissions_Promoted; Submissions) { }
            actionref(ConnectAsp_Promoted; ConnectAsp) { }
        }
    }

    var
        ApiSecretInput: Text;
        ApiSecretStored: Boolean;
        StoredPlaceholderTxt: Label '********', Locked = true;
        NoSignInErr: Label 'The ASP %1 does not use a sign-in. Enter its client ID and API secret instead.', Comment = '%1 = ASP';

    trigger OnOpenPage()
    begin
        Rec.GetRecordOnce();
        ShowSecretState();
    end;

    local procedure ShowSecretState()
    begin
        ApiSecretStored := Rec.HasApiSecret();
        if ApiSecretStored then
            ApiSecretInput := StoredPlaceholderTxt
        else
            ApiSecretInput := '';
    end;
}
