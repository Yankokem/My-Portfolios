import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Needed for TextInputFormatter
import 'receipt_print_dialog.dart';

class PaymentDialog extends StatefulWidget {
  final double total;
  final String paymentMethod;
  final String orderType;
  final List<Map<String, dynamic>> cartItems;
  final Function(Map<String, dynamic>) onConfirm;

  const PaymentDialog({
    super.key,
    required this.total,
    required this.paymentMethod,
    required this.orderType,
    required this.cartItems,
    required this.onConfirm,
  });

  @override
  State<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<PaymentDialog> {
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  double? amountReceived;
  bool showChange = false;
  bool isInsufficient = false;

  bool get isDeliveryOrder =>
      widget.orderType == 'Grab' || widget.orderType == 'Foodpanda';
  bool get isDigitalPayment =>
      widget.paymentMethod == 'GCash' || widget.paymentMethod == 'Maya';
  bool get isCashPayment => widget.paymentMethod == 'Cash';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
    if (isCashPayment && !isDeliveryOrder) {
      _inputController.addListener(_autoCalculateChange);
    }
  }

  @override
  void dispose() {
    _inputController.removeListener(_autoCalculateChange);
    _inputController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _autoCalculateChange() {
    final text = _inputController.text;
    if (text.isEmpty) {
      setState(() {
        amountReceived = null;
        showChange = false;
        isInsufficient = false;
      });
      return;
    }
    final amount = double.tryParse(text);
    if (amount == null) return;
    setState(() {
      amountReceived = amount;
      if (amount >= widget.total) {
        showChange = true;
        isInsufficient = false;
      } else {
        showChange = true;
        isInsufficient = true;
      }
    });
  }

  void _setExactAmount() {
    setState(() {
      _inputController.text = widget.total.toStringAsFixed(2);
      amountReceived = widget.total;
      showChange = true;
      isInsufficient = false;
    });
  }

  double get change {
    if (amountReceived == null) return 0;
    return amountReceived! - widget.total;
  }

  // --- VALIDATION LOGIC ---
  String? get _inputErrorText {
    final text = _inputController.text.trim();

    // 1. Digital Payment Validation (GCash/Maya)
    if (isDigitalPayment) {
      if (text.isEmpty) return null;
      if (text.length < 8) return 'Reference number too short (min 8)';
    }

    if (isDeliveryOrder) {
      if (text.isEmpty) return null;
      if (text.length < 5) return 'Order ID too short (min 5)';
      // Regex: Only letters, numbers, hyphens, underscores
      final validCharacters = RegExp(r'^[a-zA-Z0-9-_]+$');
      if (!validCharacters.hasMatch(text)) {
        return 'Invalid characters (use A-Z, 0-9, - or _)';
      }
    }

    // 3. Cash Validation
    if (isCashPayment && !isDeliveryOrder && isInsufficient) {
      return 'Insufficient amount';
    }

    return null;
  }

  bool get _canConfirm {
    final text = _inputController.text.trim();

    if (isDigitalPayment) {
      return text.length >= 8 && text.length <= 16;
    }

    if (isDeliveryOrder) {
      // Grab/Panda: Min 5 chars AND valid format
      final validCharacters = RegExp(r'^[a-zA-Z0-9-_]+$');
      return text.length >= 5 && validCharacters.hasMatch(text);
    }

    return showChange && !isInsufficient;
  }

  void _completeOrder() async {
    final inputText = _inputController.text.trim();
    final paymentData = {
      'amount_received': amountReceived ?? widget.total,
      'reference_number':
          (isDigitalPayment || isDeliveryOrder) ? inputText : null,
    };

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => ReceiptPrintDialog(
        cartItems: widget.cartItems,
        orderType: widget.orderType,
        paymentMethod: isDeliveryOrder
            ? '${widget.orderType} Delivery'
            : widget.paymentMethod,
        total: widget.total,
        orderNumber: isDeliveryOrder ? inputText : null,
        referenceNumber: isDigitalPayment ? inputText : null,
        amountReceived: amountReceived,
        change: (change > 0 && !isDeliveryOrder && !isDigitalPayment)
            ? change
            : null,
      ),
    );

    if (mounted) {
      widget.onConfirm(paymentData);
      Navigator.pop(context);
    }
  }

  // ... (Keep Colors, Labels, Hint getters, and _buildRightSection EXACTLY as they were) ...
  Color get _changeContainerColor => isInsufficient
      ? Colors.red.withOpacity(0.1)
      : Colors.green.withOpacity(0.1);
  Color get _changeBorderColor => isInsufficient
      ? Colors.red.withOpacity(0.3)
      : Colors.green.withOpacity(0.3);
  Color get _changeTextColor => isInsufficient ? Colors.red : Colors.green;

