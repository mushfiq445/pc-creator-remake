import os

with open('/tmp/original_pdf_service.dart', 'r') as f:
    orig = f.read()

with open('/app/lib/services/pdf_service.dart', 'r') as f:
    new_pdf = f.read()

# Extract just the generateInvoice and _saveDocument methods from our new file
# and put them into the original pdf_service.dart class.

# Simple hack: find the last closing brace of the original class and insert our new methods there.
lines = orig.split('\n')
for i in range(len(lines)-1, -1, -1):
    if lines[i].strip() == '}':
        lines.insert(i, """
  static Future<File> generateInvoice({
    required AppTransaction transaction,
    required Party party,
  }) async {
    final pdf = pw.Document();

    // Load fonts (Bengali support)
    final fontData = await rootBundle.load('assets/fonts/NotoSansBengali-Regular.ttf');
    final ttf = pw.Font.ttf(fontData);

    final boldFontData = await rootBundle.load('assets/fonts/NotoSansBengali-Bold.ttf');
    final ttfBold = pw.Font.ttf(boldFontData);

    // Load logo
    final logoImage = pw.MemoryImage(
      (await rootBundle.load('assets/images/logo.png')).buffer.asUint8List(),
    );

    // Transaction Details
    String typeLabel = transaction.type;
    if(transaction.type == 'sale') typeLabel = 'বিক্রি (Sale)';
    else if(transaction.type == 'purchase') typeLabel = 'ক্রয় (Purchase)';
    else if(transaction.type == 'payment_in') typeLabel = 'পেমেন্ট ইন (Receipt)';
    else if(transaction.type == 'payment_out') typeLabel = 'পেমেন্ট আউট (Payment)';

    String formattedDate = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(transaction.date));
    String invoiceNumber = 'INV-${transaction.id.substring(0, 8).toUpperCase()}';

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Image(logoImage, width: 100, height: 100),
                      pw.SizedBox(height: 8),
                      pw.Text('NAZAH', style: pw.TextStyle(font: ttfBold, fontSize: 24, color: PdfColor.fromHex('#50C878'))),
                      pw.Text('Handmade Jewelry', style: pw.TextStyle(font: ttf, fontSize: 12, color: PdfColors.grey700)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('INVOICE', style: pw.TextStyle(font: ttfBold, fontSize: 28, color: PdfColors.black)),
                      pw.Text('# $invoiceNumber', style: pw.TextStyle(font: ttf, fontSize: 12)),
                      pw.SizedBox(height: 8),
                      pw.Text('তারিখ: $formattedDate', style: pw.TextStyle(font: ttf, fontSize: 12)),
                    ],
                  ),
                ],
              ),

              pw.SizedBox(height: 40),

              // Party Details
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F5F5F5'),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('প্রাপক:', style: pw.TextStyle(font: ttf, fontSize: 12, color: PdfColors.grey700)),
                        pw.Text(party.name, style: pw.TextStyle(font: ttfBold, fontSize: 16)),
                        pw.Text(party.phone, style: pw.TextStyle(font: ttf, fontSize: 12)),
                        if (party.address.isNotEmpty)
                           pw.Text(party.address, style: pw.TextStyle(font: ttf, fontSize: 12)),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text('বর্তমান ব্যালেন্স:', style: pw.TextStyle(font: ttf, fontSize: 12, color: PdfColors.grey700)),
                        pw.Text('BDT ${party.balance.abs().toStringAsFixed(2)}', style: pw.TextStyle(font: ttfBold, fontSize: 16, color: party.balance >= 0 ? PdfColor.fromHex('#50C878') : PdfColors.red)),
                        pw.Text(party.balance >= 0 ? '(পাবো)' : '(দিবো)', style: pw.TextStyle(font: ttf, fontSize: 10)),
                      ],
                    ),
                  ],
                )
              ),

              pw.SizedBox(height: 32),

              // Transaction details table
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: PdfColor.fromHex('#50C878')),
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('বিবরণ (Description)', style: pw.TextStyle(font: ttfBold, color: PdfColors.white))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('ধরন (Type)', style: pw.TextStyle(font: ttfBold, color: PdfColors.white))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('পরিমাণ (Amount)', textAlign: pw.TextAlign.right, style: pw.TextStyle(font: ttfBold, color: PdfColors.white))),
                    ]
                  ),
                  pw.TableRow(
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(transaction.note.isNotEmpty ? transaction.note : 'N/A', style: pw.TextStyle(font: ttf))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(typeLabel, style: pw.TextStyle(font: ttf))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('BDT ${transaction.amount.toStringAsFixed(2)}', textAlign: pw.TextAlign.right, style: pw.TextStyle(font: ttf))),
                    ]
                  )
                ]
              ),

              pw.SizedBox(height: 16),

              // Total
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                   pw.Text('সর্বমোট (Total): ', style: pw.TextStyle(font: ttfBold, fontSize: 16)),
                   pw.Text('BDT ${transaction.amount.toStringAsFixed(2)}', style: pw.TextStyle(font: ttfBold, fontSize: 18, color: PdfColor.fromHex('#50C878'))),
                ]
              ),

              pw.Spacer(),

              // Footer
              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 8),
              pw.Center(
                 child: pw.Text('NAZAH এর সাথে থাকার জন্য ধন্যবাদ!', style: pw.TextStyle(font: ttf, color: PdfColors.grey700))
              )
            ],
          );
        },
      ),
    );

    return saveDocument2(name: 'invoice_$invoiceNumber.pdf', pdf: pdf);
  }

  static Future<File> saveDocument2({
    required String name,
    required pw.Document pdf,
  }) async {
    final bytes = await pdf.save();

    Directory? directory;
    if (Platform.isAndroid) {
      // Try to save to public downloads directory on Android
      directory = Directory('/storage/emulated/0/Download');
      if (!await directory.exists()) {
        directory = await getExternalStorageDirectory();
      }
    } else {
      directory = await getApplicationDocumentsDirectory();
    }

    // Ensure a specific folder for our app
    final appDir = Directory('${directory!.path}/Nazah_Receipts');
    if (!await appDir.exists()) {
      await appDir.create(recursive: true);
    }

    final file = File('${appDir.path}/$name');
    await file.writeAsBytes(bytes);

    return file;
  }
""")
        break
orig = '\n'.join(lines)

# we need to make sure we import AppTransaction and Party
import_statements = """
import '../models/app_transaction.dart';
import '../models/party.dart';
"""
if "import '../models/app_transaction.dart';" not in orig:
    orig = orig.replace("import 'package:pdf/widgets.dart' as pw;", "import 'package:pdf/widgets.dart' as pw;" + import_statements)

with open('/app/lib/services/pdf_service.dart', 'w') as f:
    f.write(orig)
