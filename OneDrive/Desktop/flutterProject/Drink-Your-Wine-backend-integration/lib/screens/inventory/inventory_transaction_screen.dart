import 'package:drink_your_wine_pos/services/supabase_service.dart';
import 'package:flutter/material.dart';

import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';

class InventoryTransactionScreen extends StatefulWidget {
  // Accept pre-selected items from Inventory List
  final List<Map<String, dynamic>>? preSelectedItems;

  const InventoryTransactionScreen({super.key, this.preSelectedItems});

  @override
  State<InventoryTransactionScreen> createState() =>
      _InventoryTransactionScreenState();
}

class _InventoryTransactionScreenState
    extends State<InventoryTransactionScreen> {
  final _formKey = GlobalKey<FormState>();

  // Header Fields
  String _transactionType = 'stock_in';
  final _referenceCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();

  // Data
  List<Map<String, dynamic>> _inventoryList = [];
  List<Map<String, dynamic>> _units = [];

  // Transaction Items List
  final List<Map<String, dynamic>> _txnItems = [];

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadInventory();
    _initPreSelected();
  }

  // --- 1. Initialize with Pre-Selected Items ---
  void _initPreSelected() {
    if (widget.preSelectedItems != null) {
      for (var item in widget.preSelectedItems!) {
        // Default to 0 quantity so user has to input it
        _txnItems.add({
          '_display_name': item['item_name'],
          '_display_unit': item['units']['unit_symbol'],
          'is_new': false,
          'inventory_id': item['inventory_id'],
          'item_name': null,
          'type': null,
          'unit_id': null,
          'reorder_level': null,
          'quantity': 0.0,
          'cost':
              (item['unit_cost'] as num).toDouble(), // Pre-fill current cost
        });
      }
    }
  }

  Future<void> _loadInventory() async {
    final data = await Future.wait([
      SupabaseService.instance.getInventory(),
      SupabaseService.instance.getUnits(),
    ]);

    if (mounted) {
      setState(() {
        _inventoryList = data[0];
        _units = data[1];
      });
    }
  }

  // --- 2. Unified Dialog for Add & Edit ---
  void _showItemDialog({int? editIndex}) {
    // 1. Get Context of Transaction
    final isStockIn = _transactionType == 'stock_in';
    final isWaste = _transactionType == 'waste';
    final isAdjustment = _transactionType == 'adjustment';

    // 2. Setup Existing Data (if editing)
    final existingItem = editIndex != null ? _txnItems[editIndex] : null;

    // Toggle State (Force 'Existing' if Waste/Adjustment)
    bool isNewItem = existingItem?['is_new'] ?? false;
    if (!isStockIn) isNewItem = false;

    // Selection State
    String? selectedId = existingItem?['inventory_id'];

    // New Item Controllers
    final nameCtrl = TextEditingController(text: existingItem?['item_name']);
    final reorderCtrl = TextEditingController(
        text: existingItem?['reorder_level']?.toString() ?? '10');
    String? selectedUnitId = existingItem?['unit_id'];
    String selectedType = existingItem?['type'] ?? 'Supply';

    // Transaction Controllers
    // For Adjustment, 'quantity' is the DIFFERENCE.
    // We need a separate controller for "Physical Count".
    final qtyCtrl =
        TextEditingController(text: existingItem?['quantity']?.toString());
    final costCtrl =
        TextEditingController(text: existingItem?['cost']?.toString());
    final actualCountCtrl = TextEditingController();

    // Helper: Find current stock for selected item
    double getCurrentStock(String? id) {
      if (id == null) return 0;
      final item = _inventoryList.firstWhere((i) => i['inventory_id'] == id,
          orElse: () => {});
      return (item['quantity_in_stock'] as num? ?? 0).toDouble();
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          // Calculate difference live for Adjustment
          void updateAdjustmentDiff() {
            if (!isAdjustment) return;
            final current = getCurrentStock(selectedId);
            final actual = double.tryParse(actualCountCtrl.text) ?? current;
            final diff = actual - current;
            qtyCtrl.text =
                diff.toString(); // Hidden qty field stores the difference
          }

          return Dialog(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Dialog Header
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isWaste
                          ? Colors.red.shade50
                          : (isAdjustment
                              ? Colors.orange.shade50
                              : Colors.blue.shade50),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          editIndex == null
                              ? (isStockIn
                                  ? 'Add Stock'
                                  : isWaste
                                      ? 'Record Waste'
                                      : 'Adjust Count')
                              : 'Edit Item',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: isWaste
                                ? Colors.red
                                : (isAdjustment ? Colors.orange : Colors.blue),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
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
                          // --- 1. TOGGLE (Only for Stock In) ---
                          if (editIndex == null && isStockIn)
                            Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              decoration: BoxDecoration(
                                  color: Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(8)),
                              child: Row(
                                children: [
                                  Expanded(
                                      child: GestureDetector(
                                          onTap: () => setDialogState(
                                              () => isNewItem = false),
                                          child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 10),
                                              decoration: BoxDecoration(
                                                  color: !isNewItem
                                                      ? Theme.of(context)
                                                          .primaryColor
                                                      : Colors.transparent,
                                                  borderRadius:
                                                      BorderRadius.circular(8)),
                                              child: Text('Select Existing',
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                      color: !isNewItem
                                                          ? Colors.white
                                                          : Colors.black,
                                                      fontWeight:
                                                          FontWeight.bold))))),
                                  Expanded(
                                      child: GestureDetector(
                                          onTap: () => setDialogState(
                                              () => isNewItem = true),
                                          child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 10),
                                              decoration: BoxDecoration(
                                                  color: isNewItem
                                                      ? Theme.of(context)
                                                          .primaryColor
                                                      : Colors.transparent,
                                                  borderRadius:
                                                      BorderRadius.circular(8)),
                                              child: Text('Create New',
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                      color: isNewItem
                                                          ? Colors.white
                                                          : Colors.black,
                                                      fontWeight:
                                                          FontWeight.bold))))),
                                ],
                              ),
                            ),

                          // --- 2. ITEM SELECTION ---
                          if (!isNewItem) ...[
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              hint: const Text('Select Item'),
                              value: selectedId,
                              onChanged: editIndex != null
                                  ? null
                                  : (val) {
                                      setDialogState(() {
                                        selectedId = val;
                                        // For adjustment, pre-fill "Actual" with "Current" so diff starts at 0
                                        if (isAdjustment) {
                                          actualCountCtrl.text =
                                              getCurrentStock(val).toString();
                                          updateAdjustmentDiff();
                                        }
                                      });
                                    },
                              items: _inventoryList
                                  .map((item) => DropdownMenuItem(
                                      value: item['inventory_id'] as String,
                                      child: Text(item['item_name'])))
                                  .toList(),
                            ),
                            if (selectedId != null && isAdjustment)
                              Padding(
                                padding:
                                    const EdgeInsets.only(top: 8, bottom: 16),
                                child: Text(
                                  'Current System Stock: ${getCurrentStock(selectedId)}',
                                  style: TextStyle(
                                      color: Colors.grey.shade700,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                          ] else ...[
                            // NEW ITEM FORM (Only for Stock In)
                            TextField(
                                controller: nameCtrl,
                                decoration: const InputDecoration(
                                    labelText: 'Item Name')),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                    child: DropdownButtonFormField<String>(
                                        hint: const Text('Unit'),
                                        value: selectedUnitId,
                                        items: _units
                                            .map((u) => DropdownMenuItem(
                                                value: u['unit_id'] as String,
                                                child: Text(u['unit_symbol'])))
                                            .toList(),
                                        onChanged: (v) => setDialogState(
                                            () => selectedUnitId = v))),
                                const SizedBox(width: 8),
                                Expanded(
                                    child: DropdownButtonFormField<String>(
                                        value: selectedType,
                                        items: ['Supply', 'Ingredient']
                                            .map((t) => DropdownMenuItem(
                                                value: t, child: Text(t)))
                                            .toList(),
                                        onChanged: (v) => setDialogState(
                                            () => selectedType = v!))),
                              ],
                            ),
                            const SizedBox(height: 8),
                            TextField(
                                controller: reorderCtrl,
                                decoration: const InputDecoration(
                                    labelText: 'Reorder Level'),
                                keyboardType: TextInputType.number),
                          ],

                          const SizedBox(height: 16),

                          // --- 3. DYNAMIC INPUT FIELDS ---

                          // Case A: ADJUSTMENT (Calculator)
                          if (isAdjustment && !isNewItem)
                            TextField(
                              controller: actualCountCtrl,
                              decoration: const InputDecoration(
                                  labelText: 'Actual Physical Count',
                                  prefixIcon: Icon(Icons.check_circle_outline),
                                  helperText:
                                      'Enter what you actually counted on the shelf.'),
                              keyboardType: TextInputType.number,
                              onChanged: (_) => updateAdjustmentDiff(),
                            )
                          // Case B: STOCK IN / WASTE (Direct Qty)
                          else
                            TextField(
                              controller: qtyCtrl,
                              decoration: InputDecoration(
                                labelText: isWaste
                                    ? 'Quantity Wasted'
                                    : 'Quantity Received',
                                prefixIcon: Icon(isWaste
                                    ? Icons.delete_outline
                                    : Icons.add_box_outlined),
                              ),
                              keyboardType: TextInputType.number,
                            ),

                          // Case C: COST (Stock In Only)
                          if (isStockIn) ...[
                            const SizedBox(height: 12),
                            TextField(
                              controller: costCtrl,
                              decoration: const InputDecoration(
                                  labelText: 'Cost/Unit',
                                  prefixIcon: Icon(Icons.attach_money)),
                              keyboardType: TextInputType.number,
                            ),
                          ],

                          // Adjustment Feedback
                          if (isAdjustment &&
                              !isNewItem &&
                              actualCountCtrl.text.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(
                                'Adjustment: ${(double.tryParse(qtyCtrl.text) ?? 0) > 0 ? '+' : ''}${qtyCtrl.text}',
                                style: TextStyle(
                                  color: (double.tryParse(qtyCtrl.text) ?? 0) <
                                          0
                                      ? Colors.red
                                      : Colors.green,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  // Dialog Actions
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      border: Border(
                          top: BorderSide(color: Colors.grey.shade300)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: () {
                            if (qtyCtrl.text.isEmpty &&
                                actualCountCtrl.text.isEmpty) {
                              return;
                            }

                            String displayName = '';
                            String displayUnit = '';

                            if (isNewItem) {
                              if (nameCtrl.text.isEmpty ||
                                  selectedUnitId == null) return;
                              displayName = '${nameCtrl.text} (NEW)';
                              final unitObj = _units.firstWhere(
                                  (u) => u['unit_id'] == selectedUnitId,
                                  orElse: () => {'unit_symbol': '?'});
                              displayUnit = unitObj['unit_symbol'];
                            } else {
                              if (selectedId == null) return;
                              final item = _inventoryList.firstWhere(
                                  (i) => i['inventory_id'] == selectedId,
                                  orElse: () => {
                                        'item_name': 'Unknown',
                                        'units': {'unit_symbol': '?'}
                                      });
                              displayName = item['item_name'];
                              displayUnit = item['units']['unit_symbol'];
                            }

                            final newItemData = {
                              '_display_name': displayName,
                              '_display_unit': displayUnit,
                              'is_new': isNewItem,
                              'inventory_id': selectedId,
                              'item_name': isNewItem ? nameCtrl.text.trim() : null,
                              'type': isNewItem ? selectedType : null,
                              'unit_id': isNewItem ? selectedUnitId : null,
                              'reorder_level':
                                  isNewItem ? int.parse(reorderCtrl.text) : null,
                              'quantity': double.parse(qtyCtrl
                                  .text), // For adjustment, this holds the diff
                              'cost': isStockIn
                                  ? (double.tryParse(costCtrl.text) ?? 0.0)
                                  : 0.0,
                            };

                            setState(() {
                              if (editIndex != null) {
                                _txnItems[editIndex] = newItemData;
                              } else {
                                _txnItems.add(newItemData);
                              }
                            });
                            Navigator.pop(ctx);
                          },
                          child: Text(editIndex == null ? 'Add' : 'Update'),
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

  Future<void> _submitTransaction() async {
    if (!_formKey.currentState!.validate()) return;
    if (_txnItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please add at least one item')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      await SupabaseService.instance.processInventoryTransaction(
        type: _transactionType,
        referenceId: _referenceCtrl.text,
        remarks: _remarksCtrl.text,
        items: _txnItems,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Transaction Saved Successfully!'),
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
    final isStockIn = _transactionType == 'stock_in';

    return Scaffold(
      resizeToAvoidBottomInset: false, // Prevent resizing when keyboard appears
      body: Row(
        children: [
          const CompactSideBar(currentRoute: '/inventory'),
          Expanded(
            child: Column(
              children: [
                PageHeader(
                  title: 'New Inventory Transaction',
                  actions: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                      tooltip: 'Cancel Transaction',
                    ),
                  ],
                ),
                Expanded(
                  child: Container(
                    color: const Color(0xFFF5F5F5),
                    padding: const EdgeInsets.all(32),
                    child: Form(
                      key: _formKey,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // LEFT: Header
                          Expanded(
                            flex: 2,
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(32),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Transaction Details',
                                        style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 24),
                                    DropdownButtonFormField<String>(
                                      value: _transactionType,
                                      decoration: const InputDecoration(
                                          labelText: 'Type',
                                          prefixIcon: Icon(Icons.category)),
                                      items: const [
                                        DropdownMenuItem(
                                            value: 'stock_in',
                                            child: Text('Stock In (Receive)')),
                                        DropdownMenuItem(
                                            value: 'waste',
                                            child: Text('Waste (Deduct)')),
                                        DropdownMenuItem(
                                            value: 'adjustment',
                                            child: Text('Adjustment (+/-)')),
                                      ],
                                      onChanged: (val) =>
                                          setState(() => _transactionType = val!),
                                    ),
                                    const SizedBox(height: 20),
                                    if (isStockIn)
                                      TextFormField(
                                        controller: _referenceCtrl,
                                        decoration: const InputDecoration(
                                            labelText: 'Reference / Invoice #',
                                            prefixIcon: Icon(Icons.receipt)),
                                        validator: (v) =>
                                            v!.isEmpty ? 'Required' : null,
                                      ),
                                    if (isStockIn) const SizedBox(height: 20),
                                    TextFormField(
                                      controller: _remarksCtrl,
                                      decoration: const InputDecoration(
                                          labelText: 'Remarks / Reason',
                                          prefixIcon: Icon(Icons.note)),
                                      maxLines: 3,
                                      validator: (v) {
                                        // If it's Stock In, remarks are optional (return null)
                                        if (isStockIn) return null;

                                        // For Waste/Adjustment, it remains required
                                        if (v == null || v.isEmpty) {
                                          return 'Required';
                                        }
                                        return null;
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 24),

                          // RIGHT: Items
                          Expanded(
                            flex: 3,
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(32),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text('Items',
                                            style: TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.bold)),
                                        IconButton(
                                            onPressed: () => _showItemDialog(),
                                            icon: const Icon(Icons.add_circle,
                                                size: 32, color: Colors.brown)),
                                      ],
                                    ),
                                    const Divider(),
                                    Expanded(
                                      child: _txnItems.isEmpty
                                          ? const Center(
                                              child: Text(
                                                  'No items added to this transaction'))
                                          : ListView.separated(
                                              itemCount: _txnItems.length,
                                              separatorBuilder: (ctx, i) =>
                                                  const Divider(),
                                              itemBuilder: (ctx, i) {
                                                final item = _txnItems[i];
                                                final isAdjustment =
                                                    _transactionType ==
                                                        'adjustment';
                                                final qty = item['quantity'];

                                                // Color code the quantity
                                                Color qtyColor = Colors.black;
                                                String prefix = '';
                                                if (_transactionType == 'waste') {
                                                  qtyColor = Colors.red;
                                                  prefix = '-';
                                                } else if (isAdjustment) {
                                                  qtyColor = qty < 0
                                                      ? Colors.red
                                                      : Colors.green;
                                                  prefix = qty > 0 ? '+' : '';
                                                }

                                                return ListTile(
                                                  title: Text(
                                                      item['_display_name'],
                                                      style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w600)),
                                                  subtitle: isStockIn
                                                      ? Text(
                                                          'Qty: $qty ${item['_display_unit']}  •  Cost: ₱${item['cost']}')
                                                      : Text(
                                                          'Change: $prefix$qty ${item['_display_unit']}',
                                                          style: TextStyle(
                                                              color: qtyColor,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold)),
                                                  trailing: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      IconButton(
                                                          icon: const Icon(
                                                              Icons.edit,
                                                              color: Colors.blue),
                                                          onPressed: () =>
                                                              _showItemDialog(
                                                                  editIndex: i)),
                                                      IconButton(
                                                          icon: const Icon(
                                                              Icons.delete,
                                                              color: Colors.red),
                                                          onPressed: () =>
                                                              setState(() =>
                                                                  _txnItems
                                                                      .removeAt(
                                                                          i))),
                                                    ],
                                                  ),
                                                );
                                              },
                                            ),
                                    ),
                                    const SizedBox(height: 20),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton(
                                        onPressed:
                                            _isLoading ? null : _submitTransaction,
                                        style: ElevatedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 20)),
                                        child: _isLoading
                                            ? const SizedBox(
                                                height: 20,
                                                width: 20,
                                                child: CircularProgressIndicator(
                                                    color: Colors.white))
                                            : const Text('Save Transaction'),
                                      ),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}