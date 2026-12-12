"""Builds the bilingual (Arabic/English) Word layouts for the ZATCA invoice and credit memo reports.

Word layouts in Business Central bind content controls to a custom XML part that mirrors the report
dataset. This script writes that part and a simple A4 layout, so the layout can be rebuilt from source:

    python3 tools/layouts/make_zatca_layouts.py

Keep HEADER_COLUMNS and LINE_COLUMNS in step with the report datasets.
"""
import os
import uuid
import zipfile
from xml.sax.saxutils import escape

OUT_DIR = os.path.join(os.path.dirname(__file__), '..', '..', 'GCC E-Invoicing', 'src', 'KSA', 'Layouts')

HEADER_COLUMNS = ['TitleEn', 'TitleAr', 'No', 'IssueDate', 'IssueTime', 'SupplyDate', 'CurrencyCode',
                  'SellerNameEn', 'SellerNameAr', 'SellerVatNo', 'SellerCrNo', 'SellerAddress',
                  'BuyerName', 'BuyerVatNo', 'BuyerAddress', 'OrigInvoiceNo', 'Reason',
                  'TotalExclVat', 'TotalVat', 'TotalInclVat', 'QrCode', 'QrMissing']
LINE_COLUMNS = ['LineDescription', 'LineQuantity', 'LineUnit', 'LineUnitPrice', 'LineDiscount',
                'LineVatPct', 'LineAmount', 'LineVatAmount', 'LineTotal']

REPORTS = [
    (70100000, 'CIT ZATCA Sales Invoice', 'CITZATCASalesInvoice.docx', 'Original invoice', 'الفاتورة الأصلية'),
    (70100001, 'CIT ZATCA Sales Credit Memo', 'CITZATCASalesCreditMemo.docx', 'Original invoice', 'الفاتورة الأصلية'),
]

W = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'
W15 = 'http://schemas.microsoft.com/office/word/2012/wordml'
FONT = 'Arial'  # has Arabic glyphs and is available in Business Central online rendering
QR_FONT = 'IDAutomation2D'


def ns_for(report_id, name):
    return 'urn:microsoft-dynamics-nav/reports/%s/%d/' % (name.replace(' ', '_'), report_id)


class Doc:
    def __init__(self, ns, store_id):
        self.ns = ns
        self.store_id = store_id
        self.next_id = 1000

    def _id(self):
        self.next_id += 1
        return self.next_id

    def binding(self, xpath):
        return ('<w:dataBinding w:prefixMappings="xmlns:ns0=\'%s\'" w:xpath="%s" w:storeItemID="%s"/>'
                % (self.ns, xpath, self.store_id))

    @staticmethod
    def rpr(size=9, bold=False, rtl=False, font=FONT, color=None):
        parts = ['<w:rFonts w:ascii="%s" w:hAnsi="%s" w:cs="%s"/>' % (font, font, font)]
        if bold:
            parts.append('<w:b/><w:bCs/>')
        if color:
            parts.append('<w:color w:val="%s"/>' % color)
        parts.append('<w:sz w:val="%d"/><w:szCs w:val="%d"/>' % (size * 2, size * 2))
        if rtl:
            parts.append('<w:rtl/>')
        return '<w:rPr>%s</w:rPr>' % ''.join(parts)

    def text(self, value, size=9, bold=False, rtl=False, color=None):
        return '<w:r>%s<w:t xml:space="preserve">%s</w:t></w:r>' % (self.rpr(size, bold, rtl, color=color), escape(value))

    def field(self, xpath, placeholder, size=9, bold=False, rtl=False, font=FONT):
        return ('<w:sdt><w:sdtPr>%s<w:id w:val="%d"/><w:alias w:val="%s"/><w:tag w:val="%s"/>%s<w:text/></w:sdtPr>'
                '<w:sdtContent><w:r>%s<w:t>%s</w:t></w:r></w:sdtContent></w:sdt>'
                % (self.rpr(size, bold, rtl, font), self._id(), placeholder, placeholder, self.binding(xpath),
                   self.rpr(size, bold, rtl, font), escape(placeholder)))

    @staticmethod
    def para(runs, align='left', rtl=False, after=0):
        bidi = '<w:bidi/>' if rtl else ''
        return ('<w:p><w:pPr>%s<w:spacing w:before="0" w:after="%d"/><w:jc w:val="%s"/></w:pPr>%s</w:p>'
                % (bidi, after, align, runs))

    @staticmethod
    def cell(content, width, shade=None, span=1):
        shd = '<w:shd w:val="clear" w:color="auto" w:fill="%s"/>' % shade if shade else ''
        gs = '<w:gridSpan w:val="%d"/>' % span if span > 1 else ''
        return ('<w:tc><w:tcPr><w:tcW w:w="%d" w:type="dxa"/>%s%s<w:vAlign w:val="center"/></w:tcPr>%s</w:tc>'
                % (width, gs, shd, content))

    @staticmethod
    def table(rows_xml, widths, borders=True, align='left'):
        b = ('<w:tblBorders>' + ''.join('<w:%s w:val="single" w:sz="4" w:space="0" w:color="A6A6A6"/>' % e
                                       for e in ['top', 'left', 'bottom', 'right', 'insideH', 'insideV'])
             + '</w:tblBorders>') if borders else ''
        grid = ''.join('<w:gridCol w:w="%d"/>' % w for w in widths)
        return ('<w:tbl><w:tblPr><w:tblW w:w="%d" w:type="dxa"/><w:jc w:val="%s"/>%s<w:tblLayout w:type="fixed"/>'
                '<w:tblCellMar><w:left w:w="60" w:type="dxa"/><w:right w:w="60" w:type="dxa"/></w:tblCellMar>'
                '</w:tblPr><w:tblGrid>%s</w:tblGrid>%s</w:tbl>' % (sum(widths), align, b, grid, rows_xml))

    @staticmethod
    def row(cells_xml, header=False):
        trpr = '<w:trPr><w:tblHeader/></w:trPr>' if header else ''
        return '<w:tr>%s%s</w:tr>' % (trpr, cells_xml)


