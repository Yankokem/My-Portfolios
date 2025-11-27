import 'package:drink_your_wine_pos/services/supabase_service.dart';
import 'package:flutter/material.dart';

import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';

class EditItemScreen extends StatefulWidget {
  final Map<String, dynamic>? itemData;

  const EditItemScreen({super.key, this.itemData});

  @override
  State<EditItemScreen> createState() => _EditItemScreenState();
}

class _EditItemScreenState extends State<EditItemScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descController;

  bool _isLoading = true;

  List<Map<String, dynamic>> _categories = [];
  String? _selectedCategoryId;
  String _status = 'active';
  List<Map<String, dynamic>> _variants = [];

  @override
  void initState() {
    super.initState();
    final basicInfo = widget.itemData ?? {};
    _nameController =
        TextEditingController(text: basicInfo['product_name'] ?? '');
    _descController =
        TextEditingController(text: basicInfo['description'] ?? '');

    _loadFullData();
  }

  Future<void> _loadFullData() async {
    try {
      final cats = await SupabaseService.instance.getCategoryOptions();

      final productId =
          widget.itemData?['product_id'] ?? widget.itemData?['id'];
      if (productId == null) throw Exception('No Product ID provided');

      final fullData =
          await SupabaseService.instance.getProductDetails(productId);

      if (mounted) {
        setState(() {
          _categories = cats;

          _nameController.text = fullData['product_name'];
          _descController.text = fullData['description'] ?? '';
          _selectedCategoryId = fullData['category_id'];
          _status = fullData['status'] ?? 'active';

          _variants = (fullData['product_variants'] as List).map((v) {
            final recipes = (v['product_inventory'] as List).map((r) {
              return {
                'inventory_id': r['inventory_id'],
                'quantity_required': r['quantity_required'],
                '_name': r['inventory']?['item_name'] ?? 'Unknown',
              };
            }).toList();

            return {
              'variant_id': v['variant_id'],
              'variant_name': v['variant_name'],
              'sku': v['sku'] ?? '',
              'price': v['price'],
              'recipe': recipes,
            };
          }).toList();

          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error loading data: $e')));
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _showVariantDialog({int? editIndex}) async {
    final inventoryItems = await SupabaseService.instance.getInventory();
    if (!mounted) return;

    final existingData = editIndex != null ? _variants[editIndex] : null;

    showDialog(
      context: context,
      builder: (context) => _VariantDialog(
        productName: _nameController.text.trim(),
        inventoryItems: inventoryItems,
        existingData: existingData,
        onSave: (variantData) {
          setState(() {
            if (editIndex != null) {
              _variants[editIndex] = variantData;
            } else {
              _variants.add(variantData);
            }
          });
        },
      ),
    );
  }

  void _removeVariant(int index) {
    setState(() => _variants.removeAt(index));
  }

  Future<void> _updateItem() async {
    if (!_formKey.currentState!.validate()) return;

    if (_variants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Must have at least one variant')));
      return;
    }

    final hasEmptyRecipe = _variants.any((v) {
      final recipe = v['recipe'] as List?;
      return recipe == null || recipe.isEmpty;
    });

    if (hasEmptyRecipe) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('All variants must have at least one ingredient linked.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final productId =
          widget.itemData?['product_id'] ?? widget.itemData?['id'];

      await SupabaseService.instance.updateProductWithVariants(
        productId: productId,
        name: _nameController.text.trim(),
        categoryId: _selectedCategoryId!,
        description: _descController.text.trim(),
        status: _status,
        variants: _variants,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Updated successfully!'),
            backgroundColor: Colors.green));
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
                const PageHeader(title: 'Edit Product'),
                Expanded(
                  child: Container(
                    color: const Color(0xFFF5F5F5),
                    padding: const EdgeInsets.all(32),
                    child: Form(
                      key: _formKey,
                      child: SingleChildScrollView(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // LEFT: Info
                            Expanded(
                              flex: 3,
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(32),
                                  child: Column(
                                    children: [
                                      TextFormField(
                                        controller: _nameController,
                                        decoration: const InputDecoration(
                                            labelText: 'Product Name'),
                                        validator: (v) =>
                                            v!.isEmpty ? 'Required' : null,
                                      ),
                                      const SizedBox(height: 20),
                                      DropdownButtonFormField<String>(
                                        value: _selectedCategoryId,
                                        decoration: const InputDecoration(
                                            labelText: 'Category'),
                                        items: _categories
                                            .map<DropdownMenuItem<String>>(
                                                (cat) => DropdownMenuItem<
                                                        String>(
                                                    value: cat[
                                                        'product_category_id'],
                                                    child: Text(
                                                        cat['category_name'])))
                                            .toList(),
                                        onChanged: (val) => setState(
                                            () => _selectedCategoryId = val),
                                        validator: (v) =>
                                            v == null ? 'Required' : null,
                                      ),
                                      const SizedBox(height: 20),
                                      TextFormField(
                                        controller: _descController,
                                        decoration: const InputDecoration(
                                            labelText: 'Description'),
                                        maxLines: 2,
                                      ),
                                      const SizedBox(height: 20),
                                      DropdownButtonFormField<String>(
                                        value: _status,
                                        decoration: const InputDecoration(
                                            labelText: 'Status'),
                                        items: const [
                                          DropdownMenuItem(
                                              value: 'active',
                                              child: Text('Active')),
                                          DropdownMenuItem(
                                              value: 'inactive',
                                              child: Text('Inactive')),
                                        ],
                                        onChanged: (val) =>
                                            setState(() => _status = val!),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 24),

                            // RIGHT: Variants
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
                                          const Text('Variants',
                                              style: TextStyle(
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.bold)),
                                          IconButton(
                                            onPressed: () =>
                                                _showVariantDialog(),
                                            icon: const Icon(Icons.add_circle,
                                                size: 32, color: Colors.brown),
                                          ),
                                        ],
                                      ),
                                      const Divider(),
                                      SizedBox(
                                        height: 400,
                                        child: ListView.separated(
                                          itemCount: _variants.length,
                                          separatorBuilder: (ctx, i) =>
                                              const Divider(),
                                          itemBuilder: (ctx, i) {
                                            final v = _variants[i];
                                            final recipeList =
                                                v['recipe'] as List;

                                            String recipeDisplay;
                                            if (recipeList.isEmpty) {
                                              recipeDisplay =
                                                  'No ingredients linked';
                                            } else {
                                              recipeDisplay =
                                                  recipeList.map((r) {
                                                return '${r['quantity_required']} ${r['_name'] ?? 'Item'}';
                                              }).join(', ');
                                            }

                                            return ListTile(
                                              title: Text(
                                                  '${v['variant_name']} (${v['sku']})',
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold)),
                                              subtitle: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  const SizedBox(height: 4),
                                                  Text('₱${v['price']}',
                                                      style: TextStyle(
                                                        color: Theme.of(context)
                                                            .primaryColor,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      )),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    'Recipe: $recipeDisplay',
                                                    style: TextStyle(
                                                        fontSize: 12,
                                                        color: Colors
                                                            .grey.shade600),
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ],
                                              ),
                                              trailing: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  IconButton(
                                                    icon: const Icon(Icons.edit,
                                                        color: Colors.blue),
                                                    tooltip: 'Edit Variant',
                                                    onPressed: () =>
                                                        _showVariantDialog(
                                                            editIndex: i),
                                                  ),
                                                  IconButton(
                                                    icon: const Icon(
                                                        Icons.delete,
                                                        color: Colors.red),
                                                    tooltip: 'Remove Variant',
                                                    onPressed: () =>
                                                        _removeVariant(i),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      ElevatedButton(
                                        onPressed: _updateItem,
                                        style: ElevatedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 20, horizontal: 40)),
                                        child: const Text('Update Product'),
                                      ),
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

class _VariantDialog extends StatefulWidget {
  final String productName;
  final List<Map<String, dynamic>> inventoryItems;
  final Map<String, dynamic>? existingData;
  final Function(Map<String, dynamic>) onSave;

  const _VariantDialog({
    required this.productName,
    required this.inventoryItems,
    this.existingData,
    required this.onSave,
  });

  @override
  State<_VariantDialog> createState() => _VariantDialogState();
}

class _VariantDialogState extends State<_VariantDialog> {
  final _nameCtrl = TextEditingController();
  final _skuCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  List<Map<String, dynamic>> _recipe = [];
  String? _variantId;

  @override
  void initState() {
    super.initState();
    if (widget.existingData != null) {
      final d = widget.existingData!;
      _nameCtrl.text = d['variant_name'];
      _skuCtrl.text = d['sku'] ?? '';
      _priceCtrl.text = d['price'].toString();
      _variantId = d['variant_id'];
      _recipe = List<Map<String, dynamic>>.from(d['recipe']);
    }
  }

  void _generateSku(String variantName) {
    if (widget.existingData != null && _skuCtrl.text.isNotEmpty) return;

    if (variantName.isEmpty) return;

    String prodCode = widget.productName.replaceAll(' ', '').toUpperCase();
    if (prodCode.length > 3) prodCode = prodCode.substring(0, 3);

    String varCode = variantName.trim().toUpperCase();
    if (varCode.isNotEmpty) varCode = varCode.substring(0, 1);

    _skuCtrl.text = '$prodCode-$varCode';
  }

  void _addIngredient() {
    String? selectedInvId;
    final qtyCtrl = TextEditingController(text: '1');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Ingredient'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                isExpanded: true,
                hint: const Text('Select Item'),
                items: widget.inventoryItems.map((item) {
                  return DropdownMenuItem(
                    value: item['inventory_id'] as String,
                    child: Text('${item['item_name']}'),
                  );
                }).toList(),
                onChanged: (val) => selectedInvId = val,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: qtyCtrl,
                decoration: const InputDecoration(labelText: 'Quantity'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (selectedInvId != null && qtyCtrl.text.isNotEmpty) {
                setState(() {
                  _recipe.add({
                    'inventory_id': selectedInvId,
                    'quantity_required': double.parse(qtyCtrl.text),
                    '_name': widget.inventoryItems.firstWhere(
                        (i) => i['inventory_id'] == selectedInvId)['item_name']
                  });
                });
                Navigator.pop(ctx);
              }
            },
            child: const Text('Add'),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 500,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
              child: Row(
                children: [
                  Text(
                      widget.existingData == null
                          ? 'Add Variant'
                          : 'Edit Variant',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                                labelText: 'Name (e.g. Large)'),
                            onChanged: _generateSku,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: _skuCtrl,
                            decoration: const InputDecoration(labelText: 'SKU'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                        controller: _priceCtrl,
                        decoration: const InputDecoration(labelText: 'Price'),
                        keyboardType: TextInputType.number),
                    const SizedBox(height: 20),
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Recipe',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          IconButton(
                              onPressed: _addIngredient,
                              icon: const Icon(Icons.add_circle,
                                  color: Colors.green)),
                        ]),
                    const Divider(),
                    Container(
                      height: 150,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: _recipe.isEmpty
                          ? const Center(
                              child: Text('No ingredients linked.',
                                  style: TextStyle(color: Colors.grey)))
                          : ListView.builder(
                              itemCount: _recipe.length,
                              itemBuilder: (ctx, i) => ListTile(
                                dense: true,
                                title: Text(_recipe[i]['_name'] ?? 'Item'),
                                trailing:
                                    Text('${_recipe[i]['quantity_required']}'),
                                leading: IconButton(
                                  icon: const Icon(Icons.remove,
                                      size: 16, color: Colors.red),
                                  onPressed: () =>
                                      setState(() => _recipe.removeAt(i)),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            // Footer
            Container(
              padding: const EdgeInsets.all(24),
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
                      if (_nameCtrl.text.isNotEmpty &&
                          _priceCtrl.text.isNotEmpty) {
                        widget.onSave({
                          'variant_id': _variantId,
                          'variant_name': _nameCtrl.text,
                          'sku': _skuCtrl.text,
                          'price': double.parse(_priceCtrl.text),
                          'recipe': _recipe,
                        });
                        Navigator.pop(context);
                      }
                    },
                    child: const Text('Save Variant'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
