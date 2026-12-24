namespace CloudIT.EInvoicing.KSA;

/// <summary>
/// ZATCA's tax exemption (or exception) reason codes and their standard English texts, from the
/// XML Implementation Standard section 11.2.4. ZATCA checks that a Z, E or O tax category carries
/// one of these codes (BR-KSA-69) and that the reason text matches the code's standard text
/// (BR-KSA-83). VATEX-SA-OOS has no standard text: the taxpayer writes the reason.
/// </summary>
codeunit 70827598 "CIS ZATCA VAT Exemptions"
{
    Access = Internal;

    var
        OutOfScopeCodeTok: Label 'VATEX-SA-OOS', Locked = true;
        EducationCodeTok: Label 'VATEX-SA-EDU', Locked = true;
        HealthcareCodeTok: Label 'VATEX-SA-HEA', Locked = true;

    /// <summary>Returns the VAT category (E, Z or O) a code belongs to, or blank for an unknown code.</summary>
    procedure CategoryOf(ExemptionCode: Code[20]): Code[2]
    var
        Category: Code[2];
        StandardText: Text[250];
    begin
        if Lookup(ExemptionCode, Category, StandardText) then
            exit(Category);
        exit('');
    end;

    /// <summary>Returns the standard reason text for a code. Blank for VATEX-SA-OOS and unknown codes.</summary>
    procedure StandardTextOf(ExemptionCode: Code[20]): Text[250]
    var
        Category: Code[2];
        StandardText: Text[250];
    begin
        if Lookup(ExemptionCode, Category, StandardText) then
            exit(StandardText);
        exit('');
    end;

    /// <summary>True for codes whose reason text the taxpayer writes (only VATEX-SA-OOS).</summary>
    procedure HasFreeText(ExemptionCode: Code[20]): Boolean
    begin
        exit(ExemptionCode = OutOfScopeCodeTok);
    end;

    /// <summary>True for private education and healthcare to citizens, which need the buyer's national ID (BR-KSA-49).</summary>
    procedure NeedsBuyerNationalId(ExemptionCode: Code[20]): Boolean
    begin
        exit(ExemptionCode in [EducationCodeTok, HealthcareCodeTok]);
    end;

    /// <summary>Comma-separated codes for a category, for messages and tooltips.</summary>
    procedure CodesFor(Category: Code[2]): Text
    begin
        case Category of
            'E':
                exit('VATEX-SA-29, VATEX-SA-29-7, VATEX-SA-30');
            'Z':
                exit('VATEX-SA-32, VATEX-SA-33, VATEX-SA-34-1 to VATEX-SA-34-5, VATEX-SA-35, VATEX-SA-36, VATEX-SA-EDU, VATEX-SA-HEA, VATEX-SA-MLTRY');
            'O':
                exit(OutOfScopeCodeTok);
        end;
        exit('');
    end;

    local procedure Lookup(ExemptionCode: Code[20]; var Category: Code[2]; var StandardText: Text[250]): Boolean
    begin
        Category := '';
        StandardText := '';
        case ExemptionCode of
            'VATEX-SA-29':
                exit(SetResult(Category, StandardText, 'E', 'Financial services mentioned in Article 29 of the VAT Regulations'));
            'VATEX-SA-29-7':
                exit(SetResult(Category, StandardText, 'E', 'Life insurance services mentioned in Article 29 of the VAT Regulations'));
            'VATEX-SA-30':
                exit(SetResult(Category, StandardText, 'E', 'Real estate transactions mentioned in Article 30 of the VAT Regulations'));
            'VATEX-SA-32':
                exit(SetResult(Category, StandardText, 'Z', 'Export of goods'));
            'VATEX-SA-33':
                exit(SetResult(Category, StandardText, 'Z', 'Export of services'));
            'VATEX-SA-34-1':
                exit(SetResult(Category, StandardText, 'Z', 'The international transport of Goods'));
            'VATEX-SA-34-2':
                exit(SetResult(Category, StandardText, 'Z', 'international transport of passengers'));
            'VATEX-SA-34-3':
                exit(SetResult(Category, StandardText, 'Z', 'services directly connected and incidental to a Supply of international passenger transport'));
            'VATEX-SA-34-4':
                exit(SetResult(Category, StandardText, 'Z', 'Supply of a qualifying means of transport'));
            'VATEX-SA-34-5':
                exit(SetResult(Category, StandardText, 'Z', 'Any services relating to Goods or passenger transportation, as defined in article twenty five of these Regulations'));
            'VATEX-SA-35':
                exit(SetResult(Category, StandardText, 'Z', 'Medicines and medical equipment'));
            'VATEX-SA-36':
                exit(SetResult(Category, StandardText, 'Z', 'Qualifying metals'));
            'VATEX-SA-EDU':
                exit(SetResult(Category, StandardText, 'Z', 'Private education to citizen'));
            'VATEX-SA-HEA':
                exit(SetResult(Category, StandardText, 'Z', 'Private healthcare to citizen'));
            'VATEX-SA-MLTRY':
                exit(SetResult(Category, StandardText, 'Z', 'supply of qualified military goods'));
            'VATEX-SA-OOS':
                exit(SetResult(Category, StandardText, 'O', ''));
        end;
        exit(false);
    end;

    local procedure SetResult(var Category: Code[2]; var StandardText: Text[250]; NewCategory: Code[2]; NewText: Text[250]): Boolean
    begin
        Category := NewCategory;
        StandardText := NewText;
        exit(true);
    end;
}
