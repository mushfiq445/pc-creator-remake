import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/app_transaction.dart';
import '../models/party.dart';

import 'package:permission_handler/permission_handler.dart';
import '../models/order_item.dart';
import '../models/customer_ledger.dart';
import '../utils/bd_time.dart';

class PdfService {
  // Receipt text is in English, but the business still deals in
  // Bangladeshi Taka, so the currency symbol stays '৳'.
  final _currency = NumberFormat.currency(symbol: '৳', decimalDigits: 2);

  // ---------------------------------------------------------------------
  // BENGALI TEXT SHAPING FIX (kept for dynamic product data)
  // ---------------------------------------------------------------------
  // All fixed receipt labels/headers are now English, but product name and
  // product code are free-text values entered by shop staff and may still
  // contain Bangla characters. The `pdf` package draws one glyph per code
  // point, strictly in string order - it has no HarfBuzz-style shaping
  // engine. Bengali vowel signs ে (e-kar) and ৈ (oi-kar) are typed/encoded
  // AFTER the consonant they belong to, but must be drawn BEFORE it. The
  // composite vowel signs ো (o-kar) and ৌ (ou-kar) are literally
  // "ে + a following mark" under the hood. Without reordering, the pdf
  // package renders that ে component as a disconnected mark. This function
  // reorders those vowel signs before the consonant cluster they attach
  // to, so any Bangla product names/codes still render correctly. It is a
  // no-op for plain English text.
  static const _eKar = '\u09C7';
  static const _oKar = '\u09CB'; // decomposes to eKar + aaKar
  static const _ouKar = '\u09CC'; // decomposes to eKar + auLengthMark
  static const _aaKar = '\u09BE';
  static const _auLengthMark = '\u09D7';
  static const _virama = '\u09CD'; // হসন্ত (hasant) - joins conjuncts

  String _shapeBengali(String input) {
    final expanded = input
        .replaceAll(_oKar, '$_eKar$_aaKar')
        .replaceAll(_ouKar, '$_eKar$_auLengthMark');

    final out = <String>[];
    for (final ch in expanded.split('')) {
      if (ch == _eKar && out.isNotEmpty) {
        var pos = out.length - 1;
        while (pos - 1 >= 0 && out[pos - 1] == _virama) {
          pos -= 2;
        }
        out.insert(pos < 0 ? 0 : pos, _eKar);
      } else {
        out.add(ch);
      }
    }
    return out.join();
  }

  /// Builds the receipt PDF bytes. Logo is loaded from
  /// assets/images/logo.png (bundle it in the project - see README).
  ///
  /// Receipt copy is all in English now, but the currency symbol '৳'
  /// (Bengali Taka sign) is NOT part of the pdf package's built-in
  /// Helvetica font, so it would render as an empty box if we relied on
  /// the default font. We still load Noto Sans Bengali from assets/fonts
  /// and apply it as the page theme font purely so that '৳' renders
  /// correctly; every other glyph on the page is plain ASCII English.
  Future<pw.Document> buildReceipt(OrderData order) async {
    final doc = pw.Document();

    Uint8List? logoBytes;
    try {
      final logoData = await rootBundle.load('assets/images/logo.png');
      logoBytes = logoData.buffer.asUint8List();
    } catch (_) {
      logoBytes = null; // logo optional - receipt still generates without it
    }

    pw.Font? bengaliRegular;
    pw.Font? bengaliBold;
    try {
      bengaliRegular = pw.Font.ttf(
        await rootBundle.load('assets/fonts/NotoSansBengali-Regular.ttf'),
      );
      bengaliBold = pw.Font.ttf(
        await rootBundle.load('assets/fonts/NotoSansBengali-Bold.ttf'),
      );
    } catch (_) {
      // Falls back to the default font if the Bengali .ttf files haven't
      // been added yet - the '৳' symbol will show as a box until they are.
      bengaliRegular = null;
      bengaliBold = null;
    }

    // Always print the Bangladesh wall-clock time on the receipt,
    // regardless of what timezone the phone itself is set to.
    final dateStr = BdTime.format(order.date);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(
          base: bengaliRegular,
          bold: bengaliBold,
        ),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // ---------- HEADER ----------
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'NAZAH',
                        style: pw.TextStyle(
                          fontSize: 26,
                          fontWeight: pw.FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      pw.Text('Handmade Jewelry',
                          style: const pw.TextStyle(
                              fontSize: 11, color: PdfColors.grey700)),
                    ],
                  ),
                  if (logoBytes != null)
                    pw.Container(
                      height: 60,
                      width: 60,
                      child: pw.Image(pw.MemoryImage(logoBytes)),
                    ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 1.2),
              pw.SizedBox(height: 12),