def build_document(doc, orig_en, orig_ar):
    H = '/ns0:NavWordReportXmlPart[1]/ns0:Header[1]/ns0:'
    L = '/ns0:NavWordReportXmlPart[1]/ns0:Header[1]/ns0:Line[1]/ns0:'
    grey = 'F2F2F2'
    body = []

    # Title and QR code
    title = (doc.para(doc.field(H + 'TitleEn[1]', 'TitleEn', 14, True)) +
             doc.para(doc.field(H + 'TitleAr[1]', 'TitleAr', 14, True, True), 'right', True))
    qr = doc.para(doc.field(H + 'QrCode[1]', 'QrCode', 5, font=QR_FONT), 'right')
    body.append(doc.table(doc.row(doc.cell(title, 7400) + doc.cell(qr, 3000)), [7400, 3000], borders=False))
    body.append(doc.para('', after=120))

    # Document details: English label | value | Arabic label
    def info_row(en, ar, xpath, name):
        return doc.row(doc.cell(doc.para(doc.text(en, bold=True)), 2600, grey) +
                       doc.cell(doc.para(doc.field(H + xpath, name)), 5200) +
                       doc.cell(doc.para(doc.text(ar, bold=True, rtl=True), 'right', True), 2600, grey))
    rows = [info_row('Number', 'الرقم', 'No[1]', 'No'),
            info_row('Issue date', 'تاريخ الإصدار', 'IssueDate[1]', 'IssueDate'),
            info_row('Issue time', 'وقت الإصدار', 'IssueTime[1]', 'IssueTime'),
            info_row('Supply date', 'تاريخ التوريد', 'SupplyDate[1]', 'SupplyDate'),
            info_row('Currency', 'العملة', 'CurrencyCode[1]', 'CurrencyCode'),
            info_row(orig_en, orig_ar, 'OrigInvoiceNo[1]', 'OrigInvoiceNo'),
            info_row('Reason', 'السبب', 'Reason[1]', 'Reason')]
    body.append(doc.table(''.join(rows), [2600, 5200, 2600]))
    body.append(doc.para('', after=120))

    # Seller and buyer
    def party(lines):
        return ''.join(doc.para(x) for x in lines)
    seller = party([doc.text('Seller  ', bold=True) + doc.text('البائع', bold=True, rtl=True),
                    doc.field(H + 'SellerNameEn[1]', 'SellerNameEn', bold=True),
                    doc.field(H + 'SellerNameAr[1]', 'SellerNameAr', bold=True, rtl=True),
                    doc.text('VAT number / الرقم الضريبي: ') + doc.field(H + 'SellerVatNo[1]', 'SellerVatNo'),
                    doc.text('CR number / رقم السجل التجاري: ') + doc.field(H + 'SellerCrNo[1]', 'SellerCrNo'),
                    doc.text('Address / العنوان: ') + doc.field(H + 'SellerAddress[1]', 'SellerAddress')])
    buyer = party([doc.text('Buyer  ', bold=True) + doc.text('المشتري', bold=True, rtl=True),
                   doc.field(H + 'BuyerName[1]', 'BuyerName', bold=True),
                   doc.text('VAT number / الرقم الضريبي: ') + doc.field(H + 'BuyerVatNo[1]', 'BuyerVatNo'),
                   doc.text('Address / العنوان: ') + doc.field(H + 'BuyerAddress[1]', 'BuyerAddress')])
    body.append(doc.table(doc.row(doc.cell(seller, 5200) + doc.cell(buyer, 5200)), [5200, 5200]))
    body.append(doc.para('', after=120))

    # Lines
    cols = [('Description', 'الوصف', 'LineDescription', 2600, 'left'),
            ('Qty', 'الكمية', 'LineQuantity', 800, 'right'),
            ('Unit', 'الوحدة', 'LineUnit', 700, 'left'),
            ('Unit price', 'سعر الوحدة', 'LineUnitPrice', 1000, 'right'),
            ('Discount', 'الخصم', 'LineDiscount', 900, 'right'),
            ('Excl. VAT', 'غير شامل الضريبة', 'LineAmount', 1100, 'right'),
            ('VAT %', 'نسبة الضريبة', 'LineVatPct', 700, 'right'),
            ('VAT', 'الضريبة', 'LineVatAmount', 1000, 'right'),
            ('Incl. VAT', 'شامل الضريبة', 'LineTotal', 1100, 'right')]
    widths = [c[3] for c in cols]
    head = doc.row(''.join(doc.cell(doc.para(doc.text(en, 8, True), c_al) +
                                    doc.para(doc.text(ar, 8, True, True), c_al, True), w, grey)
                           for en, ar, _, w, c_al in cols), header=True)
    line_cells = ''.join(doc.cell(doc.para(doc.field(L + name + '[1]', name, 8), al), w)
                         for _, _, name, w, al in cols)
    repeating = ('<w:sdt><w:sdtPr><w:id w:val="%d"/><w:alias w:val="Line"/><w:tag w:val="Line"/>'
                 '<w15:dataBinding w:prefixMappings="xmlns:ns0=\'%s\'" w:xpath="/ns0:NavWordReportXmlPart[1]/ns0:Header[1]/ns0:Line" w:storeItemID="%s"/>'
                 '<w15:repeatingSection/></w:sdtPr><w:sdtContent>'
                 '<w:sdt><w:sdtPr><w:id w:val="%d"/><w15:repeatingSectionItem/></w:sdtPr><w:sdtContent>%s</w:sdtContent></w:sdt>'
                 '</w:sdtContent></w:sdt>' % (doc._id(), doc.ns, doc.store_id, doc._id(), doc.row(line_cells)))
    body.append(doc.table(head + repeating, widths))
    body.append(doc.para('', after=120))

    # Totals
    def total_row(en, ar, xpath, name, bold=False):
        return doc.row(doc.cell(doc.para(doc.text(en, 9, True)), 2600, grey) +
                       doc.cell(doc.para(doc.field(H + xpath, name, 9, bold), 'right'), 2000) +
                       doc.cell(doc.para(doc.text(ar, 9, True, True), 'right', True), 2600, grey))
    totals = (total_row('Total excl. VAT', 'الإجمالي غير شامل ضريبة القيمة المضافة', 'TotalExclVat[1]', 'TotalExclVat') +
              total_row('Total VAT', 'إجمالي ضريبة القيمة المضافة', 'TotalVat[1]', 'TotalVat') +
              total_row('Total incl. VAT', 'الإجمالي شامل ضريبة القيمة المضافة', 'TotalInclVat[1]', 'TotalInclVat', True))
    body.append(doc.table(totals, [2600, 2000, 2600], align='right'))

    header_section = ''.join(body)
    # Repeat everything once per document. No trailing page break: it added an empty last page.
    wrapped = ('<w:sdt><w:sdtPr><w:id w:val="%d"/><w:alias w:val="Header"/><w:tag w:val="Header"/>'
               '<w15:dataBinding w:prefixMappings="xmlns:ns0=\'%s\'" w:xpath="/ns0:NavWordReportXmlPart[1]/ns0:Header" w:storeItemID="%s"/>'
               '<w15:repeatingSection/></w:sdtPr><w:sdtContent>'
               '<w:sdt><w:sdtPr><w:id w:val="%d"/><w15:repeatingSectionItem/></w:sdtPr><w:sdtContent>%s</w:sdtContent></w:sdt>'
               '</w:sdtContent></w:sdt>'
               % (doc._id(), doc.ns, doc.store_id, doc._id(), header_section))
    sect = ('<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
            '<w:pgMar w:top="720" w:right="720" w:bottom="720" w:left="720" w:header="360" w:footer="360" w:gutter="0"/></w:sectPr>')
    return ('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<w:document xmlns:w="%s" xmlns:w15="%s" '
            'xmlns:mc="http://schemas.openxmlformats.org/markup-compatibility/2006" mc:Ignorable="w15">'
            '<w:body>%s<w:p/>%s</w:body></w:document>' % (W, W15, wrapped, sect))


