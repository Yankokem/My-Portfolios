import 'package:flutter/material.dart';

import '../../services/supabase_service.dart';
import '../../widgets/pos/bundle_card.dart';

class BundlesTab extends StatefulWidget {
  final Function(Map<String, dynamic>) onAddToCart;

  const BundlesTab({super.key, required this.onAddToCart});

  @override
  State<BundlesTab> createState() => _BundlesTabState();
}

class _BundlesTabState extends State<BundlesTab> {
  String searchQuery = '';
  String sortBy = 'Name';

  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _realBundles = [];

  @override
  void initState() {
    super.initState();
    _fetchBundles();
  }

  Future<void> _fetchBundles() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final allProducts = await SupabaseService.instance.getProducts();
      final bundles = allProducts.where((p) => p['is_bundle'] == true).toList();

      if (mounted) {
        setState(() {
          _realBundles = bundles;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error loading bundles: $e';
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> get filteredBundles {
    var filtered = _realBundles.where((bundle) {
      final name = (bundle['product_name'] as String? ?? '').toLowerCase();
      return name.contains(searchQuery.toLowerCase());
    }).toList();

    if (sortBy == 'Name') {
      filtered.sort((a, b) =>
          (a['product_name'] ?? '').compareTo(b['product_name'] ?? ''));
    } else if (sortBy == 'Price') {
      filtered.sort((a, b) {
        final priceA = _getBundlePrice(a);
        final priceB = _getBundlePrice(b);
        return priceA.compareTo(priceB);
      });
    }

    return filtered;
  }

  double _getBundlePrice(Map<String, dynamic> bundle) {
    final variants = (bundle['product_variants'] as List?) ?? [];
    if (variants.isEmpty) return 0.0;
    return (variants.first['price'] as num).toDouble();
  }

  void _handleBundleTap(Map<String, dynamic> bundle) {
    final variants = (bundle['product_variants'] as List?) ?? [];

    if (variants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Error: This bundle has no price set.')));
      return;
    }

    final parentVariant = variants.first;

    final cartItem = {
      'variant_id': parentVariant['variant_id'],
      'name': bundle['product_name'],
      'price': (parentVariant['price'] as num).toString(),
      'size': null,
      'is_bundle': true,
    };

    widget.onAddToCart(cartItem);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 16),
            Text(_errorMessage!),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _fetchBundles, child: const Text('Retry'))
          ],
        ),
      );
    }

    return Column(
      children: [
        // Search & Sort Controls
        Container(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search bundles...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  onChanged: (value) => setState(() => searchQuery = value),
                ),
              ),
              const SizedBox(width: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButton<String>(
                  value: sortBy,
                  underline: const SizedBox(),
                  items: ['Name', 'Price'].map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text('Sort by: $value'),
                    );
                  }).toList(),
                  onChanged: (value) => setState(() => sortBy = value!),
                ),
              ),
            ],
          ),
        ),

        // Bundles Grid
        Expanded(
          child: filteredBundles.isEmpty
              ? const Center(child: Text('No bundles found.'))
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 1.8,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: filteredBundles.length,
                  itemBuilder: (context, index) {
                    final bundle = filteredBundles[index];
                    final price = _getBundlePrice(bundle);

                    return BundleCard(
                      name: bundle['product_name'],
                      price: price.toStringAsFixed(2),
                      status: bundle['status'] ?? 'active',
                      items: const [],
                      onTap: () => _handleBundleTap(bundle),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
