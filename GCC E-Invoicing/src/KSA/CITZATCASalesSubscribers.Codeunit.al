namespace CloudIT.EInvoicing.KSA;

using Microsoft.Foundation.AuditCodes;
using Microsoft.Sales.Document;

/// <summary>Defaults on sales documents for ZATCA.</summary>
codeunit 70100021 "CIT ZATCA Sales Subscribers"
{
    Access = Internal;

    /// <summary>Fill the ZATCA note reason from the standard Reason Code, so users who already pick a reason code don't type it twice.</summary>
    [EventSubscriber(ObjectType::Table, Database::"Sales Header", OnAfterValidateEvent, 'Reason Code', false, false)]
    local procedure FillNoteReasonFromReasonCode(var Rec: Record "Sales Header"; var xRec: Record "Sales Header")
    var
        ReasonCode: Record "Reason Code";
    begin
        if Rec."Reason Code" = '' then
            exit;
        if (Rec."CIT ZATCA Note Reason" <> '') and (Rec."CIT ZATCA Note Reason" <> ReasonDescription(xRec."Reason Code")) then
            exit; // keep a reason the user typed
        if ReasonCode.Get(Rec."Reason Code") then
            if ReasonCode.Description <> '' then
                Rec."CIT ZATCA Note Reason" := ReasonCode.Description;
    end;

    local procedure ReasonDescription(ReasonCodeValue: Code[10]): Text
    var
        ReasonCode: Record "Reason Code";
    begin
        if ReasonCodeValue = '' then
            exit('');
        if ReasonCode.Get(ReasonCodeValue) then
            exit(ReasonCode.Description);
    end;
}
