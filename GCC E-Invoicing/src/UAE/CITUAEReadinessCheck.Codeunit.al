namespace CloudIT.EInvoicing.UAE;

using Microsoft.Sales.Customer;
using Microsoft.Sales.Document;
using Microsoft.Sales.History;

/// <summary>"Check UAE e-invoice" on sales documents, and the defaults copied from the customer.</summary>
codeunit 70100206 "CIT UAE Readiness Check"
{
    Access = Internal;

    var
        ReadyMsg: Label 'This document has everything a UAE e-invoice needs.';

    procedure CheckSalesHeader(SalesHeader: Record "Sales Header")
    var
        TempHeader: Record "CIT UAE Doc. Header" temporary;
        TempLines: Record "CIT UAE Doc. Line" temporary;
        Mapping: Codeunit "CIT UAE Mapping";
    begin
        Mapping.FromSalesHeader(SalesHeader, TempHeader, TempLines);
        ShowResult(TempHeader, TempLines);
    end;

    procedure CheckSalesInvoice(SalesInvoiceHeader: Record "Sales Invoice Header")
    var
        TempHeader: Record "CIT UAE Doc. Header" temporary;
        TempLines: Record "CIT UAE Doc. Line" temporary;
        Mapping: Codeunit "CIT UAE Mapping";
    begin
        Mapping.FromSalesInvoice(SalesInvoiceHeader, TempHeader, TempLines);
        ShowResult(TempHeader, TempLines);
    end;

    procedure CheckSalesCrMemo(SalesCrMemoHeader: Record "Sales Cr.Memo Header")
    var
        TempHeader: Record "CIT UAE Doc. Header" temporary;
        TempLines: Record "CIT UAE Doc. Line" temporary;
        Mapping: Codeunit "CIT UAE Mapping";
    begin
        Mapping.FromSalesCrMemo(SalesCrMemoHeader, TempHeader, TempLines);
        ShowResult(TempHeader, TempLines);
    end;

    local procedure ShowResult(var TempHeader: Record "CIT UAE Doc. Header" temporary; var TempLines: Record "CIT UAE Doc. Line" temporary)
    var
        TempIssues: Record "CIT UAE Validation Issue" temporary;
        Validator: Codeunit "CIT UAE Validator";
        IssuesPage: Page "CIT UAE Validation Issues";
    begin
        if Validator.Validate(TempHeader, TempLines, TempIssues) then begin
            Message(ReadyMsg);
            exit;
        end;
        IssuesPage.SetIssues(TempIssues);
        IssuesPage.Run();
    end;

    [EventSubscriber(ObjectType::Table, Database::"Sales Header", OnAfterValidateEvent, 'Bill-to Customer No.', false, false)]
    local procedure CopyCustomerDefaults(var Rec: Record "Sales Header"; var xRec: Record "Sales Header")
    var
        Customer: Record Customer;
    begin
        if Rec.IsTemporary() then
            exit;
        if not Customer.Get(Rec."Bill-to Customer No.") then
            exit;
        Rec."CIT UAE Transaction Type" := Customer."CIT UAE Transaction Type";
    end;
}
