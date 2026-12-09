import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class BatchQrPdfService {
  static Future<void> printOrShareAllEarTags(List<Map<String, dynamic>> animals) async {
    final doc = pw.Document();
    final activeAnimals = animals.where((a) => a['status'] != 'Sold').toList();

    const int cols = 3;
    const int rowsPerPage = 5;
    const int perPage = cols * rowsPerPage;
    final int totalPages = activeAnimals.isEmpty ? 1 : (activeAnimals.length / perPage).ceil();

    for (int pageIdx = 0; pageIdx < totalPages; pageIdx++) {
      final start = pageIdx * perPage;
      final end = (start + perPage > activeAnimals.length) ? activeAnimals.length : start + perPage;
      final pageItems = activeAnimals.sublist(start, end);

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(20),
          build: (pw.Context ctx) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'FRIENDS MODERN DAIRY FARMING — CATTLE QR EAR-TAGS',
                      style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#1B4332')),
                    ),
                    pw.Text(
                      'Page ${pageIdx + 1} of $totalPages',
                      style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                    ),
                  ],
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Cut along borders and laminate in clear pouch before attaching to ear tag.',
                  style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey600),
                ),
                pw.SizedBox(height: 10),
                pw.Expanded(
                  child: pw.GridView(
                    crossAxisCount: cols,
                    childAspectRatio: 1.05,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    children: pageItems.map((animal) {
                      final tagId = animal['tag_id'].toString();
                      final name = animal['name'].toString();
                      final breed = animal['breed'].toString();
                      final category = animal['category'].toString();

                      return pw.Container(
                        padding: const pw.EdgeInsets.all(8),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(color: PdfColors.black, width: 1.2, style: pw.BorderStyle.dashed),
                          borderRadius: pw.BorderRadius.circular(6),
                        ),
                        child: pw.Column(
                          mainAxisAlignment: pw.MainAxisAlignment.center,
                          children: [
                            pw.BarcodeWidget(
                              barcode: pw.Barcode.qrCode(errorCorrectLevel: pw.BarcodeQRCorrectionLevel.high),
                              data: tagId,
                              width: 78,
                              height: 78,
                            ),
                            pw.SizedBox(height: 5),
                            pw.Text(
                              tagId,
                              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
                            ),
                            pw.Text(
                              '$name ($category)',
                              maxLines: 1,
                              style: const pw.TextStyle(fontSize: 8.5),
                            ),
                            pw.Text(
                              breed,
                              maxLines: 1,
                              style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
      name: 'Friends_Modern_Dairy_EarTag_QR_Sheet.pdf',
    );
  }
}
