import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'expense_report_document.dart';

class ExpenseReportExcelBuilder {
  const ExpenseReportExcelBuilder._();

  static Uint8List build(ExpenseReportDocument report) {
    final tables = report.tables;
    final archive = Archive()
      ..addFile(_file('[Content_Types].xml', _contentTypes(tables.length)))
      ..addFile(_file('_rels/.rels', _rootRelationships))
      ..addFile(_file('xl/workbook.xml', _workbook(tables)))
      ..addFile(_file(
          'xl/_rels/workbook.xml.rels', _workbookRelationships(tables.length)))
      ..addFile(_file('xl/styles.xml', _styles));
    for (var index = 0; index < tables.length; index++) {
      archive.addFile(_file('xl/worksheets/sheet${index + 1}.xml',
          _worksheet(report, tables[index])));
    }
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  static ArchiveFile _file(String path, String xml) {
    final data = utf8.encode(xml);
    return ArchiveFile(path, data.length, data);
  }

  static String _worksheet(
      ExpenseReportDocument report, ExpenseReportTable table) {
    final rows = <String>[
      _row(1, [report.snapshot.title], title: true),
      _row(2, [
        'Period: ${report.snapshot.periodLabel} | Scope: ${report.snapshot.scopeLabel} | Currency: INR'
      ]),
      _row(4, table.columns, header: true),
      for (var index = 0; index < table.rows.length; index++)
        _row(index + 5, table.rows[index]),
    ];
    final lastRow = table.rows.length + 4;
    final lastColumn = _column(table.columns.length);
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
<sheetViews><sheetView workbookViewId="0"><pane ySplit="4" topLeftCell="A5" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>
<cols><col min="1" max="1" width="26" customWidth="1"/><col min="2" max="${table.columns.length}" width="20" customWidth="1"/></cols>
<sheetData>${rows.join()}</sheetData>
<autoFilter ref="A4:$lastColumn$lastRow"/>
<pageMargins left="0.3" right="0.3" top="0.5" bottom="0.5" header="0.2" footer="0.2"/>
</worksheet>''';
  }

  static String _row(int index, List<Object> cells,
      {bool header = false, bool title = false}) {
    final values = <String>[];
    for (var column = 0; column < cells.length; column++) {
      final value = cells[column];
      final ref = '${_column(column + 1)}$index';
      final style = header
          ? 2
          : title
              ? 1
              : value is double
                  ? 3
                  : 0;
      if (value is num) {
        values.add('<c r="$ref" s="$style"><v>$value</v></c>');
      } else {
        values.add(
            '<c r="$ref" s="$style" t="inlineStr"><is><t>${_xml(value.toString())}</t></is></c>');
      }
    }
    return '<row r="$index">${values.join()}</row>';
  }

  static String _column(int index) {
    var value = index;
    var name = '';
    while (value > 0) {
      value--;
      name = String.fromCharCode(65 + value % 26) + name;
      value ~/= 26;
    }
    return name;
  }

  static String _xml(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  static String _contentTypes(int count) =>
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
<Default Extension="xml" ContentType="application/xml"/>
<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
${[
        for (var i = 1; i <= count; i++)
          '<Override PartName="/xl/worksheets/sheet$i.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
      ].join()}
</Types>''';

  static const _rootRelationships =
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>''';

  static String _workbookRelationships(int count) =>
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
${[
        for (var i = 1; i <= count; i++)
          '<Relationship Id="rId$i" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet$i.xml"/>'
      ].join()}
<Relationship Id="rId${count + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>''';

  static String _workbook(List<ExpenseReportTable> tables) =>
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
<sheets>${[
        for (var i = 0; i < tables.length; i++)
          '<sheet name="${_xml(tables[i].title)}" sheetId="${i + 1}" r:id="rId${i + 1}"/>'
      ].join()}</sheets>
</workbook>''';

  static const _styles =
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
<fonts count="2"><font><sz val="11"/><name val="Aptos"/></font><font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Aptos"/></font></fonts>
<fills count="3"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill><fill><patternFill patternType="solid"><fgColor rgb="FF172238"/><bgColor indexed="64"/></patternFill></fill></fills>
<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>
<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
<cellXfs count="4"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/><xf numFmtId="0" fontId="1" fillId="2" borderId="0" xfId="0" applyFill="1" applyFont="1"/><xf numFmtId="4" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/></cellXfs>
</styleSheet>''';
}
