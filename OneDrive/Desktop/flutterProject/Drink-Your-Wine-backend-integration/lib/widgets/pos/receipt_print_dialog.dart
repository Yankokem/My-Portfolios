import 'package:flutter/material.dart';
import '../../services/receipt_printer_service.dart';
import '../../services/printer_service.dart';

class ReceiptPrintDialog extends StatefulWidget {
  final List<Map<String, dynamic>> cartItems;
  final String orderType;
  final String paymentMethod;
  final double total;
  final String? orderNumber;
  final String? referenceNumber;
  final double? amountReceived;
  final double? change;

  const ReceiptPrintDialog({
    super.key,
    required this.cartItems,
    required this.orderType,
    required this.paymentMethod,
    required this.total,
    this.orderNumber,
    this.referenceNumber,
    this.amountReceived,
    this.change,
  });

  @override
  State<ReceiptPrintDialog> createState() => _ReceiptPrintDialogState();
}

class _ReceiptPrintDialogState extends State<ReceiptPrintDialog> {
  final ReceiptPrinterService _receiptPrinter = ReceiptPrinterService();
  final PrinterService _printerService = PrinterService();
  bool _isPrinting = false;
  bool _printSuccess = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Auto-print on dialog open if printer is connected
    if (_printerService.isConnected) {
      _printReceipt();
    }
  }

  Future<void> _printReceipt() async {
    setState(() {
      _isPrinting = true;
      _errorMessage = null;
      _printSuccess = false;
    });

    final success = await _receiptPrinter.printReceipt(
      cartItems: widget.cartItems,
      orderType: widget.orderType,
      paymentMethod: widget.paymentMethod,
      total: widget.total,
      orderNumber: widget.orderNumber,
      referenceNumber: widget.referenceNumber,
      amountReceived: widget.amountReceived,
      change: widget.change,
    );

    if (mounted) {
      setState(() {
        _isPrinting = false;
        _printSuccess = success;
        if (!success) {
          _errorMessage = 'Failed to print receipt';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        width: 500,
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: _isPrinting
                    ? Colors.blue.withOpacity(0.1)
                    : _printSuccess
                        ? Colors.green.withOpacity(0.1)
                        : Colors.red.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isPrinting
                    ? Icons.print
                    : _printSuccess
                        ? Icons.check_circle
                        : Icons.error_outline,
                size: 48,
                color: _isPrinting
                    ? Colors.blue
                    : _printSuccess
                        ? Colors.green
                        : Colors.red,
              ),
            ),
            const SizedBox(height: 24),

            // Title
            Text(
              _isPrinting
                  ? 'Printing Receipt...'
                  : _printSuccess
                      ? 'Receipt Printed!'
                      : 'Print Failed',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),

            // Message
            Text(
              _isPrinting
                  ? 'Please wait while we print your receipt'
                  : _printSuccess
                      ? 'Your receipt has been printed successfully'
                      : _errorMessage ?? 'Unable to print receipt',
              style: TextStyle(
                fontSize: 14,
                color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),

            if (_isPrinting) ...[
              const SizedBox(height: 24),
              const CircularProgressIndicator(),
            ],

            // Printer Status
            if (!_printerService.isConnected) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.orange.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber,
                      color: Colors.orange,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'No printer connected. Please connect a printer in Settings.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (_printerService.connectedDeviceName != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: Colors.green.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.bluetooth_connected,
                      size: 16,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _printerService.connectedDeviceName!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 32),

            // Actions
            Row(
              children: [
                if (!_isPrinting && !_printSuccess && _printerService.isConnected) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _printReceipt,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(_isPrinting ? 'Cancel' : 'Close'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}