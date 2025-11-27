import 'package:drink_your_wine_pos/services/supabase_service.dart';
import 'package:flutter/material.dart';

import '../../widgets/pos/payment_dialog.dart';

class CartPanel extends StatelessWidget {
  final List<Map<String, dynamic>> cartItems;
  final String paymentMethod;
  final String orderType;
  final Function(Map<String, dynamic>) onAddToCart;
  final Function(int) onRemoveFromCart;
  final VoidCallback onClearCart;
  final Function(String) onPaymentMethodChanged;
  final Function(String) onOrderTypeChanged;

  const CartPanel({
    super.key,
    required this.cartItems,
    required this.paymentMethod,
    required this.orderType,
    required this.onAddToCart,
    required this.onRemoveFromCart,
    required this.onClearCart,
    required this.onPaymentMethodChanged,
    required this.onOrderTypeChanged,
  });

  double get total {
    return cartItems.fold(0.0, (sum, item) {
      return sum + (double.parse(item['price']) * item['quantity']);
    });
  }

  bool get isDeliveryOrder {
    return orderType == 'Grab' || orderType == 'Foodpanda';
  }

  void _showPaymentDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PaymentDialog(
        total: total,
        paymentMethod: paymentMethod,
        orderType: orderType,
        onConfirm: (paymentData) async {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Processing order...'),
                duration: Duration(seconds: 1)),
          );

          try {
            final amountReceived =
                (paymentData['amount_received'] as num).toDouble();
            final refNumber = paymentData['reference_number'] as String?;

            await SupabaseService.instance.processOrder(
              paymentMethod: paymentMethod,
              totalAmount: total,
              amountReceived: amountReceived,
              change: amountReceived - total,
              cartItems: cartItems,
              paymentReference:
                  (paymentMethod == 'GCash' || paymentMethod == 'Maya')
                      ? refNumber
                      : null,
              thirdPartyOrderId:
                  (orderType == 'Grab' || orderType == 'Foodpanda')
                      ? refNumber
                      : null,
              orderSource: orderType,
              status: (orderType == 'Grab' || orderType == 'Foodpanda')
                  ? 'pending'
                  : 'completed',
            );

            onClearCart();

            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Order processed successfully!'),
                  backgroundColor: Colors.green,
                  behavior: SnackBarBehavior.floating,
                  duration: Duration(seconds: 3),
                ),
              );
            }
          } catch (e) {
            if (context.mounted) {
              String errorMessage =
                  e.toString().replaceAll('Exception:', '').trim();

              if (errorMessage.contains('unique_payment_reference')) {
                errorMessage =
                    'Error: This Payment Reference Number has already been used.';
              } else if (errorMessage.contains('unique_third_party_order_id')) {
                errorMessage =
                    'Error: This Order ID has already been processed.';
              }

              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Transaction Failed'),
                  content: Text(errorMessage),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    )
                  ],
                ),
              );
            }
          }
        },
        cartItems: cartItems,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDarkMode ? const Color(0xFF2D2D2D) : Colors.white;
    final backgroundColor =
        isDarkMode ? const Color(0xFF1E1E1E) : const Color(0xFFF5F5F5);

    return Container(
      width: 400,
      decoration: BoxDecoration(
        color: cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(-2, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          // Cart Items
          Expanded(
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Colors.grey.shade200,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Current Order',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (cartItems.isNotEmpty)
                        TextButton(
                          onPressed: onClearCart,
                          child: const Text('Clear All'),
                        ),
                    ],
                  ),
                ),

                // Cart Items List
                Expanded(
                  child: cartItems.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.shopping_cart_outlined,
                                size: 64,
                                color: Colors.grey.shade300,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No items added',
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(20),
                          itemCount: cartItems.length,
                          itemBuilder: (context, index) {
                            final item = cartItems[index];
                            return _CartItem(
                              name: item['name'],
                              price: item['price'],
                              quantity: item['quantity'],
                              size: item['size'],
                              onAdd: () => onAddToCart(item),
                              onRemove: () => onRemoveFromCart(index),
                              isDarkMode: isDarkMode,
                            );
                          },
                        ),
                ),
              ],
            ),
          ),

          // Checkout Section
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: backgroundColor,
              border: Border(
                top: BorderSide(
                  color: Colors.grey.shade200,
                ),
              ),
            ),
            child: Column(
              children: [
                // Total
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'P${total.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Order Type Dropdown
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: DropdownButton<String>(
                    value: orderType,
                    isExpanded: true,
                    underline: const SizedBox(),
                    items: ['Dine-in', 'Takeout', 'Grab', 'Foodpanda']
                        .map((String value) {
                      IconData icon;
                      switch (value) {
                        case 'Dine-in':
                          icon = Icons.restaurant;
                          break;
                        case 'Takeout':
                          icon = Icons.takeout_dining;
                          break;
                        case 'Grab':
                        case 'Foodpanda':
                          icon = Icons.delivery_dining;
                          break;
                        default:
                          icon = Icons.shopping_bag;
                      }
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Row(
                          children: [
                            Icon(icon, size: 20),
                            const SizedBox(width: 12),
                            Text(value),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (value) => onOrderTypeChanged(value!),
                  ),
                ),
                const SizedBox(height: 12),

                // Payment Method
                Opacity(
                  opacity: isDeliveryOrder ? 0.5 : 1.0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isDeliveryOrder ? Colors.grey.shade200 : cardColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: DropdownButton<String>(
                      value: isDeliveryOrder ? null : paymentMethod,
                      isExpanded: true,
                      underline: const SizedBox(),
                      hint: Text(
                        isDeliveryOrder
                            ? '$orderType (External)'
                            : 'Select Payment',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                        ),
                      ),
                      items: isDeliveryOrder
                          ? null
                          : ['Cash', 'GCash', 'Maya'].map((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Row(
                                  children: [
                                    Icon(
                                      value == 'Cash'
                                          ? Icons.money
                                          : Icons.credit_card,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(value),
                                  ],
                                ),
                              );
                            }).toList(),
                      onChanged: isDeliveryOrder
                          ? null
                          : (value) => onPaymentMethodChanged(value!),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Confirm Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: cartItems.isEmpty
                        ? null
                        : () => _showPaymentDialog(context),
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Confirm Order',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartItem extends StatelessWidget {
  final String name;
  final String price;
  final int quantity;
  final String? size;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  final bool isDarkMode;

  const _CartItem({
    required this.name,
    required this.price,
    required this.quantity,
    this.size,
    required this.onAdd,
    required this.onRemove,
    required this.isDarkMode,
  });

  @override
  Widget build(BuildContext context) {
    final itemTotal = double.parse(price) * quantity;
    final cardColor = isDarkMode ? const Color(0xFF2D2D2D) : Colors.white;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Name and Size
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (size != null)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: Theme.of(context).primaryColor.withOpacity(0.3),
                    ),
                  ),
                  child: Text(
                    size!,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          // Price and Quantity Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'P$price',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: onRemove,
                    icon: const Icon(Icons.remove_circle_outline),
                    iconSize: 20,
                    color: Colors.red,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      quantity.toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: onAdd,
                    icon: const Icon(Icons.add_circle_outline),
                    iconSize: 20,
                    color: Colors.green,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              Text(
                'P${itemTotal.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
