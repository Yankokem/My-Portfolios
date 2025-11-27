import 'package:flutter/material.dart';

import '../../services/supabase_service.dart';
import '../../widgets/pos/product_card.dart';
import '../../widgets/pos/size_selection_dialog.dart';

class ProductsTab extends StatefulWidget {
  final Function(Map<String, dynamic>) onAddToCart;

  const ProductsTab({super.key, required this.onAddToCart});

  @override
  State<ProductsTab> createState() => _ProductsTabState();
}

class _ProductsTabState extends State<ProductsTab> {
  String selectedCategory = 'All';
  String searchQuery = '';
  String sortBy = 'Name';

  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _realProducts = [];
  List<String> _categories = ['All'];

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  Future<void> _fetchProducts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await SupabaseService.instance.getProducts();
      final cats = <String>{'All'};
      for (var p in data) {
        if (p['product_categories'] != null) {
          cats.add(p['product_categories']['category_name']);
        }
      }

      if (mounted) {
        setState(() {
          _realProducts = data;
          _categories = cats.toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error loading products: $e';
          _isLoading = false;
        });
      }
    }
  }

  bool _isVariantAvailable(Map<String, dynamic> variant) {
    final recipe = (variant['product_inventory'] as List?) ?? [];
    if (recipe.isEmpty) return true;

    for (var ingredient in recipe) {
      final required = (ingredient['quantity_required'] as num).toDouble();
      final stock = (ingredient['inventory']?['quantity_in_stock'] as num? ?? 0)
          .toDouble();

      if (stock < required) return false;
    }
    return true;
  }

  List<Map<String, dynamic>> get filteredProducts {
    var filtered = _realProducts.where((product) {
      if (product['is_bundle'] == true) return false;

      final category =
          product['product_categories']?['category_name'] ?? 'Uncategorized';
      final matchesCategory =
          selectedCategory == 'All' || category == selectedCategory;

      final name = (product['product_name'] as String? ?? '').toLowerCase();
      final matchesSearch = name.contains(searchQuery.toLowerCase());

      return matchesCategory && matchesSearch;
    }).toList();

    if (sortBy == 'Name') {
      filtered.sort((a, b) =>
          (a['product_name'] ?? '').compareTo(b['product_name'] ?? ''));
    } else if (sortBy == 'Price') {
      filtered.sort((a, b) {
        final priceA = _getLowestPrice(a);
        final priceB = _getLowestPrice(b);
        return priceA.compareTo(priceB);
      });
    }

    return filtered;
  }

  double _getLowestPrice(Map<String, dynamic> product) {
    final variants = (product['product_variants'] as List?) ?? [];
    if (variants.isEmpty) return 0.0;
    double minPrice = double.infinity;
    for (var v in variants) {
      final p = (v['price'] as num).toDouble();
      if (p < minPrice) minPrice = p;
    }
    return minPrice;
  }

  void _handleProductTap(Map<String, dynamic> product) {
    final variants = (product['product_variants'] as List?) ?? [];

    if (variants.isEmpty) return;

    if (variants.length == 1) {
      final v = variants.first;
      if (!_isVariantAvailable(v)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Item is out of stock!'),
              backgroundColor: Colors.red),
        );
        return;
      }
      _addToCartWithVariant(product, v);
    } else {
      final availableSizes =
          variants.map((v) => v['variant_name'].toString()).toList();

      showDialog(
        context: context,
        builder: (context) => SizeSelectionDialog(
          productName: product['product_name'],
          availableSizes: availableSizes,
          onSizeSelected: (selectedSizeName) {
            final selectedVariant = variants.firstWhere(
              (v) => v['variant_name'] == selectedSizeName,
            );

            if (!_isVariantAvailable(selectedVariant)) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text('$selectedSizeName is out of stock!'),
                    backgroundColor: Colors.red),
              );
              return;
            }

            _addToCartWithVariant(product, selectedVariant);
          },
        ),
      );
    }
  }

  void _addToCartWithVariant(
      Map<String, dynamic> product, Map<String, dynamic> variant) {
    final cartItem = {
      'variant_id': variant['variant_id'],
      'name': product['product_name'],
      'price': (variant['price'] as num).toString(),
      'size': variant['variant_name'] == 'Standard'
          ? null
          : variant['variant_name'],
      'is_bundle': false,
    };
    widget.onAddToCart(cartItem);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_errorMessage != null) return Center(child: Text(_errorMessage!));

    return Column(
      children: [
        // Controls
        Container(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search products...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                  ),
                  onChanged: (value) => setState(() => searchQuery = value),
                ),
              ),
              const SizedBox(width: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8)),
                child: DropdownButton<String>(
                  value: sortBy,
                  underline: const SizedBox(),
                  items: ['Name', 'Price']
                      .map((v) => DropdownMenuItem(
                          value: v, child: Text('Sort by: $v')))
                      .toList(),
                  onChanged: (val) => setState(() => sortBy = val!),
                ),
              ),
            ],
          ),
        ),

        // Categories
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _categories.map((cat) {
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: _CategoryButton(
                    label: cat,
                    isSelected: selectedCategory == cat,
                    onTap: () => setState(() => selectedCategory = cat),
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        const SizedBox(height: 24),

        // Grid
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 2.2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: filteredProducts.length,
            itemBuilder: (context, index) {
              final product = filteredProducts[index];
              final price = _getLowestPrice(product);
              final category =
                  product['product_categories']?['category_name'] ?? 'General';

              final variants = (product['product_variants'] as List?) ?? [];
              bool isAnyVariantAvailable = false;
              for (var v in variants) {
                if (_isVariantAvailable(v)) {
                  isAnyVariantAvailable = true;
                  break;
                }
              }

              return ProductCard(
                name: product['product_name'],
                price: price.toStringAsFixed(2),
                status: product['status'] ?? 'active',
                category: category,
                isStockAvailable: isAnyVariantAvailable,
                onTap: () => _handleProductTap(product),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CategoryButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor:
            isSelected ? Theme.of(context).primaryColor : Colors.white,
        foregroundColor: isSelected ? Colors.white : Colors.black87,
        elevation: isSelected ? 2 : 0,
        side: BorderSide(
          color: isSelected
              ? Theme.of(context).primaryColor
              : Colors.grey.shade300,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
    );
  }
}
