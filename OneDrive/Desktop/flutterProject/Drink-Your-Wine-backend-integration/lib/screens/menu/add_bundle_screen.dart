import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/supabase_service.dart';
import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';

class AddBundleScreen extends StatefulWidget {
  const AddBundleScreen({super.key});

  @override
  State<AddBundleScreen> createState() => _AddBundleScreenState();
}

class _AddBundleScreenState extends State<AddBundleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();

  bool _isLoading = true;
  String _isAvailable = 'Available';
  String? _selectedCategoryId;

  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _availableVariants = [];
  final List<Map<String, dynamic>> _selectedItems = [];

  double get _totalItemsPrice {
    return _selectedItems.fold(
        0.0,
        (sum, item) =>
            sum + ((item['price'] as double) * (item['qty'] as int)));
  }

  @override
  void initState() {
    super.initState();
    _fetchInitialData();
  }

  Future<void> _fetchInitialData() async {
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

      if (mounted) {
        setState(() {
          _categories = cats;
          _availableVariants = variants;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error loading data: $e'),
              backgroundColor: Colors.red),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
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
                        const Text('Add Item to Bundle',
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
                            decoration: const InputDecoration(
                              labelText: 'Select Item',
                              prefixIcon: Icon(Icons.coffee),
                              border: OutlineInputBorder(),
                            ),
                            items: _availableVariants.map((item) {
                              return DropdownMenuItem<String>(
                                value: item['variant_id'] as String,
                                child: Text(
                                  item['display_name'],
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setDialogState(() {
                                selectedVariantId = value;
                              });
                            },
                          ),
                          const SizedBox(height: 16),
                          if (selectedVariantId != null) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    initialValue: '1',
                                    decoration: const InputDecoration(
                                      labelText: 'Quantity',
                                      border: OutlineInputBorder(),
                                    ),
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly
                                    ],
                                    onChanged: (val) {
                                      quantity = int.tryParse(val) ?? 1;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: Colors.green.withOpacity(0.3)),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Unit Price',
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.green[800]),
                                        ),
                                        Text(
                                          '₱${(selectedVariantData['price'] ?? 0).toStringAsFixed(2)}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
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
                          child: const Text('Cancel'),
                        ),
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

  void _removeItem(int index) {
    setState(() {
      _selectedItems.removeAt(index);
    });
  }

  Future<void> _saveBundle() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please add at least one item'),
            backgroundColor: Colors.orange),
      );
      return;
    }

    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select a category'),
            backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await SupabaseService.instance.createBundle(
        name: _nameController.text,
        description: _descriptionController.text,
        categoryId: _selectedCategoryId!,
        sku: '',
        price: double.parse(_priceController.text),
        isAvailable: _isAvailable == 'Available',
        items: _selectedItems,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Bundle created successfully!'),
              backgroundColor: Colors.green),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error creating bundle: $e'),
              backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _categories.isEmpty) {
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
                const PageHeader(title: 'Add Bundle'),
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
                            // Left Column - Basic Info
                            Expanded(
                              flex: 3,
                              child: Card(
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                child: Padding(
                                  padding: const EdgeInsets.all(32),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(Icons.restaurant_menu,
                                              color: Theme.of(context)
                                                  .primaryColor),
                                          const SizedBox(width: 12),
                                          const Text('Bundle Information',
                                              style: TextStyle(
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.bold)),
                                        ],
                                      ),
                                      const SizedBox(height: 24),
                                      TextFormField(
                                        controller: _nameController,
                                        decoration: const InputDecoration(
                                            labelText: 'Bundle Name',
                                            prefixIcon: Icon(Icons.menu_book)),
                                        validator: (val) =>
                                            val == null || val.isEmpty
                                                ? 'Required'
                                                : null,
                                      ),
                                      const SizedBox(height: 20),
                                      TextFormField(
                                        controller: _descriptionController,
                                        decoration: const InputDecoration(
                                            labelText: 'Description',
                                            prefixIcon: Icon(Icons.description),
                                            alignLabelWithHint: true),
                                        maxLines: 3,
                                      ),
                                      const SizedBox(height: 20),
                                      Row(
                                        children: [
                                          Expanded(
                                            child:
                                                DropdownButtonFormField<String>(
                                              value: _selectedCategoryId,
                                              decoration: const InputDecoration(
                                                  labelText: 'Category',
                                                  prefixIcon:
                                                      Icon(Icons.category)),
                                              items: _categories
                                                  .map((c) => DropdownMenuItem(
                                                        value:
                                                            c['product_category_id']
                                                                as String,
                                                        child: Text(
                                                            c['category_name']),
                                                      ))
                                                  .toList(),
                                              onChanged: (val) => setState(() =>
                                                  _selectedCategoryId = val),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 20),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: TextFormField(
                                              controller: _priceController,
                                              decoration: const InputDecoration(
                                                  labelText: 'Bundle Price (₱)',
                                                  prefixIcon:
                                                      Icon(Icons.attach_money)),
                                              keyboardType: const TextInputType
                                                  .numberWithOptions(
                                                  decimal: true),
                                              inputFormatters: [
                                                FilteringTextInputFormatter
                                                    .allow(
                                                        RegExp(r'^\d*\.?\d*'))
                                              ],
                                              validator: (val) =>
                                                  val == null || val.isEmpty
                                                      ? 'Required'
                                                      : null,
                                              onChanged: (_) => setState(() {}),
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child:
                                                DropdownButtonFormField<String>(
                                              value: _isAvailable,
                                              decoration: const InputDecoration(
                                                  labelText: 'Status',
                                                  prefixIcon:
                                                      Icon(Icons.info_outline)),
                                              items: [
                                                'Available',
                                                'Unavailable'
                                              ]
                                                  .map((s) => DropdownMenuItem(
                                                      value: s, child: Text(s)))
                                                  .toList(),
                                              onChanged: (val) => setState(
                                                  () => _isAvailable = val!),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (_selectedItems.isNotEmpty &&
                                          _priceController.text.isNotEmpty &&
                                          double.tryParse(
                                                  _priceController.text) !=
                                              null) ...[
                                        const SizedBox(height: 20),
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                              color:
                                                  Colors.blue.withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(8)),
                                          child: Row(
                                            children: [
                                              const Text('Items Total: ',
                                                  style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold)),
                                              Text(
                                                  '₱${_totalItemsPrice.toStringAsFixed(2)}'),
                                              const Spacer(),
                                              Text(
                                                'Savings: ₱${(_totalItemsPrice - double.parse(_priceController.text)).toStringAsFixed(2)}',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: (_totalItemsPrice -
                                                              double.parse(
                                                                  _priceController
                                                                      .text)) >
                                                          0
                                                      ? Colors.green
                                                      : Colors.red,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 24),
                            // Right Column - Items List
                            Expanded(
                              flex: 2,
                              child: Column(
                                children: [
                                  Card(
                                    elevation: 2,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                    child: Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text('Bundle Items',
                                                  style: TextStyle(
                                                      fontSize: 18,
                                                      fontWeight:
                                                          FontWeight.bold)),
                                              IconButton(
                                                onPressed: _addItem,
                                                icon: const Icon(
                                                    Icons.add_circle,
                                                    size: 32),
                                                color: Theme.of(context)
                                                    .primaryColor,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 16),
                                          SizedBox(
                                            height: 300,
                                            child: _selectedItems.isEmpty
                                                ? const Center(
                                                    child: Padding(
                                                        padding:
                                                            EdgeInsets.all(20),
                                                        child: Text(
                                                            'No items added yet',
                                                            style: TextStyle(
                                                                color: Colors
                                                                    .grey))))
                                                : ListView.separated(
                                                    shrinkWrap: true,
                                                    itemCount:
                                                        _selectedItems.length,
                                                    separatorBuilder: (_, __) =>
                                                        const Divider(),
                                                    itemBuilder:
                                                        (context, index) {
                                                      final item =
                                                          _selectedItems[index];
                                                      return ListTile(
                                                        contentPadding:
                                                            EdgeInsets.zero,
                                                        title:
                                                            Text(item['name']),
                                                        subtitle: Text(
                                                            '${item['qty']} x ₱${(item['price'] as double).toStringAsFixed(2)}'),
                                                        trailing: IconButton(
                                                          icon: const Icon(
                                                              Icons.delete,
                                                              color:
                                                                  Colors.red),
                                                          onPressed: () =>
                                                              _removeItem(
                                                                  index),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: () =>
                                              Navigator.pop(context),
                                          style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 20)),
                                          child: const Text('Cancel'),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed:
                                              _isLoading ? null : _saveBundle,
                                          style: ElevatedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 20)),
                                          child: _isLoading
                                              ? const SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child:
                                                      CircularProgressIndicator(
                                                          color: Colors.white,
                                                          strokeWidth: 2))
                                              : const Text('Save Bundle'),
                                        ),
                                      ),
                                    ],
                                  )
                                ],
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
