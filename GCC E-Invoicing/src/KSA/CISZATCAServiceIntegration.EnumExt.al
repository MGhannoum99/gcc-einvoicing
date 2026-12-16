namespace CloudIT.EInvoicing.KSA;

using Microsoft.eServices.EDocument.Integration;
using Microsoft.eServices.EDocument.Integration.Interfaces;

enumextension 70827576 "CIS ZATCA Service Integration" extends "Service Integration"
{
    value(70827575; "CIS ZATCA Fatoora")
    {
        Caption = 'ZATCA Fatoora (Saudi Arabia)';
        Implementation = IDocumentSender = "CIS ZATCA Integration", IDocumentReceiver = "CIS ZATCA Integration";
    }
}
