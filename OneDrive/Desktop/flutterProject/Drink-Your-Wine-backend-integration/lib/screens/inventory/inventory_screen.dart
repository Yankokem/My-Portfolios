import 'package:drink_your_wine_pos/services/supabase_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  String _selectedTab = 'Items';
  String _searchQuery = '';
  String _sortBy = 'Name';

  final Set<String> _selectedIds = {};
  bool _selectAll = false;

  bool _isLoading = true;
  bool _isLoadingTransactions = false;
  String? _errorMessage;

  List<Map<String, dynamic>> _realInventory = [];
  List<Map<String, dynamic>> _transactions = [];

  final List<String> _sortOptions = ['Name', 'Stock', 'Cost'];

  @override
  void initState() {
    super.initState();
    _fetchInventory();
  }

  Future<void> _fetchInventory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await SupabaseService.instance.getInventory();
      if (mounted) {
        setState(() {
          _realInventory = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error loading inventory: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _fetchTransactions() async {
    setState(() => _isLoadingTransactions = true);
    try {
      final data = await SupabaseService.instance.getInventoryTransactions();
      if (mounted) {
        setState(() {
          _transactions = data;
          _isLoadingTransactions = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingTransactions = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading transactions: $e')),
        );
      }
    }
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
      _selectAll = _selectedIds.length == _filteredInventory.length;
    });
  }

  void _toggleSelectAll() {
    setState(() {
      _selectAll = !_selectAll;
      if (_selectAll) {
        _selectedIds
            .addAll(_filteredInventory.map((i) => i['inventory_id'] as String));
      } else {
        _selectedIds.clear();
      }
    });
  }

  Future<void> _deleteInventoryItem(Map<String, dynamic> item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Item'),
        content: Text(
            'Are you sure you want to delete "${item['item_name']}"? This action cannot be undone.'),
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
      await SupabaseService.instance.deleteInventoryItem(item['inventory_id']);
      _fetchInventory();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${item['item_name']} deleted successfully'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _onMainAction() async {
    List<Map<String, dynamic>>? preSelected;

    if (_selectedIds.isNotEmpty) {
      preSelected = _realInventory
          .where((item) => _selectedIds.contains(item['inventory_id']))
          .toList();
    }

    final result = await Navigator.pushNamed(context, '/inventory/add',
        arguments: preSelected);

    if (result == true) {
      _fetchInventory();
      if (_selectedTab == 'Transactions') _fetchTransactions();
      setState(() {
        _selectedIds.clear();
        _selectAll = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredInventory {
    var filtered = _realInventory.where((item) {
      final name = (item['item_name'] as String? ?? '').toLowerCase();
      final code = (item['inventory_code'] as String? ?? '').toLowerCase();
      final search = _searchQuery.toLowerCase();

      return name.contains(search) || code.contains(search);
    }).toList();

    if (_sortBy == 'Name') {
      filtered.sort(
          (a, b) => (a['item_name'] ?? '').compareTo(b['item_name'] ?? ''));
    } else if (_sortBy == 'Stock') {
      filtered.sort((a, b) => (b['quantity_in_stock'] as num)
          .compareTo(a['quantity_in_stock'] as num));
    } else if (_sortBy == 'Cost') {
      filtered.sort(
          (a, b) => (b['unit_cost'] as num).compareTo(a['unit_cost'] as num));
    }

    return filtered;
  }

  Color _getStatusColor(double stock, double reorderLevel) {
    if (stock == 0) return Colors.red;
    if (stock <= reorderLevel) return Colors.orange;
    return Colors.green;
  }

  String _getStatusText(double stock, double reorderLevel) {
    if (stock == 0) return 'Out of Stock';
    if (stock <= reorderLevel) return 'Low Stock';
    return 'In Stock';
  }

  @override
  Widget build(BuildContext context) {
    final totalItems = _realInventory.length;
    final lowStockCount = _realInventory.where((i) {
      final stock = (i['quantity_in_stock'] as num? ?? 0).toDouble();
      final reorder = (i['reorder_level'] as num? ?? 0).toDouble();
      return stock <= reorder && stock > 0;
    }).length;
    final outOfStockCount = _realInventory
        .where((i) => (i['quantity_in_stock'] as num? ?? 0) == 0)
        .length;
    final totalValue = _realInventory.fold<double>(0, (sum, i) {
      final stock = (i['quantity_in_stock'] as num? ?? 0).toDouble();
      final cost = (i['unit_cost'] as num? ?? 0).toDouble();
      return sum + (stock * cost);
    });

    return Scaffold(
      body: Row(
        children: [
          const CompactSideBar(currentRoute: '/inventory'),
          Expanded(
            child: Column(
              children: [
                const PageHeader(title: 'Inventory Management'),
                Expanded(
                  child: Container(
                    color: const Color(0xFFF5F5F5),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          color: Colors.white,
                          child: Column(
                            children: [
                              // Stats Cards (always show)
                              Row(
                                children: [
                                  _InventoryStatCard(
                                      title: 'Total Items',
                                      count: totalItems.toString(),
                                      color: Colors.blue,
                                      icon: Icons.inventory_2),
                                  const SizedBox(width: 16),
                                  _InventoryStatCard(
                                      title: 'Low Stock',
                                      count: lowStockCount.toString(),
                                      color: Colors.orange,
                                      icon: Icons.warning_amber),
                                  const SizedBox(width: 16),
                                  _InventoryStatCard(
                                      title: 'Out of Stock',
                                      count: outOfStockCount.toString(),
                                      color: Colors.red,
                                      icon: Icons.remove_circle),
                                  const SizedBox(width: 16),
                                  _InventoryStatCard(
                                      title: 'Total Value',
                                      count:
                                          '₱${totalValue.toStringAsFixed(2)}',
                                      color: Colors.green,
                                      icon: Icons.account_balance_wallet),
                                ],
                              ),
                              const SizedBox(height: 24),

                              // Tab Switcher
                              Row(
                                children: [
                                  _TabButton(
                                    label: 'Items',
                                    isSelected: _selectedTab == 'Items',
                                    onTap: () =>
                                        setState(() => _selectedTab = 'Items'),
                                  ),
                                  const SizedBox(width: 16),
                                  _TabButton(
                                    label: 'Transactions',
                                    isSelected: _selectedTab == 'Transactions',
                                    onTap: () {
                                      setState(
                                          () => _selectedTab = 'Transactions');
                                      _fetchTransactions();
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),

                              // Controls Row
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      onChanged: (value) =>
                                          setState(() => _searchQuery = value),
                                      decoration: InputDecoration(
                                        hintText: 'Search...',
                                        prefixIcon: const Icon(Icons.search,
                                            size: 20, color: Colors.grey),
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
                                  if (_selectedTab == 'Items') ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 12),
                                      decoration: BoxDecoration(
                                          color: const Color(0xFFF5F5F5),
                                          borderRadius:
                                              BorderRadius.circular(8)),
                                      child: Row(
                                        children: [
                                          const Text('Sort by: ',
                                              style: TextStyle(
                                                  fontSize: 14,
                                                  color: Colors.black87)),
                                          DropdownButtonHideUnderline(
                                            child: DropdownButton<String>(
                                              value: _sortBy,
                                              items: _sortOptions
                                                  .map((s) => DropdownMenuItem(
                                                      value: s, child: Text(s)))
                                                  .toList(),
                                              onChanged: (v) =>
                                                  setState(() => _sortBy = v!),
                                              style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.black87),
                                              icon: const Icon(
                                                  Icons.keyboard_arrow_down,
                                                  size: 20),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                  ],
                                  ElevatedButton.icon(
                                    onPressed: _onMainAction,
                                    icon: Icon(
                                        _selectedIds.isEmpty
                                            ? Icons.post_add
                                            : Icons.edit_note,
                                        size: 18),
                                    label: Text(_selectedIds.isEmpty
                                        ? 'New Transaction'
                                        : 'Adjust Selected (${_selectedIds.length})'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _selectedIds.isEmpty
                                          ? const Color(0xFF6D4C41)
                                          : Colors.orange.shade800,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 20, vertical: 16),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: _selectedTab == 'Items'
                                ? _buildInventoryTable()
                                : _buildTransactionsTable(),
                          ),
                        ),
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

  Widget _buildInventoryTable() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
            TextButton(onPressed: _fetchInventory, child: const Text('Retry'))
          ],
        ),
      );
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12))),
            child: Row(
              children: [
                SizedBox(
                  width: 40,
                  child: Checkbox(
                    value: _selectAll,
                    onChanged: (_) => _toggleSelectAll(),
                  ),
                ),
                const Expanded(flex: 2, child: _TableHeader('ID/Code')),
                const Expanded(flex: 3, child: _TableHeader('Item Name')),
                const Expanded(flex: 2, child: _TableHeader('Type')),
                const Expanded(flex: 3, child: _TableHeader('Stock')),
                const Expanded(flex: 2, child: _TableHeader('Avg Cost')),
                const Expanded(flex: 2, child: _TableHeader('Status')),
                const Expanded(flex: 2, child: _TableHeader('Actions')),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: _filteredInventory.length,
              separatorBuilder: (ctx, i) =>
                  Divider(height: 1, thickness: 1, color: Colors.grey.shade200),
              itemBuilder: (context, index) {
                final item = _filteredInventory[index];
                final id = item['inventory_id'] as String;
                final isSelected = _selectedIds.contains(id);

                final code = item['inventory_code'] as String? ?? '---';
                final name = item['item_name'] as String? ?? 'Unknown';
                final type = item['inventory_type'] as String? ?? '-';
                final stock =
                    (item['quantity_in_stock'] as num? ?? 0).toDouble();
                final reorder = (item['reorder_level'] as num? ?? 0).toDouble();
                final cost = (item['unit_cost'] as num? ?? 0).toDouble();
                final prevCost =
                    (item['previous_unit_cost'] as num?)?.toDouble() ?? 0.0;

                IconData? trendIcon;
                Color trendColor = Colors.grey;

                if (prevCost > 0) {
                  if (cost > prevCost) {
                    trendIcon = Icons.arrow_drop_up;
                    trendColor = Colors.red;
                  } else if (cost < prevCost) {
                    trendIcon = Icons.arrow_drop_down;
                    trendColor = Colors.green;
                  } else {
                    trendIcon = Icons.remove;
                    trendColor = Colors.grey;
                  }
                }

                final unit = item['units']?['unit_symbol'] as String? ?? '';
                final status = _getStatusText(stock, reorder);
                final statusColor = _getStatusColor(stock, reorder);

                return Container(
                  color: isSelected ? Colors.blue.withOpacity(0.05) : null,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      SizedBox(
                          width: 40,
                          child: Checkbox(
                              value: isSelected,
                              onChanged: (_) => _toggleSelection(id))),
                      Expanded(
                          flex: 2,
                          child:
                              Text(code, style: const TextStyle(fontSize: 13))),
                      Expanded(
                          flex: 3,
                          child: Text(name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13))),
                      Expanded(
                          flex: 2,
                          child:
                              Text(type, style: const TextStyle(fontSize: 13))),
                      Expanded(
                        flex: 3,
                        child: Text(
                          '${stock.toStringAsFixed(0)} $unit',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color:
                                stock <= reorder ? Colors.orange : Colors.black,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '₱${cost.toStringAsFixed(2)}',
                              style: const TextStyle(fontSize: 13),
                            ),
                            if (trendIcon != null) ...[
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: trendColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Icon(
                                  trendIcon,
                                  size: 14,
                                  color: trendColor,
                                ),
                              ),
                            ]
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(status,
                            textAlign: TextAlign.start,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: statusColor)),
                      ),
                      Expanded(
                        flex: 2,
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, size: 18),
                              onPressed: () async {
                                final result = await Navigator.pushNamed(
                                    context, '/inventory/edit',
                                    arguments: item);
                                if (result == true) _fetchInventory();
                              },
                              color: Colors.blue,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.delete, size: 18),
                              onPressed: () => _deleteInventoryItem(item),
                              color: Colors.red,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionsTable() {
    if (_isLoadingTransactions) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_transactions.isEmpty) {
      return const Center(child: Text('No transactions found.'));
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12))),
            child: const Row(
              children: [
                Expanded(flex: 2, child: _TableHeader('Code')),
                Expanded(flex: 2, child: _TableHeader('Date')),
                Expanded(flex: 2, child: _TableHeader('Type')),
                Expanded(flex: 3, child: _TableHeader('User')),
                Expanded(flex: 3, child: _TableHeader('Reference/Remarks')),
                Expanded(flex: 1, child: _TableHeader('Action')),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: _transactions.length,
              separatorBuilder: (ctx, i) =>
                  Divider(height: 1, thickness: 1, color: Colors.grey.shade200),
              itemBuilder: (ctx, i) {
                final t = _transactions[i];
                final date = DateTime.parse(t['transaction_date']).toLocal();
                final user = t['users_profile'] != null
                    ? '${t['users_profile']['first_name']} ${t['users_profile']['last_name']}'
                    : 'Unknown';

                Color typeColor = Colors.black;
                final type = t['transaction_type'].toString().toUpperCase();
                if (type == 'WASTE') typeColor = Colors.red;
                if (type == 'STOCK_IN') typeColor = Colors.green;
                if (type == 'ADJUSTMENT') typeColor = Colors.orange;

                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                          flex: 2,
                          child: Text(t['transaction_code'] ?? '---',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 13))),
                      Expanded(
                          flex: 2,
                          child: Text(DateFormat('MMM d, h:mm a').format(date),
                              style: const TextStyle(fontSize: 13))),
                      Expanded(
                          flex: 2,
                          child: Text(type,
                              style: TextStyle(
                                  color: typeColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11))),
                      Expanded(
                          flex: 3,
                          child:
                              Text(user, style: const TextStyle(fontSize: 13))),
                      Expanded(
                          flex: 3,
                          child: Text(
                              '${t['reference_id'] ?? ''} ${t['remarks'] ?? ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13))),
                      Expanded(
                        flex: 1,
                        child: IconButton(
                          icon: const Icon(Icons.visibility,
                              color: Colors.blue, size: 20),
                          onPressed: () {
                            Navigator.pushNamed(
                                context, '/inventory/transaction/view',
                                arguments: t['transaction_id']);
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  final String text;
  const _TableHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13));
  }
}

class _InventoryStatCard extends StatelessWidget {
  final String title;
  final String count;
  final Color color;
  final IconData icon;

  const _InventoryStatCard(
      {required this.title,
      required this.count,
      required this.color,
      required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(count,
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: color)),
                  Text(title,
                      style:
                          TextStyle(fontSize: 14, color: Colors.grey.shade600)),
                ],
              ),
            ],
          ),
        ),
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
