namespace CloudIT.EInvoicing.UAE;

/// <summary>One row per E-Document sent through or received from the ASP: ASP document ID, status and the last response.</summary>
table 70100203 "CIT UAE Submission"
{
    Caption = 'UAE E-Invoice Submission';
    DataClassification = CustomerContent;
    DataPerCompany = true;
    LookupPageId = "CIT UAE Submissions";
    DrillDownPageId = "CIT UAE Submissions";

    fields
    {
        field(1; "E-Document Entry No."; Integer) { Caption = 'E-Document Entry No.'; }
        field(2; "Document No."; Code[20]) { Caption = 'Document No.'; }
        field(3; "Document UUID"; Guid) { Caption = 'Document UUID'; }
        field(4; Incoming; Boolean) { Caption = 'Incoming'; }
        field(5; ASP; Enum "CIT UAE ASP") { Caption = 'ASP'; }
        field(6; "ASP Document ID"; Text[100]) { Caption = 'ASP document ID'; }
        field(7; Status; Enum "CIT UAE Submission Status") { Caption = 'Status'; }
        field(8; "Status Message"; Text[2048]) { Caption = 'Status message'; }
        field(9; "HTTP Status"; Integer) { Caption = 'HTTP status'; }
        field(10; "Submitted At"; DateTime) { Caption = 'Submitted at'; }
        field(11; "Last Status At"; DateTime) { Caption = 'Last status at'; }
        field(12; "Last Response"; Blob) { Caption = 'Last response'; }
    }

    keys
    {
        key(PK; "E-Document Entry No.") { Clustered = true; }
        key(AspId; "ASP Document ID") { }
    }

    procedure SetLastResponse(ResponseText: Text)
    var
        OutStr: OutStream;
    begin
        Clear("Last Response");
        "Last Response".CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(ResponseText);
        "Last Status At" := CurrentDateTime();
    end;

    procedure GetLastResponse(): Text
    var
        InStr: InStream;
        ResponseText: Text;
    begin
        CalcFields("Last Response");
        if not "Last Response".HasValue() then
            exit('');
        "Last Response".CreateInStream(InStr, TextEncoding::UTF8);
        InStr.Read(ResponseText);
        exit(ResponseText);
    end;
}