def custom_xml(ns):
    header = ''.join('<%s>%s</%s>' % (c, c, c) for c in HEADER_COLUMNS)
    line = ''.join('<%s>%s</%s>' % (c, c, c) for c in LINE_COLUMNS)
    return ('<?xml version="1.0" encoding="utf-16"?><NavWordReportXmlPart xmlns="%s"><Header>%s<Line>%s</Line></Header></NavWordReportXmlPart>'
            % (ns, header, line))


def write_docx(path, report_id, name, orig_en, orig_ar):
    ns = ns_for(report_id, name)
    store_id = '{%s}' % str(uuid.uuid5(uuid.NAMESPACE_URL, ns)).upper()
    doc = Doc(ns, store_id)
    files = {
        '[Content_Types].xml': (
            '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
            '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
            '<Default Extension="xml" ContentType="application/xml"/>'
            '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
            '<Override PartName="/word/settings.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.settings+xml"/>'
            '<Override PartName="/customXml/item1.xml" ContentType="application/xml"/>'
            '<Override PartName="/customXml/itemProps1.xml" ContentType="application/vnd.openxmlformats-officedocument.customXmlProperties+xml"/>'
            '</Types>'),
        '_rels/.rels': (
            '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
            '</Relationships>'),
        'word/_rels/document.xml.rels': (
            '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/customXml" Target="../customXml/item1.xml"/>'
            '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/settings" Target="settings.xml"/>'
            '</Relationships>'),
        # Repeating sections (w15) only work in Word 2013+ compatibility mode. Without this part the
        # document is treated as Word 2007, the repeaters are dropped, and Business Central printed a blank page.
        'word/settings.xml': (
            '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<w:settings xmlns:w="%s"><w:compat>'
            '<w:compatSetting w:name="compatibilityMode" w:uri="http://schemas.microsoft.com/office/word" w:val="15"/>'
            '<w:compatSetting w:name="overrideTableStyleFontSizeAndJustification" w:uri="http://schemas.microsoft.com/office/word" w:val="1"/>'
            '<w:compatSetting w:name="enableOpenTypeFeatures" w:uri="http://schemas.microsoft.com/office/word" w:val="1"/>'
            '<w:compatSetting w:name="doNotFlipMirrorIndents" w:uri="http://schemas.microsoft.com/office/word" w:val="1"/>'
            '<w:compatSetting w:name="differentiateMultirowTableHeaders" w:uri="http://schemas.microsoft.com/office/word" w:val="1"/>'
            '</w:compat></w:settings>' % W),
        'customXml/_rels/item1.xml.rels': (
            '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/customXmlProps" Target="itemProps1.xml"/>'
            '</Relationships>'),
        'customXml/itemProps1.xml': (
            '<?xml version="1.0" encoding="UTF-8" standalone="no"?>'
            '<ds:datastoreItem ds:itemID="%s" xmlns:ds="http://schemas.openxmlformats.org/officeDocument/2006/customXml">'
            '<ds:schemaRefs><ds:schemaRef ds:uri="%s"/></ds:schemaRefs></ds:datastoreItem>' % (store_id, ns)),
        'word/document.xml': build_document(doc, orig_en, orig_ar),
    }
    with zipfile.ZipFile(path, 'w', zipfile.ZIP_DEFLATED) as z:
        for name_, content in files.items():
            z.writestr(name_, content.encode('utf-8'))
        z.writestr('customXml/item1.xml', custom_xml(ns).encode('utf-16'))


if __name__ == '__main__':
    os.makedirs(OUT_DIR, exist_ok=True)
    for report_id, name, file_name, orig_en, orig_ar in REPORTS:
        write_docx(os.path.join(OUT_DIR, file_name), report_id, name, orig_en, orig_ar)
        print('wrote', file_name)
