import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/billing_models.dart';

class PdfService {
  final DateFormat _dateFormat = DateFormat.yMMMd();
  final NumberFormat _currencyFormat =
      NumberFormat.currency(symbol: 'Rs ', decimalDigits: 2);

  Future<Uint8List> buildPdf(Bill bill) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (_) => [
          _header(bill),
          pw.SizedBox(height: 12),
          _customerDetails(bill),
          pw.SizedBox(height: 12),
          _itemsTable(bill.items),
          pw.SizedBox(height: 12),
          _totalRow(bill),
        ],
      ),
    );
    return doc.save();
  }

  Future<void> downloadPdf(Bill bill) async {
    final bytes = await buildPdf(bill);
    await Printing.sharePdf(bytes: bytes, filename: 'bill_${bill.id}.pdf');
  }

  Future<void> printBill(Bill bill) async {
    await Printing.layoutPdf(
      onLayout: (_) => buildPdf(bill),
    );
  }

  Future<void> shareBill(Bill bill) async {
    final bytes = await buildPdf(bill);

    if (kIsWeb) {
      final message =
          'Service bill for ${bill.customer.name} - total ${_currencyFormat.format(bill.total)}';
      final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(message)}');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
      // Fallback to browser download if WhatsApp is unavailable.
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'bill_${bill.id}.pdf',
      );
      return;
    }

    await Share.shareXFiles(
      [
        XFile.fromData(
          bytes,
          mimeType: 'application/pdf',
          name: 'bill_${bill.id}.pdf',
        )
      ],
      text:
          'Service bill for ${bill.customer.name} - total ${_currencyFormat.format(bill.total)}',
    );
  }

  pw.Widget _header(Bill bill) {
    final logo = pw.Container(
      width: 42,
      height: 42,
      decoration: pw.BoxDecoration(
        shape: pw.BoxShape.circle,
        gradient: const pw.LinearGradient(
          colors: [
            PdfColor(0.15, 0.16, 0.18),
            PdfColor(0.28, 0.3, 0.33),
          ],
          begin: pw.Alignment.topLeft,
          end: pw.Alignment.bottomRight,
        ),
        boxShadow: [
          pw.BoxShadow(
            color: PdfColor(0, 0, 0, 0.3),
            blurRadius: 6,
            offset: const PdfPoint(2, 4),
          ),
        ],
        border: pw.Border.all(color: PdfColor(0, 0, 0, 0.35), width: 1),
      ),
      alignment: pw.Alignment.center,
      child: pw.Text(
        'R',
        style: pw.TextStyle(
          color: PdfColors.white,
          fontWeight: pw.FontWeight.bold,
          fontSize: 20,
          letterSpacing: 1.2,
        ),
      ),
    );

    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 8),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Row(
            children: [
              logo,
              pw.SizedBox(width: 12),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('RESET',
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 1.5,
                        color: PdfColors.black,
                      )),
                  pw.Text('Service Billing',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      )),
                  pw.Text('Invoice ID: ${bill.id}'),
                ],
              ),
            ],
          ),
          pw.Text(_dateFormat.format(bill.createdAt)),
        ],
      ),
    );
  }

  pw.Widget _customerDetails(Bill bill) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('Customer', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.Text(bill.customer.name),
        if (bill.customer.phone.isNotEmpty) pw.Text('Phone: ${bill.customer.phone}'),
        if (bill.customer.email.isNotEmpty) pw.Text('Email: ${bill.customer.email}'),
        if (bill.customer.address.isNotEmpty)
          pw.Text('Address: ${bill.customer.address}'),
        pw.Text('Device: ${bill.deviceType}'),
      ],
    );
  }

  pw.Widget _itemsTable(List<BillItem> items) {
    final headers = ['Description', 'Qty', 'Rate', 'Total'];
    final data = items
        .map((item) => [
              item.description,
              item.quantity.toString(),
              _currencyFormat.format(item.rate),
              _currencyFormat.format(item.total),
            ])
        .toList();

    return pw.Table.fromTextArray(
      headers: headers,
      data: data,
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
      border: pw.TableBorder.all(width: 0.5, color: PdfColors.grey300),
      cellAlignment: pw.Alignment.centerLeft,
      headerDecoration: pw.BoxDecoration(color: PdfColors.grey200),
    );
  }

  pw.Widget _totalRow(Bill bill) {
    return pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Container(
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey300),
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: pw.Row(
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            pw.Text('Grand Total: ',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Text(_currencyFormat.format(bill.total)),
          ],
        ),
      ),
    );
  }
}
