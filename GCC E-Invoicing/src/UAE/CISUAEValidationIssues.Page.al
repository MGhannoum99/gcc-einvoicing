namespace CloudIT.EInvoicing.UAE;

page 70827777 "CIS UAE Validation Issues"
{
    Caption = 'UAE E-Invoice Check';
    PageType = List;
    SourceTable = "CIS UAE Validation Issue";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Issues)
            {
                field(Message; Rec.Message) { ToolTip = 'Specifies what is missing or wrong.'; }
                field("Line No."; Rec."Line No.") { ToolTip = 'Specifies the document line, if the issue is on a line.'; }
                field("Fix In"; Rec."Fix In") { ToolTip = 'Specifies where to fix it.'; }
                field("Field Reference"; Rec."Field Reference") { ToolTip = 'Specifies the PINT AE field or rule.'; }
            }
        }
    }

    procedure SetIssues(var TempIssues: Record "CIS UAE Validation Issue" temporary)
    begin
        Rec.Copy(TempIssues, true);
    end;
}
