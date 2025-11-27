import 'package:drink_your_wine_pos/services/supabase_service.dart';
import 'package:flutter/material.dart';

import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';

class AddItemScreen extends StatefulWidget {
  const AddItemScreen({super.key});

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();

  // State for Data
  List<Map<String, dynamic>> _categories = []; // Fetched from DB
  String? _selectedCategoryId;

  // Variants List: [{name: 'Small', price: 150, recipe: [...]}]
  final List<Map<String, dynamic>> _variants = [];
  String _status = 'active';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final cats = await SupabaseService.instance.getCategoryOptions();
    if (mounted) {
      setState(() {
        _categories = cats;
        if (_categories.isNotEmpty) {
          _selectedCategoryId = _categories.first['product_category_id'];
        }
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  // --- ADD VARIANT DIALOG (With Recipe Support) ---
  void _addVariantDialog() async {
    final inventoryItems = await SupabaseService.instance.getInventory();
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => _AddVariantDialog(
        productName: _nameController.text.trim(),
        inventoryItems: inventoryItems,
        onAdd: (variantData) {
          setState(() => _variants.add(variantData));
        },
      ),
    );
  }

  void _removeVariant(int index) {
    setState(() => _variants.removeAt(index));
  }

  Future<void> _saveItem() async {
    if (!_formKey.currentState!.validate()) return;
    if (_variants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please add at least one size/variant'),
            backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Call the Backend Engine
      await SupabaseService.instance.createProductWithVariants(
        name: _nameController.text.trim(),
        categoryId: _selectedCategoryId!,
        description: _descController.text.trim(),
        status: _status,
        variants: _variants,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Product added successfully!'),
              backgroundColor: Colors.green),
        );
        Navigator.pop(context, true); // Return true to refresh list
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false, // Prevent resize when keyboard appears
      body: Row(
        children: [
          const CompactSideBar(currentRoute: '/menu'),
          Expanded(
            child: Column(
              children: [
                const PageHeader(title: 'Add Item'),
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
                            // LEFT COLUMN: Basic Info
                            Expanded(
                              flex: 3,
                              child: Card(
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                child: Padding(
                                  padding: const EdgeInsets.all(32),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text('Item Information',
                                          style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 24),

                                      // Name
                                      TextFormField(
                                        controller: _nameController,
                                        decoration: const InputDecoration(
                                            labelText: 'Item Name',
                                            prefixIcon: Icon(Icons.coffee)),
                                        validator: (v) =>
                                            v!.isEmpty ? 'Required' : null,
                                      ),
                                      const SizedBox(height: 20),

                                      // Category Dropdown
                                      DropdownButtonFormField<String>(
                                        value: _selectedCategoryId,
                                        decoration: const InputDecoration(
                                            labelText: 'Category',
                                            prefixIcon: Icon(Icons.category)),
                                        items: _categories.map((cat) {
                                          return DropdownMenuItem<String>(
                                            value: cat['product_category_id'],
                                            child: Text(cat['category_name']),
                                          );
                                        }).toList(),
                                        onChanged: (val) => setState(
                                            () => _selectedCategoryId = val),
                                        validator: (v) =>
                                            v == null ? 'Required' : null,
                                      ),
                                      const SizedBox(height: 20),

                                      // Description
                                      TextFormField(
                                        controller: _descController,
                                        decoration: const InputDecoration(
                                            labelText: 'Description',
                                            prefixIcon:
                                                Icon(Icons.description)),
                                        maxLines: 2,
                                      ),
                                      const SizedBox(height: 20),

                                      // Status
                                      DropdownButtonFormField<String>(
                                        value: _status,
                                        decoration: const InputDecoration(
                                            labelText: 'Status',
                                            prefixIcon: Icon(Icons.info)),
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

                            // RIGHT COLUMN: Variants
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
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text('Variants',
                                                  style: TextStyle(
                                                      fontSize: 20,
                                                      fontWeight:
                                                          FontWeight.bold)),
                                              IconButton(
                                                onPressed: _addVariantDialog,
                                                icon: const Icon(
                                                    Icons.add_circle,
                                                    size: 32,
                                                    color: Colors.brown),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 16),
                                          SizedBox(
                                            height: 300,
                                            child: _variants.isEmpty
                                                ? const Center(
                                                    child: Padding(
                                                      padding:
                                                          EdgeInsets.all(20),
                                                      child: Text(
                                                          'No variants added yet.\nClick + to add sizes like "Small", "Large".',
                                                          textAlign:
                                                              TextAlign.center,
                                                          style: TextStyle(
                                                              color:
                                                                  Colors.grey)),
                                                    ),
                                                  )
                                                : ListView.separated(
                                                    shrinkWrap: true,
                                                    itemCount: _variants.length,
                                                    separatorBuilder:
                                                        (ctx, i) =>
                                                            const Divider(),
                                                    itemBuilder: (ctx, i) {
                                                      final v = _variants[i];
                                                      final recipeCount =
                                                          (v['recipe'] as List)
                                                              .length;
                                                      return ListTile(
                                                        title: Text(
                                                            '${v['variant_name']} (${v['sku']})',
                                                            style: const TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold)),
                                                        subtitle: Text(
                                                            '₱${v['price']} • Uses $recipeCount inventory items'),
                                                        trailing: IconButton(
                                                          icon: const Icon(
                                                              Icons.delete,
                                                              color:
                                                                  Colors.red),
                                                          onPressed: () =>
                                                              _removeVariant(i),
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
                                              _isLoading ? null : _saveItem,
                                          style: ElevatedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 20)),
                                          child: _isLoading
                                              ? const SizedBox(
                                                  height: 20,
                                                  width: 20,
                                                  child:
                                                      CircularProgressIndicator(
                                                          color: Colors.white))
                                              : const Text('Save Item'),
                                        ),
                                      ),
                                    ],
                                  ),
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

// --- DIALOG TO ADD VARIANT & RECIPE ---
class _AddVariantDialog extends StatefulWidget {
  final String productName;
  final List<Map<String, dynamic>> inventoryItems;
  final Function(Map<String, dynamic>) onAdd;

  const _AddVariantDialog({
    required this.productName,
    required this.inventoryItems,
    required this.onAdd,
  });

  @override
  State<_AddVariantDialog> createState() => _AddVariantDialogState();
}

class _AddVariantDialogState extends State<_AddVariantDialog> {
  final _nameCtrl = TextEditingController();
  final _skuCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final List<Map<String, dynamic>> _recipe = [];

  void _generateSku(String variantName) {
    if (variantName.isEmpty) return;

    String prodCode = widget.productName.replaceAll(' ', '').toUpperCase();
    if (prodCode.length > 3) prodCode = prodCode.substring(0, 3);

    String varCode = variantName.trim().toUpperCase();
    if (varCode.isNotEmpty) varCode = varCode.substring(0, 1);

    if (_skuCtrl.text.isEmpty || _skuCtrl.text.startsWith(prodCode)) {
      _skuCtrl.text = '$prodCode-$varCode';
    }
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
                    child: Text(
                        '${item['item_name']} (${item['units']['unit_symbol']})'),
                  );
                }).toList(),
                onChanged: (val) => selectedInvId = val,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: qtyCtrl,
                decoration: const InputDecoration(labelText: 'Quantity Needed'),
                keyboardType: TextInputType.number,
              )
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
            // Fixed Header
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
                  const Text('Add Variant',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            // Scrollable Content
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
                                labelText: 'Name (e.g. Small)'),
                            onChanged: _generateSku,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: _skuCtrl,
                            decoration: const InputDecoration(
                                labelText: 'SKU (Auto-generated)'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                        controller: _priceCtrl,
                        decoration: const InputDecoration(labelText: 'Price'),
                        keyboardType: TextInputType.number),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Recipe (Inventory Items Used)',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        IconButton(
                            onPressed: _addIngredient,
                            icon: const Icon(Icons.add_circle_outline,
                                color: Colors.green)),
                      ],
                    ),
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
                                  style: TextStyle(
                                      fontSize: 12, color: Colors.grey)))
                          : ListView.builder(
                              itemCount: _recipe.length,
                              itemBuilder: (ctx, i) => ListTile(
                                dense: true,
                                title: Text(_recipe[i]['_name'] ?? 'Unknown'),
                                trailing: Text(
                                    'Qty: ${_recipe[i]['quantity_required']}'),
                                leading: IconButton(
                                    icon: const Icon(
                                        Icons.remove_circle_outline,
                                        size: 16,
                                        color: Colors.red),
                                    onPressed: () =>
                                        setState(() => _recipe.removeAt(i))),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            // Fixed Footer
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
                        widget.onAdd({
                          'variant_name': _nameCtrl.text,
                          'sku': _skuCtrl.text,
                          'price': double.parse(_priceCtrl.text),
                          'recipe': _recipe,
                        });
                        Navigator.pop(context);
                      }
                    },
                    child: const Text('Add Variant'),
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
