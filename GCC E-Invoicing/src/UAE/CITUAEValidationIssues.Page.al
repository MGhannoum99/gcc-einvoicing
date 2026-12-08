namespace CloudIT.EInvoicing.UAE;

page 70100202 "CIT UAE Validation Issues"
{
    Caption = 'UAE E-Invoice Check';
    PageType = List;
    SourceTable = "CIT UAE Validation Issue";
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

    procedure SetIssues(var TempIssues: Record "CIT UAE Validation Issue" temporary)
    begin
        Rec.Copy(TempIssues, true);
    end;
}