  String get _inputLabel {
    if (isDeliveryOrder) return 'Order Number';
    if (isDigitalPayment) return 'Reference Number';
    return 'Amount Received';
  }

  String get _inputHint {
    if (isDeliveryOrder) return 'Enter order number';
    if (isDigitalPayment) return 'Enter 8-16 digit reference no.';
    return 'Enter amount';
  }

  Widget _buildRightSection() {
    // ... (Keep your existing implementation of _buildRightSection) ...
    if (isDeliveryOrder) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.blue.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.blue.withOpacity(0.3), width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delivery_dining, size: 64, color: Colors.blue.shade700),
            const SizedBox(height: 16),
            Text('DELIVERY ORDER',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.blue.shade700,
                    letterSpacing: 1.5)),
            const SizedBox(height: 8),
            Text('Payment handled by ${widget.orderType}',
                style: TextStyle(fontSize: 14, color: Colors.blue.shade600),
                textAlign: TextAlign.center),
          ],
        ),
      );
    }
    if (isDigitalPayment) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.purple.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.purple.withOpacity(0.3), width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.account_balance_wallet,
                size: 64, color: Colors.purple.shade700),
            const SizedBox(height: 16),
            Text(widget.paymentMethod.toUpperCase(),
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.purple.shade700,
                    letterSpacing: 1.5)),
            const SizedBox(height: 8),
            Text('Digital Payment',
                style: TextStyle(fontSize: 14, color: Colors.purple.shade600),
                textAlign: TextAlign.center),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _changeContainerColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _changeBorderColor, width: 2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(isInsufficient ? 'INSUFFICIENT' : 'CHANGE',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _changeTextColor,
                  letterSpacing: 1.5)),
          const SizedBox(height: 8),
          Text(
              isInsufficient
                  ? '-P${(widget.total - amountReceived!).toStringAsFixed(2)}'
                  : 'P${change.toStringAsFixed(2)}',
              style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: _changeTextColor)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 800,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header (Keep existing header code)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Payment',
                    style:
                        TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close)),
              ],
            ),
            const SizedBox(height: 16),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      children: [
                        // Total Amount Box (Keep existing)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color:
                                Theme.of(context).primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Total Amount:',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600)),
                              Text('P${widget.total.toStringAsFixed(2)}',
                                  style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context).primaryColor)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // --- INPUT FIELD (UPDATED) ---
                        TextField(
                          controller: _inputController,
                          focusNode: _focusNode,
                          onChanged: (_) => setState(() {}),
                          keyboardType: isDigitalPayment
                              ? TextInputType.number
                              : (isDeliveryOrder
                                  ? TextInputType.text
                                  : TextInputType.number),
                          inputFormatters: isDigitalPayment
                              ? [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(16)
                                ]
                              : isDeliveryOrder
                                  ? [
                                      // Allow Upper/Lower case, numbers, hyphen, underscore
                                      FilteringTextInputFormatter.allow(
                                          RegExp(r'[a-zA-Z0-9-_]')),
                                      LengthLimitingTextInputFormatter(
                                          30) // Safe max length
                                    ]
                                  : [],
                          decoration: InputDecoration(
                            labelText: _inputLabel,
                            hintText: _inputHint,
                            hintStyle: TextStyle(
                              color: isDarkMode
                                  ? Colors.grey.shade600
                                  : Colors.grey.shade400,
                              fontSize: 16, // Slightly smaller than input text
                              fontWeight:
                                  FontWeight.normal, // Ensures it is not bold
                            ),
                            prefixText: (isCashPayment && !isDeliveryOrder)
                                ? 'P '
                                : null,
                            prefixIcon: Icon(
                              isDeliveryOrder
                                  ? Icons.confirmation_number
                                  : isDigitalPayment
                                      ? Icons.receipt_long
                                      : Icons.money,
                            ),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8)),
                            filled: true,
                            fillColor: isDarkMode
                                ? Colors.grey.shade800
                                : Colors.grey.shade50,

                            // RESTRICTION 3: Error Message
                            errorText: _inputErrorText,
                          ),
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),

                        if (isCashPayment && !isDeliveryOrder) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _setExactAmount,
                              icon: const Icon(Icons.check_circle_outline),
                              label: const Text('Exact Amount'),
                              style: OutlinedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12)),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 32),
                  Expanded(
                    flex: 2,
                    child: _buildRightSection(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    // RESTRICTION 4: Button disabled if validation fails
                    onPressed: !_canConfirm ? null : _completeOrder,
                    style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: const Text('Complete Order'),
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
