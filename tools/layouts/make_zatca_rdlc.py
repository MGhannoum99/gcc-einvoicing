"""Builds the bilingual (Arabic/English) RDLC layouts for the ZATCA invoice and credit memo reports.

RDLC binds to the report dataset by column name, so it does not depend on a Word custom XML part.
(The Word layouts printed a blank page in Business Central although the dataset had rows.)

    python3 tools/layouts/make_zatca_rdlc.py

Keep HEADER_COLUMNS and LINE_COLUMNS in step with the report datasets.
"""
import os
from xml.sax.saxutils import escape

OUT_DIR = os.path.join(os.path.dirname(__file__), '..', '..', 'GCC E-Invoicing', 'src', 'KSA', 'Layouts')

HEADER_COLUMNS = ['TitleEn', 'TitleAr', 'No', 'IssueDate', 'IssueTime', 'SupplyDate', 'CurrencyCode',
                  'SellerNameEn', 'SellerNameAr', 'SellerVatNo', 'SellerCrNo', 'SellerAddress',
                  'BuyerName', 'BuyerVatNo', 'BuyerAddress', 'OrigInvoiceNo', 'Reason',
                  'TotalExclVat', 'TotalVat', 'TotalInclVat', 'QrCode', 'QrMissing']
LINE_COLUMNS = ['LineDescription', 'LineQuantity', 'LineUnit', 'LineUnitPrice', 'LineDiscount',
                'LineVatPct', 'LineAmount', 'LineVatAmount', 'LineTotal']

REPORTS = ['CISZATCASalesInvoice.rdlc', 'CISZATCASalesCreditMemo.rdlc']

FONT = 'Arial'
QR_FONT = 'IDAutomation2D'
GREY = '#EDEDED'


def lit(text):
    """RDL expression for a literal string (Arabic safe)."""
    return '="%s"' % text.replace('"', '""')


def f(col):
    return '=First(Fields!%s.Value)' % col


class Rdl:
    def __init__(self):
        self.n = 0

    def name(self, prefix):
        self.n += 1
        return '%s%d' % (prefix, self.n)

    @staticmethod
    def run(value, size=9, bold=False, font=FONT):
        return ('<TextRun><Value>%s</Value><Style><FontFamily>%s</FontFamily><FontSize>%spt</FontSize>%s</Style></TextRun>'
                % (escape(value), font, size, '<FontWeight>Bold</FontWeight>' if bold else ''))

    def para(self, value, size=9, bold=False, align='Left', font=FONT):
        # The 2D font draws each text line as a band of QR modules. Default line spacing leaves white
        # stripes between bands, which makes the QR code unreadable, so line height = font size.
        line_height = '<LineHeight>%spt</LineHeight>' % size if font == QR_FONT else ''
        return ('<Paragraph><TextRuns>%s</TextRuns><Style><TextAlign>%s</TextAlign>%s</Style></Paragraph>'
                % (self.run(value, size, bold, font), align, line_height))

    def textbox(self, paras, pos=None, rtl=False, border=False, shade=None, hidden=None, prefix='Tb'):
        """paras: list of (value, size, bold, align[, font]). pos: (top, left, height, width) in cm, or None in a tablix cell."""
        body = ''.join(self.para(*p) for p in paras)
        style = '<Border><Style>%s</Style><Color>#999999</Color></Border>' % ('Solid' if border else 'None')
        if shade:
            style += '<BackgroundColor>%s</BackgroundColor>' % shade
        if rtl:
            style += '<Direction>RTL</Direction>'
        style += '<VerticalAlign>Middle</VerticalAlign><PaddingLeft>2pt</PaddingLeft><PaddingRight>2pt</PaddingRight><PaddingTop>1pt</PaddingTop><PaddingBottom>1pt</PaddingBottom>'
        geo = ''
        if pos:
            geo = '<Top>%scm</Top><Left>%scm</Left><Height>%scm</Height><Width>%scm</Width>' % pos
        vis = '<Visibility><Hidden>%s</Hidden></Visibility>' % escape(hidden) if hidden else ''
        return ('<Textbox Name="%s"><CanGrow>true</CanGrow><KeepTogether>true</KeepTogether><Paragraphs>%s</Paragraphs>'
                '%s%s<Style>%s</Style></Textbox>' % (self.name(prefix), body, geo, vis, style))