              // ---------- RECEIPT META ----------
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Receipt No: ${order.receiptNo}',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('Date: $dateStr'),
                ],
              ),
              pw.SizedBox(height: 16),

              // ---------- CUSTOMER INFO ----------
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Recipient',
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.grey800)),
                    pw.SizedBox(height: 4),
                    pw.Text('Name: ${order.customerName}'),
                    pw.Text('Address: ${order.customerAddress}'),
                    pw.Text('Phone: ${order.customerPhone}'),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // ---------- ITEMS TABLE ----------
              pw.Table(
                border:
                    pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2.2),
                  1: const pw.FlexColumnWidth(1.6),
                  2: const pw.FlexColumnWidth(1),
                  3: const pw.FlexColumnWidth(1.4),
                  4: const pw.FlexColumnWidth(1.6),
                },
                children: [
                  pw.TableRow(
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey200),
                    children: [
                      _cell('Product', bold: true),
                      _cell('Code', bold: true),
                      _cell('Qty', bold: true),
                      _cell('Price', bold: true),
                      _cell('Subtotal', bold: true),
                    ],
                  ),
                  ...order.items.map(
                    (item) => pw.TableRow(children: [
                      _cell(item.product.name),
                      _cell(item.product.code),
                      _cell(item.quantity.toString()),
                      _cell(_currency.format(item.product.price)),
                      _cell(_currency.format(item.subtotal)),
                    ]),
                  ),
                ],
              ),
              pw.SizedBox(height: 16),

              // ---------- FEE BREAKDOWN + TOTAL ----------
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Container(
                  width: 220,
                  padding: const pw.EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey100,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: [
                      _feeRow('Items Total', order.itemsSubtotal),
                      if (order.extraFee > 0)
                        _feeRow('Extra Fee', order.extraFee),
                      if (order.deliveryFee > 0)
                        _feeRow('Delivery Fee', order.deliveryFee),
                      pw.Divider(),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('Total',
                              style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold,
                                  fontSize: 13)),
                          pw.Text(_currency.format(order.total),
                              style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold,
                                  fontSize: 13)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              pw.Spacer(),
              pw.Divider(),
              pw.Center(
                child: pw.Text(
                  'Thank you for shopping with NAZAH!',
                  style: const pw.TextStyle(
                      fontSize: 10, color: PdfColors.grey600),
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc;
  }

  /// Builds a "Payment Statement" PDF for one customer ledger: current
  /// balance summary plus a full chronological breakdown of every due
  /// added / payment received, each row showing the running balance
  /// after that entry so a customer or staff member can audit the
  /// account at a glance. Uses the same Noto Sans Bengali fonts as the
  /// receipt so customer names and notes typed in Bangla render
  /// correctly, and BdTime so every date/time is shown in Bangladesh
  /// wall-clock time regardless of the device's own timezone.
  Future<pw.Document> generatePaymentStatementPdf(CustomerLedger ledger) async {
    final doc = pw.Document();

    Uint8List? logoBytes;
    try {
      final logoData = await rootBundle.load('assets/images/logo.png');
      logoBytes = logoData.buffer.asUint8List();
    } catch (_) {
      logoBytes = null;
    }

    pw.Font? bengaliRegular;
    pw.Font? bengaliBold;
    try {
      bengaliRegular = pw.Font.ttf(
        await rootBundle.load('assets/fonts/NotoSansBengali-Regular.ttf'),
      );
      bengaliBold = pw.Font.ttf(
        await rootBundle.load('assets/fonts/NotoSansBengali-Bold.ttf'),
      );
    } catch (_) {
      bengaliRegular = null;
      bengaliBold = null;
    }

    final generatedAtStr = BdTime.format(DateTime.now());
    final ordered = ledger.transactionsOldestFirst;

    // Pre-compute the running balance after each transaction, in
    // chronological order, so the table can show "balance so far" per
    // row without recomputing a fold for every single row.
    double running = 0;
    final rows = <({LedgerTransaction txn, double runningBalance})>[];
    for (final t in ordered) {
      running += t.isDueAdded ? t.amount : -t.amount;
      rows.add((txn: t, runningBalance: running));
    }
    final rowsNewestFirst = rows.reversed.toList();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(base: bengaliRegular, bold: bengaliBold),
        header: (context) {
          if (context.pageNumber > 1) return pw.SizedBox();
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('NAZAH',
                          style: pw.TextStyle(
                              fontSize: 26,
                              fontWeight: pw.FontWeight.bold,
                              letterSpacing: 2)),
                      pw.Text('Handmade Jewelry',
                          style: const pw.TextStyle(
                              fontSize: 11, color: PdfColors.grey700)),
                      pw.SizedBox(height: 6),
                      pw.Text('Payment Statement / বাকি খাতা বিবরণী',
                          style: pw.TextStyle(
                              fontSize: 13, fontWeight: pw.FontWeight.bold)),
                    ],
                  ),
                  if (logoBytes != null)
                    pw.Container(
                        height: 60,
                        width: 60,
                        child: pw.Image(pw.MemoryImage(logoBytes))),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 1.2),
              pw.SizedBox(height: 10),
              pw.Text('Generated: $generatedAtStr',
                  style: const pw.TextStyle(
                      fontSize: 9, color: PdfColors.grey600)),
              pw.SizedBox(height: 14),
            ],
          );
        },
        build: (context) => [
          // ---------- CUSTOMER SUMMARY CARD ----------
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                    _shapeBengali(ledger.customerName.isEmpty
                        ? 'Customer'
                        : ledger.customerName),
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold, fontSize: 14)),
                pw.SizedBox(height: 2),
                pw.Text('Phone: ${ledger.phone.isEmpty ? '-' : ledger.phone}',
                    style: const pw.TextStyle(fontSize: 10)),
                if (ledger.identifierCode.isNotEmpty)
                  pw.Text('Identifier: ${_shapeBengali(ledger.identifierCode)}',
                      style: const pw.TextStyle(fontSize: 10)),
                pw.SizedBox(height: 10),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _summaryBlock('Total Due', ledger.totalDue),
                    _summaryBlock('Total Paid', ledger.totalPaid),
                    _summaryBlock(
                      ledger.isSettled
                          ? 'Net Balance (Settled)'
                          : 'Net Balance (Outstanding)',
                      ledger.balanceRemaining,
                      highlight: !ledger.isSettled,
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // ---------- TRANSACTION TABLE ----------
          pw.Text('Transaction History',
              style:
                  pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
            columnWidths: {
              0: const pw.FlexColumnWidth(2.2),
              1: const pw.FlexColumnWidth(1.6),
              2: const pw.FlexColumnWidth(1.4),
              3: const pw.FlexColumnWidth(1.6),
              4: const pw.FlexColumnWidth(2.2),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                children: [
                  _cell('Date', bold: true),
                  _cell('Type', bold: true),
                  _cell('Amount', bold: true),
                  _cell('Balance', bold: true),
                  _cell('Note', bold: true),
                ],
              ),
              if (rowsNewestFirst.isEmpty)
                pw.TableRow(children: [
                  _cell('-'),
                  _cell('-'),
                  _cell('-'),
                  _cell('-'),
                  _cell('No transactions yet'),
                ]),
              ...rowsNewestFirst.map((r) => pw.TableRow(children: [
                    _cell(BdTime.format(r.txn.date, 'dd MMM yyyy, hh:mm a')),
                    _cell(r.txn.isDueAdded ? 'Due Added' : 'Payment Received'),
                    _cell(
                        '${r.txn.isDueAdded ? '+' : '-'}${_currency.format(r.txn.amount)}'),
                    _cell(_currency.format(r.runningBalance)),
                    _cell(r.txn.note.isEmpty ? '-' : r.txn.note),
                  ])),
            ],
          ),
          pw.SizedBox(height: 24),
          pw.Divider(),
          pw.Center(
            child: pw.Text(
              'Thank you for your business with NAZAH!',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
            ),
          ),
        ],
      ),
    );

    return doc;
  }

  pw.Widget _summaryBlock(String label, double value,
          {bool highlight = false}) =>
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label,
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
          pw.SizedBox(height: 2),
          pw.Text(
            _currency.format(value),
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: highlight ? PdfColors.red700 : PdfColors.black,
            ),
          ),
        ],
      );

  pw.Widget _feeRow(String label, double value) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label, style: const pw.TextStyle(fontSize: 10)),
            pw.Text(_currency.format(value),
                style: const pw.TextStyle(fontSize: 10)),
          ],
        ),
      );

  pw.Widget _cell(String text, {bool bold = false}) => pw.Padding(
        padding: const pw.EdgeInsets.all(6),
        child: pw.Text(
          _shapeBengali(text),
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      );

  /// Saves the PDF to the device's public Downloads/Nazah_Receipts folder
  /// on Android so it's visible in the user's file manager, not just the
  /// app's private sandbox. Requires storage permission on Android <= 12.
  Future<File> saveReceiptToDevice(pw.Document doc, String receiptNo) async {
    if (Platform.isAndroid) {
      final status = await Permission.storage.request();
      if (!status.isGranted) {
        // Fall through: on Android 13+, storage permission is not required
        // for writing to app-specific/media directories, so we still try.
      }
    }

    Directory targetDir;
    try {
      // Public Downloads folder - visible to the user outside the app.
      targetDir = Directory('/storage/emulated/0/Download/Nazah_Receipts');
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }
    } catch (_) {
      // Fallback to app-specific external storage if public path is blocked
      // by the OS (e.g. scoped storage restrictions on some devices).
      final fallback = await getExternalStorageDirectory();
      targetDir = Directory('${fallback!.path}/Nazah_Receipts');
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }
    }

    final file = File('${targetDir.path}/$receiptNo.pdf');
    await file.writeAsBytes(await doc.save());
    return file;
  }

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

}
