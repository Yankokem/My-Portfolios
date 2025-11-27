import 'package:drink_your_wine_pos/services/supabase_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';

class EditProductScreen extends StatefulWidget {
  final Map<String, dynamic>? productData;

  const EditProductScreen({super.key, this.productData});

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _codeController;
  late TextEditingController _reorderLevelController;

  final List<String> _types = ['Supply', 'Ingredient', 'Merchandise'];
  late String _selectedType;
  late String _unitDisplay;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final product = widget.productData ?? {};

    _nameController = TextEditingController(text: product['item_name'] ?? '');
    _codeController =
        TextEditingController(text: product['inventory_code'] ?? '');
    _reorderLevelController = TextEditingController(
        text: product['reorder_level']?.toString() ?? '10');

    _selectedType = product['inventory_type'] ?? 'Supply';
    if (!_types.contains(_selectedType)) _selectedType = _types.first;

    _unitDisplay = product['units']?['unit_symbol'] ?? 'N/A';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _reorderLevelController.dispose();
    super.dispose();
  }

  Future<void> _updateProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await SupabaseService.instance.updateInventoryItem(
        id: widget.productData!['inventory_id'],
        name: _nameController.text.trim(),
        type: _selectedType,
        reorderLevel: int.parse(_reorderLevelController.text),
        code: _codeController.text.isEmpty ? null : _codeController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Item updated successfully!'),
              backgroundColor: Colors.green),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error updating item: $e'),
              backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Row(
        children: [
          const CompactSideBar(currentRoute: '/inventory'),
          Expanded(
            child: Column(
              children: [
                PageHeader(
                  title: 'Edit Inventory Item',
                  actions: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back),
                      tooltip: 'Back',
                    ),
                  ],
                ),
                Expanded(
                  child: Container(
                    color: const Color(0xFFF5F5F5),
                    padding: const EdgeInsets.all(32),
                    child: Form(
                      key: _formKey,
                      child: Center(
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 800),
                          child: Card(
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context)
                                              .primaryColor
                                              .withOpacity(0.1),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Icon(
                                          Icons.inventory_2,
                                          size: 24,
                                          color: Theme.of(context).primaryColor,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      const Text(
                                        'Item Information',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 32),

                                  // Name
                                  TextFormField(
                                    controller: _nameController,
                                    decoration: const InputDecoration(
                                      labelText: 'Item Name',
                                      prefixIcon: Icon(Icons.inventory_2),
                                      border: OutlineInputBorder(),
                                    ),
                                    validator: (v) =>
                                        v!.isEmpty ? 'Required' : null,
                                  ),
                                  const SizedBox(height: 20),

                                  // Code
                                  TextFormField(
                                    controller: _codeController,
                                    decoration: const InputDecoration(
                                      labelText: 'Item Code (Optional)',
                                      prefixIcon: Icon(Icons.qr_code),
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                  const SizedBox(height: 20),

                                  Row(
                                    children: [
                                      // Type Dropdown
                                      Expanded(
                                        child: DropdownButtonFormField<String>(
                                          value: _selectedType,
                                          decoration: const InputDecoration(
                                            labelText: 'Type',
                                            prefixIcon: Icon(Icons.category),
                                            border: OutlineInputBorder(),
                                          ),
                                          items: _types
                                              .map((t) => DropdownMenuItem(
                                                  value: t, child: Text(t)))
                                              .toList(),
                                          onChanged: (v) => setState(
                                              () => _selectedType = v!),
                                        ),
                                      ),
                                      const SizedBox(width: 16),

                                      // Unit (Read Only)
                                      Expanded(
                                        child: InputDecorator(
                                          decoration: const InputDecoration(
                                            labelText: 'Unit (Read-only)',
                                            prefixIcon: Icon(Icons.straighten),
                                            filled: true,
                                            fillColor: Color(0xFFEEEEEE),
                                            border: OutlineInputBorder(),
                                          ),
                                          child: Text(_unitDisplay,
                                              style: const TextStyle(
                                                  color: Colors.grey)),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  // Reorder Level
                                  TextFormField(
                                    controller: _reorderLevelController,
                                    decoration: const InputDecoration(
                                      labelText: 'Reorder Level',
                                      prefixIcon: Icon(Icons.warning_amber),
                                      helperText:
                                          'Alert when stock falls below this level',
                                      border: OutlineInputBorder(),
                                    ),
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly
                                    ],
                                    validator: (v) =>
                                        v!.isEmpty ? 'Required' : null,
                                  ),
                                  const SizedBox(height: 32),

                                  // Action Buttons
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      OutlinedButton.icon(
                                        onPressed: () => Navigator.pop(context),
                                        icon: const Icon(Icons.close, size: 20),
                                        label: const Text('Cancel'),
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 32, vertical: 16),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      ElevatedButton.icon(
                                        onPressed:
                                            _isLoading ? null : _updateProduct,
                                        icon: _isLoading
                                            ? const SizedBox(
                                                height: 20,
                                                width: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                        color: Colors.white,
                                                        strokeWidth: 2),
                                              )
                                            : const Icon(Icons.save, size: 20),
                                        label: const Text('Save Changes'),
                                        style: ElevatedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 32, vertical: 16),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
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