def lines_tablix(r, top):
    cols = [  # (column, English, Arabic, width cm, align)
        ('LineDescription', 'Description', 'الوصف', 5.2, 'Left'),
        ('LineQuantity', 'Qty', 'الكمية', 1.4, 'Right'),
        ('LineUnit', 'Unit', 'الوحدة', 1.5, 'Left'),
        ('LineUnitPrice', 'Unit price', 'سعر الوحدة', 2.0, 'Right'),
        ('LineDiscount', 'Discount', 'الخصم', 1.8, 'Right'),
        ('LineVatPct', 'VAT %', 'نسبة الضريبة', 1.4, 'Right'),
        ('LineAmount', 'Amount', 'المبلغ', 1.9, 'Right'),
        ('LineVatAmount', 'VAT', 'الضريبة', 1.8, 'Right'),
        ('LineTotal', 'Total', 'الإجمالي', 2.0, 'Right'),
    ]
    width = sum(c[3] for c in cols)
    head = ''.join('<TablixCell><CellContents>%s</CellContents></TablixCell>' %
                   r.textbox([(lit(en), 7, True, 'Center'), (lit(ar), 7, True, 'Center')], border=True, shade=GREY)
                   for _, en, ar, _, _ in cols)
    det = ''.join('<TablixCell><CellContents>%s</CellContents></TablixCell>' %
                  r.textbox([('=Fields!%s.Value' % col, 8, False, al)], border=True)
                  for col, _, _, _, al in cols)
    return ('<Tablix Name="Lines"><TablixBody><TablixColumns>%s</TablixColumns><TablixRows>'
            '<TablixRow><Height>0.8cm</Height><TablixCells>%s</TablixCells></TablixRow>'
            '<TablixRow><Height>0.5cm</Height><TablixCells>%s</TablixCells></TablixRow>'
            '</TablixRows></TablixBody>'
            '<TablixColumnHierarchy><TablixMembers>%s</TablixMembers></TablixColumnHierarchy>'
            '<TablixRowHierarchy><TablixMembers>'
            '<TablixMember><KeepWithGroup>After</KeepWithGroup><RepeatOnNewPage>true</RepeatOnNewPage></TablixMember>'
            '<TablixMember><Group Name="LineDetails" /></TablixMember>'
            '</TablixMembers></TablixRowHierarchy>'
            '<DataSetName>DataSet_Result</DataSetName>'
            '<Filters><Filter><FilterExpression>=Fields!LineDescription.Value &lt;&gt; ""</FilterExpression>'
            '<Operator>Equal</Operator><FilterValues><FilterValue DataType="Boolean">true</FilterValue></FilterValues></Filter></Filters>'
            '<Top>%scm</Top><Left>0cm</Left><Height>1.3cm</Height><Width>%scm</Width><Style /></Tablix>'
            % (''.join('<TablixColumn><Width>%scm</Width></TablixColumn>' % c[3] for c in cols),
               head, det, '<TablixMember />' * len(cols), top, round(width, 2)))


def doc_rectangle(r):
    items = []
    # Title (left) and QR code (right).
    items.append(r.textbox([(f('TitleEn'), 14, True, 'Left')], (0, 0, 0.8, 13)))
    items.append(r.textbox([(f('TitleAr'), 14, True, 'Right')], (0.8, 0, 0.8, 13), rtl=True))
    # 5pt gives modules of about 0.45 mm, large enough for phone scanners; the box is wide enough not to wrap.
    items.append(r.textbox([(f('QrCode'), 5, False, 'Center', QR_FONT)], (0, 13.5, 4.8, 5.5)))
    items.append(r.textbox([(lit('QR code not available / رمز الاستجابة السريعة غير متاح'), 7, False, 'Center')],
                           (4.9, 13.5, 0.6, 5.5), hidden='=CStr(First(Fields!QrMissing.Value)) <> "True"'))
    # Document details.
    rows = [('Number', 'الرقم', 'No'), ('Issue date', 'تاريخ الإصدار', 'IssueDate'), ('Issue time', 'وقت الإصدار', 'IssueTime'),
            ('Supply date', 'تاريخ التوريد', 'SupplyDate'), ('Currency', 'العملة', 'CurrencyCode'),
            ('Original invoice', 'الفاتورة الأصلية', 'OrigInvoiceNo'), ('Reason', 'السبب', 'Reason')]
    top = 1.8
    for en, ar, col in rows:
        hidden = '=First(Fields!%s.Value) = ""' % col if col in ('OrigInvoiceNo', 'Reason') else None
        items.append(r.textbox([(lit(en), 8, True, 'Left')], (top, 0, 0.5, 3.2), shade=GREY, border=True, hidden=hidden))
        items.append(r.textbox([(f(col), 8, False, 'Left')], (top, 3.2, 0.5, 6.6), border=True, hidden=hidden))
        items.append(r.textbox([(lit(ar), 8, True, 'Right')], (top, 9.8, 0.5, 3.2), rtl=True, shade=GREY, border=True, hidden=hidden))
        top += 0.5
    # Seller and buyer.
    top += 0.3
    items.append(r.textbox([
        (lit('Seller / البائع'), 9, True, 'Left'),
        (f('SellerNameEn'), 8, False, 'Left'),
        (f('SellerNameAr'), 8, False, 'Left'),
        ('="VAT no. / الرقم الضريبي: " & First(Fields!SellerVatNo.Value)', 8, False, 'Left'),
        ('="CR no. / السجل التجاري: " & First(Fields!SellerCrNo.Value)', 8, False, 'Left'),
        (f('SellerAddress'), 8, False, 'Left')], (top, 0, 2.8, 9.4), border=True))
    items.append(r.textbox([
        (lit('Buyer / المشتري'), 9, True, 'Left'),
        (f('BuyerName'), 8, False, 'Left'),
        ('="VAT no. / الرقم الضريبي: " & First(Fields!BuyerVatNo.Value)', 8, False, 'Left'),
        (f('BuyerAddress'), 8, False, 'Left')], (top, 9.6, 2.8, 9.4), border=True))
    top += 3.1
    items.append(lines_tablix(r, round(top, 2)))
    top += 1.6
    for en, ar, col, bold in [('Total excl. VAT', 'الإجمالي غير شامل ضريبة القيمة المضافة', 'TotalExclVat', False),
                              ('Total VAT', 'إجمالي ضريبة القيمة المضافة', 'TotalVat', False),
                              ('Total incl. VAT', 'الإجمالي شامل ضريبة القيمة المضافة', 'TotalInclVat', True)]:
        items.append(r.textbox([(lit(en), 8, True, 'Left')], (round(top, 2), 7.0, 0.55, 3.4), shade=GREY, border=True))
        items.append(r.textbox([(f(col), 8, bold, 'Right')], (round(top, 2), 10.4, 0.55, 2.6), border=True))
        items.append(r.textbox([(lit(ar), 8, True, 'Right')], (round(top, 2), 13.0, 0.55, 6.0), rtl=True, shade=GREY, border=True))
        top += 0.55
    height = round(top + 0.2, 2)
    rect = ('<Rectangle Name="DocRect"><ReportItems>%s</ReportItems><Style /></Rectangle>'
            % ''.join(items))
    return rect, height


