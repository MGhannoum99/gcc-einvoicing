namespace CloudIT.EInvoicing.KSA;

using Microsoft.eServices.EDocument.Integration;
using Microsoft.eServices.EDocument.Integration.Interfaces;

enumextension 70827576 "CIT ZATCA Service Integration" extends "Service Integration"
{
    value(70827575; "CIT ZATCA Fatoora")
    {
        Caption = 'ZATCA Fatoora (Saudi Arabia)';
        Implementation = IDocumentSender = "CIT ZATCA Integration", IDocumentReceiver = "CIT ZATCA Integration";
    }
}
