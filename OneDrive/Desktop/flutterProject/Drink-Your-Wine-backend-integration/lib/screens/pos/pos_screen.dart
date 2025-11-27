import 'package:flutter/material.dart';

import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';
import 'products_tab.dart';
import 'bundles_tab.dart';
import 'services_tab.dart';
import 'sales_log_tab.dart';
import 'cart_panel.dart';

class POSScreen extends StatefulWidget {
  const POSScreen({super.key});

  @override
  State<POSScreen> createState() => _POSScreenState();
}

class _POSScreenState extends State<POSScreen> {
  String selectedTab = 'Products';
  final List<Map<String, dynamic>> cartItems = [];
  String paymentMethod = 'Cash';
  String orderType = 'Dine-in';

  void addToCart(Map<String, dynamic> product) {
    setState(() {
      final existingIndex = cartItems.indexWhere(
        (item) => item['name'] == product['name'],
      );

      if (existingIndex >= 0) {
        cartItems[existingIndex]['quantity']++;
      } else {
        cartItems.add({
          ...product,
          'quantity': 1,
        });
      }
    });
  }

  void removeFromCart(int index) {
    setState(() {
      if (cartItems[index]['quantity'] > 1) {
        cartItems[index]['quantity']--;
      } else {
        cartItems.removeAt(index);
      }
    });
  }

  void clearCart() {
    setState(() {
      cartItems.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor =
        isDarkMode ? const Color(0xFF1E1E1E) : const Color(0xFFF5F5F5);

    return Scaffold(
      body: Row(
        children: [
          const CompactSideBar(currentRoute: '/pos'),
          Expanded(
            child: Column(
              children: [
                const PageHeader(title: 'Point of Sale'),
                Expanded(
                  child: Row(
                    children: [
                      // Left Section - Product Catalog
                      Expanded(
                        flex: selectedTab == 'Sales Log' ? 1 : 3,
                        child: Container(
                          color: backgroundColor,
                          child: Column(
                            children: [
                              // Tab Navigation
                              _buildTabNavigation(),
                              // Tab Content
                              Expanded(
                                child: _buildTabContent(),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Right Section - Cart (Hidden for Sales Log)
                      if (selectedTab != 'Sales Log')
                        CartPanel(
                          cartItems: cartItems,
                          paymentMethod: paymentMethod,
                          orderType: orderType,
                          onAddToCart: addToCart,
                          onRemoveFromCart: removeFromCart,
                          onClearCart: clearCart,
                          onPaymentMethodChanged: (value) {
                            setState(() {
                              paymentMethod = value;
                            });
                          },
                          onOrderTypeChanged: (value) {
                            setState(() {
                              orderType = value;
                              // Auto-set payment method for delivery
                              if (value == 'Grab' || value == 'Foodpanda') {
                                paymentMethod = value;
                              } else if (paymentMethod == 'Grab' ||
                                  paymentMethod == 'Foodpanda') {
                                // Reset to Cash if switching back from delivery
                                paymentMethod = 'Cash';
                              }
                            });
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabNavigation() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDarkMode ? const Color(0xFF2D2D2D) : Colors.white;

    return Container(
      padding: const EdgeInsets.all(24),
      color: cardColor,
      child: Row(
        children: [
          _TabButton(
            label: 'Products',
            isSelected: selectedTab == 'Products',
            onTap: () => setState(() => selectedTab = 'Products'),
          ),
          const SizedBox(width: 16),
          _TabButton(
            label: 'Bundles',
            isSelected: selectedTab == 'Bundles',
            onTap: () => setState(() => selectedTab = 'Bundles'),
          ),
          const SizedBox(width: 16),
          _TabButton(
            label: 'Services',
            isSelected: selectedTab == 'Services',
            onTap: () => setState(() => selectedTab = 'Services'),
          ),
          const SizedBox(width: 16),
          _TabButton(
            label: 'Sales Log',
            isSelected: selectedTab == 'Sales Log',
            onTap: () => setState(() => selectedTab = 'Sales Log'),
          ),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    switch (selectedTab) {
      case 'Products':
        return ProductsTab(onAddToCart: addToCart);
      case 'Bundles':
        return BundlesTab(onAddToCart: addToCart);
      case 'Services':
        return ServicesTab(onAddToCart: addToCart);
      case 'Sales Log':
        return const SalesLogTab();
      default:
        return ProductsTab(onAddToCart: addToCart);
    }
  }
}

class _TabButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected
                  ? Theme.of(context).primaryColor
                  : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected
                ? Theme.of(context).primaryColor
                : Colors.grey.shade600,
          ),
        ),
      ),
    );
  }
}