def build():
    r = Rdl()
    rect, height = doc_rectangle(r)
    doc = ('<Tablix Name="Documents"><TablixBody><TablixColumns><TablixColumn><Width>19cm</Width></TablixColumn></TablixColumns>'
           '<TablixRows><TablixRow><Height>%scm</Height><TablixCells><TablixCell><CellContents>%s</CellContents></TablixCell></TablixCells></TablixRow></TablixRows>'
           '</TablixBody><TablixColumnHierarchy><TablixMembers><TablixMember /></TablixMembers></TablixColumnHierarchy>'
           '<TablixRowHierarchy><TablixMembers><TablixMember><Group Name="Document"><GroupExpressions><GroupExpression>=Fields!No.Value</GroupExpression></GroupExpressions>'
           '<PageBreak><BreakLocation>Between</BreakLocation></PageBreak></Group></TablixMember></TablixMembers></TablixRowHierarchy>'
           '<DataSetName>DataSet_Result</DataSetName><Top>0cm</Top><Left>0cm</Left><Height>%scm</Height><Width>19cm</Width><Style /></Tablix>'
           % (height, rect, height))
    fields = ''.join('<Field Name="%s"><DataField>%s</DataField></Field>' % (c, c) for c in HEADER_COLUMNS + LINE_COLUMNS)
    return ('<?xml version="1.0" encoding="utf-8"?>\n'
            '<Report xmlns="http://schemas.microsoft.com/sqlserver/reporting/2016/01/reportdefinition" '
            'xmlns:rd="http://schemas.microsoft.com/SQLServer/reporting/reportdesigner">'
            '<AutoRefresh>0</AutoRefresh>'
            '<DataSources><DataSource Name="DataSource"><ConnectionProperties><DataProvider>SQL</DataProvider><ConnectString /></ConnectionProperties>'
            '<rd:SecurityType>None</rd:SecurityType></DataSource></DataSources>'
            '<DataSets><DataSet Name="DataSet_Result"><Query><DataSourceName>DataSource</DataSourceName><CommandText /></Query>'
            '<Fields>%s</Fields></DataSet></DataSets>'
            '<ReportSections><ReportSection><Body><ReportItems>%s</ReportItems><Height>%scm</Height><Style /></Body>'
            '<Width>19cm</Width><Page><PageHeight>29.7cm</PageHeight><PageWidth>21cm</PageWidth>'
            '<LeftMargin>1cm</LeftMargin><RightMargin>1cm</RightMargin><TopMargin>1cm</TopMargin><BottomMargin>1cm</BottomMargin><Style /></Page>'
            '</ReportSection></ReportSections>'
            '<rd:ReportUnitType>Cm</rd:ReportUnitType></Report>\n' % (fields, doc, height))


if __name__ == '__main__':
    xml = build()
    for name in REPORTS:
        with open(os.path.join(OUT_DIR, name), 'w', encoding='utf-8') as fh:
            fh.write(xml)
        print('wrote', name)
