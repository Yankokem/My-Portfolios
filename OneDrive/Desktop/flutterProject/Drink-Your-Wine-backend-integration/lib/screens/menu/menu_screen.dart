import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../widgets/compact_side_bar.dart';
import '../../widgets/menu/bundle_card.dart';
import '../../widgets/menu/item_card.dart';
import '../../widgets/page_header.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  String selectedTab = 'Items';
  String _itemSearchQuery = '';
  String _bundleSearchQuery = '';
  String _itemFilter = 'All';

  bool _isLoading = true;
  String? _errorMessage;

  // This list now contains EVERYTHING (Items + Bundles)
  List<Map<String, dynamic>> _allProducts = [];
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

      // Extract unique categories for the filter dropdown
      final cats = <String>{'All'};
      for (var p in data) {
        if (p['product_categories'] != null) {
          cats.add(p['product_categories']['category_name']);
        }
      }

      if (mounted) {
        setState(() {
          _allProducts = data;
          _categories = cats.toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error loading menu: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _deleteProduct(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Item'),
        content: const Text(
            'Are you sure you want to delete this product?\nThis will remove all its sizes and recipes.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await SupabaseService.instance.deleteProduct(id);
      _fetchProducts(); // Refresh
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Product deleted successfully'),
              backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed to delete: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  // --- Filter Logic ---

  // 1. Filter for Standard Items (is_bundle is false or null)
  List<Map<String, dynamic>> get _filteredItems {
    return _allProducts.where((item) {
      // Exclude Bundles
      if (item['is_bundle'] == true) return false;

      final name = (item['product_name'] as String? ?? '').toLowerCase();
      final searchMatch = name.contains(_itemSearchQuery.toLowerCase());

      final category =
          item['product_categories']?['category_name'] as String? ??
              'Uncategorized';
      final filterMatch = _itemFilter == 'All' || category == _itemFilter;

      return searchMatch && filterMatch;
    }).toList();
  }

  // 2. Filter for Bundles (is_bundle is true)
  List<Map<String, dynamic>> get _filteredBundles {
    return _allProducts.where((item) {
      // Must be a Bundle
      if (item['is_bundle'] != true) return false;

      final name = (item['product_name'] as String? ?? '').toLowerCase();
      return name.contains(_bundleSearchQuery.toLowerCase());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          const CompactSideBar(currentRoute: '/menu'),
          Expanded(
            child: Column(
              children: [
                PageHeader(
                  title: 'Menu Management',
                  actions: [
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pushNamed(context, '/menu/categories')
                            .then((_) => _fetchProducts());
                      },
                      icon: const Icon(Icons.category, size: 18),
                      label: const Text('Category Settings'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: Container(
                    color: const Color(0xFFF5F5F5),
                    child: Column(
                      children: [
                        // Controls
                        Container(
                          padding: const EdgeInsets.all(24),
                          color: Colors.white,
                          child: Column(
                            children: [
                              // Tab Switcher
                              Row(
                                children: [
                                  _TabButton(
                                    label: 'Items',
                                    isSelected: selectedTab == 'Items',
                                    onTap: () =>
                                        setState(() => selectedTab = 'Items'),
                                  ),
                                  const SizedBox(width: 16),
                                  _TabButton(
                                    label: 'Bundles',
                                    isSelected: selectedTab == 'Bundles',
                                    onTap: () =>
                                        setState(() => selectedTab = 'Bundles'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),

                              // ITEMS CONTROL BAR
                              if (selectedTab == 'Items')
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        onChanged: (value) => setState(
                                            () => _itemSearchQuery = value),
                                        decoration: InputDecoration(
                                          hintText: 'Search items...',
                                          prefixIcon: const Icon(Icons.search),
                                          filled: true,
                                          fillColor: const Color(0xFFF5F5F5),
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            borderSide: BorderSide.none,
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 16, vertical: 12),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF5F5F5),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: DropdownButton<String>(
                                        value: _categories.contains(_itemFilter)
                                            ? _itemFilter
                                            : 'All',
                                        underline: const SizedBox(),
                                        items: _categories.map((String value) {
                                          return DropdownMenuItem<String>(
                                            value: value,
                                            child: Text('Filter: $value'),
                                          );
                                        }).toList(),
                                        onChanged: (value) => setState(
                                            () => _itemFilter = value!),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    ElevatedButton.icon(
                                      onPressed: () async {
                                        final result =
                                            await Navigator.pushNamed(
                                                context, '/menu/item/add');
                                        if (result == true) _fetchProducts();
                                      },
                                      icon: const Icon(Icons.add),
                                      label: const Text('Add Item'),
                                      style: ElevatedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 24, vertical: 16),
                                      ),
                                    ),
                                  ],
                                ),

                              // BUNDLES CONTROL BAR
                              if (selectedTab == 'Bundles')
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        onChanged: (value) => setState(
                                            () => _bundleSearchQuery = value),
                                        decoration: InputDecoration(
                                          hintText: 'Search bundles...',
                                          prefixIcon: const Icon(Icons.search),
                                          filled: true,
                                          fillColor: const Color(0xFFF5F5F5),
                                          border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              borderSide: BorderSide.none),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 16, vertical: 12),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    // --- UPDATED ADD BUNDLE BUTTON ---
                                    ElevatedButton.icon(
                                      onPressed: () async {
                                        final result =
                                            await Navigator.pushNamed(
                                                context, '/menu/bundle/add');
                                        if (result == true) {
                                          _fetchProducts(); // Refresh list if bundle was added
                                        }
                                      },
                                      icon: const Icon(Icons.add),
                                      label: const Text('Add Bundle'),
                                      style: ElevatedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 24, vertical: 16)),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                        Expanded(child: _buildTabContent()),
                      ],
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

  Widget _buildTabContent() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 64),
            const SizedBox(height: 16),
            Text(_errorMessage!, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            ElevatedButton(
                onPressed: _fetchProducts, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (selectedTab == 'Items') {
      return _buildItemsGrid();
    } else {
      return _buildBundlesGrid();
    }
  }

  Widget _buildItemsGrid() {
    if (_filteredItems.isEmpty) {
      return const Center(
          child: Text('No products found.',
              style: TextStyle(color: Colors.grey, fontSize: 16)));
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const double spacing = 20;
          final availableHeight = constraints.maxHeight;
          final cardHeight = availableHeight;
          final cardWidth = cardHeight * 0.70;
          int crossAxisCount =
              ((constraints.maxWidth + spacing) / (cardWidth + spacing))
                  .floor()
                  .clamp(1, 8);
          final actualCardWidth =
              (constraints.maxWidth - (spacing * (crossAxisCount - 1))) /
                  crossAxisCount;

          return GridView.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
              childAspectRatio: actualCardWidth / cardHeight,
            ),
            itemCount: _filteredItems.length,
            itemBuilder: (context, index) {
              final product = _filteredItems[index];

              // --- MAP DATA FOR CARD ---
              final variants = (product['product_variants'] as List)
                  .cast<Map<String, dynamic>>();

              // Calculate Price (lowest)
              double price = 0;
              if (variants.isNotEmpty) {
                final prices = variants
                    .map((v) => (v['price'] as num).toDouble())
                    .toList();
                prices.sort();
                price = prices.first;
              }

              // Get Sizes
              final sizes =
                  variants.map((v) => v['variant_name'] as String).toList();

              // Map to Card Format
              final itemData = {
                'id': product['product_id'],
                'name': product['product_name'],
                'price': price,
                'description': product['description'] ?? '',
                'image': 'https://via.placeholder.com/150', // Placeholder
                'container': sizes.join(', '),
                'isAvailable': product['status'] == 'active',
                'sizes': sizes,
              };

              return ItemCard(
                itemData: itemData,
                onEdit: () {
                  // TODO: Implement Edit
                },
                onDelete: () => _deleteProduct(product['product_id']),
                onTap: () async {
                  final result = await Navigator.pushNamed(
                      context, '/menu/item/view',
                      arguments: product);
                  if (result == true) {
                    _fetchProducts();
                  }
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildBundlesGrid() {
    if (_filteredBundles.isEmpty) {
      return const Center(
          child: Text('No bundles found.',
              style: TextStyle(color: Colors.grey, fontSize: 16)));
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const double spacing = 20;
          final availableHeight = constraints.maxHeight;
          final cardHeight = availableHeight;
          final cardWidth = cardHeight * 0.65;
          int crossAxisCount =
              ((constraints.maxWidth + spacing) / (cardWidth + spacing))
                  .floor()
                  .clamp(1, 8);
          final actualCardWidth =
              (constraints.maxWidth - (spacing * (crossAxisCount - 1))) /
                  crossAxisCount;

          return GridView.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
              childAspectRatio: actualCardWidth / cardHeight,
            ),
            itemCount: _filteredBundles.length,
            itemBuilder: (context, index) {
              final bundle = _filteredBundles[index];
              final variants = (bundle['product_variants'] as List?) ?? [];

              // Get price from the first variant (Bundle should usually have 1 parent variant)
              double price = 0.0;
              if (variants.isNotEmpty) {
                price = (variants.first['price'] as num).toDouble();
              }

              // Map DB data to BundleCard format
              final bundleData = {
                'id': bundle['product_id'],
                'name': bundle['product_name'],
                'price': price,
                'description': bundle['description'] ?? '',
                'items': [], // Items aren't fetched in the main list query
                'isAvailable': bundle['status'] == 'active',
                'image': null,
              };

              return BundleCard(
                bundleData: bundleData,
                onEdit: () {
                  Navigator.pushNamed(context, '/menu/bundle/edit',
                      arguments: bundle);
                },
                onDelete: () => _deleteProduct(bundle['product_id']),
                onTap: () async {
                  final result = await Navigator.pushNamed(
                      context, '/menu/bundle/view',
                      arguments: bundleData); // Passing the mapped data
                  if (result == true) _fetchProducts();
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabButton(
      {required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          border: Border(
              bottom: BorderSide(
                  color: isSelected
                      ? Theme.of(context).primaryColor
                      : Colors.transparent,
                  width: 3)),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 16,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected
                    ? Theme.of(context).primaryColor
                    : Colors.grey.shade600)),
      ),
    );
  }
}
