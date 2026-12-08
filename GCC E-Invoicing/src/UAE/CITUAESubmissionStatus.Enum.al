namespace CloudIT.EInvoicing.UAE;

enum 70100203 "CIT UAE Submission Status"
{
    Extensible = false;

    value(0; Created) { Caption = 'Created'; }
    value(1; Sent) { Caption = 'Sent to ASP'; }
    value(2; "Accepted by ASP") { Caption = 'Accepted by ASP'; }
    value(3; Delivered) { Caption = 'Delivered to buyer'; }
    value(4; "Reported to FTA") { Caption = 'Reported to FTA'; }
    value(5; Rejected) { Caption = 'Rejected'; }
    value(6; Error) { Caption = 'Error'; }
}
