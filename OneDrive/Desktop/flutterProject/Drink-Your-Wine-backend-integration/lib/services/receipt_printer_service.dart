import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:intl/intl.dart';

import 'printer_service.dart';
import 'receipt_template_service.dart';

class ReceiptPrinterService {
  final PrinterService _printerService = PrinterService();
  final ReceiptTemplateService _templateService = ReceiptTemplateService.instance;

  Future<bool> printReceipt({
    required List<Map<String, dynamic>> cartItems,
    required String orderType,
    required String paymentMethod,
    required double total,
    String? orderNumber,
    String? referenceNumber,
    double? amountReceived,
    double? change,
  }) async {
    if (!_printerService.isConnected) {
      return false;
    }

    try {
      // Load the user's template
      await _templateService.loadTemplate();
      final template = _templateService.template;

      final profile = await CapabilityProfile.load();
      final generator = Generator(PaperSize.mm80, profile);
      List<int> bytes = [];

      // Header - using template settings
      bytes += generator.text(
        template.cafeName,
        styles: const PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size2,
          width: PosTextSize.size2,
        ),
      );
      bytes += generator.text(
        template.tagline,
        styles: const PosStyles(align: PosAlign.center),
      );
      bytes += generator.hr();

      // Date and Time - conditional based on template
      if (template.showDateTime) {
        final now = DateTime.now();
        final dateFormat = DateFormat('MMM dd, yyyy hh:mm a');
        bytes += generator.text(
          dateFormat.format(now),
          styles: const PosStyles(align: PosAlign.center),
        );
        bytes += generator.feed(1);
      }

      // Order Type - conditional based on template
      if (template.showOrderType) {
        bytes += generator.row([
          PosColumn(
            text: 'Order Type:',
            width: 6,
            styles: const PosStyles(bold: true),
          ),
          PosColumn(
            text: orderType,
            width: 6,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]);
      }

      // Order/Reference Number - conditional based on template
      if (template.showOrderNumber) {
        if (orderNumber != null && orderNumber.isNotEmpty) {
          bytes += generator.row([
            PosColumn(
              text: 'Order #:',
              width: 6,
              styles: const PosStyles(bold: true),
            ),
            PosColumn(
              text: orderNumber,
              width: 6,
              styles: const PosStyles(align: PosAlign.right),
            ),
          ]);
        }

        if (referenceNumber != null && referenceNumber.isNotEmpty) {
          bytes += generator.row([
            PosColumn(
              text: 'Ref #:',
              width: 6,
              styles: const PosStyles(bold: true),
            ),
            PosColumn(
              text: referenceNumber,
              width: 6,
              styles: const PosStyles(align: PosAlign.right),
            ),
          ]);
        }
      }

      bytes += generator.hr();

      // Items - conditional based on template
      if (template.showItemDetails) {
        bytes += generator.text(
          'ITEMS',
          styles: const PosStyles(bold: true, underline: true),
        );
        bytes += generator.feed(1);

        for (var item in cartItems) {
          final name = item['name'] ?? '';
          final size = item['size'] ?? '';
          final quantity = item['quantity'] ?? 1;
          final price = double.parse(item['price'] ?? '0');
          final itemTotal = price * quantity;

          // Item name with size
          String itemName = name;
          if (size.isNotEmpty) {
            itemName += ' ($size)';
          }

          bytes += generator.text(itemName);

          bytes += generator.row([
            PosColumn(
              text: '  ${quantity}x @ P${price.toStringAsFixed(2)}',
              width: 8,
            ),
            PosColumn(
              text: 'P${itemTotal.toStringAsFixed(2)}',
              width: 4,
              styles: const PosStyles(align: PosAlign.right),
            ),
          ]);
          bytes += generator.feed(1);
        }
      }

      bytes += generator.hr();

      // Totals
      bytes += generator.row([
        PosColumn(
          text: 'TOTAL:',
          width: 8,
          styles: const PosStyles(
            bold: true,
            height: PosTextSize.size2,
            width: PosTextSize.size2,
          ),
        ),
        PosColumn(
          text: 'P${total.toStringAsFixed(2)}',
          width: 4,
          styles: const PosStyles(
            align: PosAlign.right,
            bold: true,
            height: PosTextSize.size2,
            width: PosTextSize.size2,
          ),
        ),
      ]);

      bytes += generator.hr();

      // Payment Info - conditional based on template
      if (template.showPaymentMethod) {
        bytes += generator.text(
          'PAYMENT',
          styles: const PosStyles(bold: true, underline: true),
        );
        bytes += generator.feed(1);

        bytes += generator.row([
          PosColumn(
            text: 'Method:',
            width: 6,
            styles: const PosStyles(bold: true),
          ),
          PosColumn(
            text: paymentMethod,
            width: 6,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]);

        // Cash payment details - conditional based on template
        if (template.showChangeAmount && amountReceived != null && change != null) {
          bytes += generator.row([
            PosColumn(
              text: 'Amount Received:',
              width: 6,
            ),
            PosColumn(
              text: 'P${amountReceived.toStringAsFixed(2)}',
              width: 6,
              styles: const PosStyles(align: PosAlign.right),
            ),
          ]);

          bytes += generator.row([
            PosColumn(
              text: 'Change:',
              width: 6,
              styles: const PosStyles(bold: true),
            ),
            PosColumn(
              text: 'P${change.toStringAsFixed(2)}',
              width: 6,
              styles: const PosStyles(align: PosAlign.right, bold: true),
            ),
          ]);
        }

        bytes += generator.hr();
      }

      // Footer - using template footer lines
      for (var line in template.footerLines) {
        bytes += generator.text(
          line,
          styles: const PosStyles(align: PosAlign.center, bold: true),
        );
      }

      bytes += generator.feed(2);
      bytes += generator.cut();

      // Send to printer in chunks (max 512 bytes per write)
      const int chunkSize = 512;
      for (int i = 0; i < bytes.length; i += chunkSize) {
        final end =
            (i + chunkSize < bytes.length) ? i + chunkSize : bytes.length;
        final chunk = bytes.sublist(i, end);
        await _printerService.writeCharacteristic!
            .write(chunk, withoutResponse: false);
        // Small delay between chunks
        await Future.delayed(const Duration(milliseconds: 50));
      }
      return true;
    } catch (e) {
      print('Receipt print error: $e');
      return false;
    }
  }
}