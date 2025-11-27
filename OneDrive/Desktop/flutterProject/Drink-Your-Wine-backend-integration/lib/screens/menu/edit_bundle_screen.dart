import 'package:flutter/material.dart';

import '../../services/supabase_service.dart';
import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';

class EditBundleScreen extends StatefulWidget {
  final Map<String, dynamic>? bundleData;

  const EditBundleScreen({super.key, this.bundleData});

  @override
  State<EditBundleScreen> createState() => _EditBundleScreenState();
}

class _EditBundleScreenState extends State<EditBundleScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _skuController;
  late TextEditingController _descController;

  bool _isLoading = true;
  String _isAvailable = 'Available';
  String? _selectedCategoryId;

  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _availableVariants = [];
  List<Map<String, dynamic>> _selectedItems = [];

  double get _totalItemsPrice {
    return _selectedItems.fold(
        0.0,
        (sum, item) =>
            sum + ((item['price'] as double) * (item['qty'] as int)));
  }

  @override
  void initState() {
    super.initState();
    final b = widget.bundleData ?? {};

    _nameController = TextEditingController(text: b['name']);
    _descController = TextEditingController(text: b['description']);
    _priceController =
        TextEditingController(text: (b['price'] ?? 0).toString());
    _skuController = TextEditingController(text: '');

    _isAvailable = (b['isAvailable'] ?? true) ? 'Available' : 'Unavailable';
    _selectedCategoryId = b['category_id'];

    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      final cats = await SupabaseService.instance.getCategories();
      final products = await SupabaseService.instance.getProducts();

      List<Map<String, dynamic>> variants = [];
      for (var p in products) {
        final pName = p['product_name'];
        final pVariants = p['product_variants'] as List<dynamic>? ?? [];
        for (var v in pVariants) {
          variants.add({
            'variant_id': v['variant_id'],
            'display_name': '$pName (${v['variant_name']})',
            'price': (v['price'] as num).toDouble(),
          });
        }
      }

      final existingItems = await SupabaseService.instance
          .getBundleItems(widget.bundleData!['id']);

      final mappedExisting = existingItems.map((item) {
        return {
          'variant_id': item['child_variant_id'],
          'name': '${item['product_name']} (${item['variant_name']})',
          'price': (item['unit_price'] as num).toDouble(),
          'qty': (item['quantity'] as num).toInt(),
        };
      }).toList();

      String? currentCatId = _selectedCategoryId;
      if (currentCatId == null) {
        final myProd = products.firstWhere(
            (p) => p['product_id'] == widget.bundleData!['id'],
            orElse: () => <String, dynamic>{});

        if (myProd.isNotEmpty) {
          currentCatId = myProd['category_id'];

          final variants = myProd['product_variants'] as List;
          if (variants.isNotEmpty) {
            _skuController.text = variants.first['sku'] ?? 'No SKU';
          }
        }
      }

      if (mounted) {
        setState(() {
          _categories = cats;
          _availableVariants = variants;
          _selectedItems = mappedExisting.cast<Map<String, dynamic>>();
          _selectedCategoryId = currentCatId;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error loading: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _skuController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _addItem() {
    String? selectedVariantId;
    int quantity = 1;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final selectedVariantData = _availableVariants.firstWhere(
            (v) => v['variant_id'] == selectedVariantId,
            orElse: () => {},
          );

          return Dialog(
            child: Container(
              width: 500,
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.7,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(4),
                        topRight: Radius.circular(4),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Text('Add Item',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  // Content
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DropdownButtonFormField<String>(
                            value: selectedVariantId,
                            items: _availableVariants.map((item) {
                              return DropdownMenuItem(
                                value: item['variant_id'] as String,
                                child: Text(item['display_name'],
                                    overflow: TextOverflow.ellipsis),
                              );
                            }).toList(),
                            onChanged: (val) =>
                                setDialogState(() => selectedVariantId = val),
                            decoration:
                                const InputDecoration(labelText: 'Select Item'),
                          ),
                          if (selectedVariantId != null) ...[
                            const SizedBox(height: 10),
                            TextFormField(
                              initialValue: '1',
                              decoration:
                                  const InputDecoration(labelText: 'Qty'),
                              keyboardType: TextInputType.number,
                              onChanged: (val) =>
                                  quantity = int.tryParse(val) ?? 1,
                            )
                          ]
                        ],
                      ),
                    ),
                  ),
                  // Footer
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      border: Border(top: BorderSide(color: Colors.grey[300]!)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Cancel')),
                        const SizedBox(width: 16),
                        ElevatedButton(
                          onPressed: () {
                            if (selectedVariantId != null) {
                              setState(() {
                                _selectedItems.add({
                                  'variant_id': selectedVariantId,
                                  'name': selectedVariantData['display_name'],
                                  'price': selectedVariantData['price'],
                                  'qty': quantity,
                                });
                              });
                              Navigator.pop(context);
                            }
                          },
                          child: const Text('Add'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _updateBundle() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      await SupabaseService.instance.updateBundle(
        productId: widget.bundleData!['id'],
        name: _nameController.text,
        description: _descController.text,
        categoryId: _selectedCategoryId!,
        sku: _skuController.text,
        price: double.parse(_priceController.text),
        isAvailable: _isAvailable == 'Available',
        items: _selectedItems,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Bundle Updated!'), backgroundColor: Colors.green));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _removeItem(int index) => setState(() => _selectedItems.removeAt(index));

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Row(
        children: [
          const CompactSideBar(currentRoute: '/menu'),
          Expanded(
            child: Column(
              children: [
                const PageHeader(title: 'Edit Bundle'),
                Expanded(
                  child: Container(
                    color: const Color(0xFFF5F5F5),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(32),
                      child: Form(
                        key: _formKey,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Left Column (Details)
                            Expanded(
                              flex: 3,
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    children: [
                                      TextFormField(
                                        controller: _nameController,
                                        decoration: const InputDecoration(
                                            labelText: 'Bundle Name'),
                                        validator: (v) =>
                                            v!.isEmpty ? 'Required' : null,
                                      ),
                                      const SizedBox(height: 16),
                                      TextFormField(
                                        controller: _descController,
                                        decoration: const InputDecoration(
                                            labelText: 'Description'),
                                      ),
                                      const SizedBox(height: 16),
                                      DropdownButtonFormField<String>(
                                        value: _selectedCategoryId,
                                        decoration: const InputDecoration(
                                            labelText: 'Category'),
                                        items: _categories
                                            .map((c) => DropdownMenuItem(
                                                  value:
                                                      c['product_category_id']
                                                          as String,
                                                  child:
                                                      Text(c['category_name']),
                                                ))
                                            .toList(),
                                        onChanged: (val) => setState(
                                            () => _selectedCategoryId = val),
                                      ),
                                      const SizedBox(height: 16),
                                      TextFormField(
                                        controller: _skuController,
                                        readOnly: true,
                                        decoration: InputDecoration(
                                            labelText: 'SKU (Auto-generated)',
                                            filled: true,
                                            fillColor: Colors.grey[200],
                                            prefixIcon: const Icon(
                                                Icons.qr_code,
                                                color: Colors.grey)),
                                      ),
                                      const SizedBox(height: 16),
                                      TextFormField(
                                        controller: _priceController,
                                        decoration: const InputDecoration(
                                            labelText: 'Price'),
                                        keyboardType: TextInputType.number,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 24),
                            // Right Column (Items)
                            Expanded(
                              flex: 2,
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Text('Items',
                                              style: TextStyle(
                                                  fontWeight: FontWeight.bold)),
                                          IconButton(
                                              onPressed: _addItem,
                                              icon:
                                                  const Icon(Icons.add_circle)),
                                        ],
                                      ),
                                      const Divider(),
                                      SizedBox(
                                        height: 300,
                                        child: ListView.separated(
                                          shrinkWrap: true,
                                          itemCount: _selectedItems.length,
                                          separatorBuilder: (_, __) =>
                                              const Divider(),
                                          itemBuilder: (context, index) {
                                            final item = _selectedItems[index];
                                            return ListTile(
                                              title: Text(item['name']),
                                              subtitle:
                                                  Text('Qty: ${item['qty']}'),
                                              trailing: IconButton(
                                                icon: const Icon(Icons.delete,
                                                    color: Colors.red),
                                                onPressed: () =>
                                                    _removeItem(index),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      const SizedBox(height: 24),
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton(
                                          onPressed: _updateBundle,
                                          style: ElevatedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.all(20)),
                                          child: const Text('Update Bundle'),
                                        ),
                                      )
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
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
