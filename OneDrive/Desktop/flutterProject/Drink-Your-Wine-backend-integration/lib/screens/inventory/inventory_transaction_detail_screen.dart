import 'package:drink_your_wine_pos/services/supabase_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';

class InventoryTransactionDetailScreen extends StatefulWidget {
  final String transactionId;

  const InventoryTransactionDetailScreen(
      {super.key, required this.transactionId});

  @override
  State<InventoryTransactionDetailScreen> createState() =>
      _InventoryTransactionDetailScreenState();
}

class _InventoryTransactionDetailScreenState
    extends State<InventoryTransactionDetailScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _transaction;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    try {
      final data = await SupabaseService.instance
          .getInventoryTransactionDetails(widget.transactionId);
      if (mounted) {
        setState(() {
          _transaction = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error loading details: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _deleteTransaction() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: const Text(
            'Are you sure you want to delete this transaction? This action cannot be undone.'),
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
      // Add your delete service call here
      // await SupabaseService.instance.deleteInventoryTransaction(widget.transactionId);
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transaction deleted successfully'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          const CompactSideBar(currentRoute: '/inventory'),
          Expanded(
            child: Column(
              children: [
                PageHeader(
                  title: 'Transaction Details',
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
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _errorMessage != null
                            ? Center(
                                child: Text(_errorMessage!,
                                    style: const TextStyle(color: Colors.red)))
                            : _buildContent(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final t = _transaction!;
    final date = DateTime.parse(t['transaction_date']).toLocal();
    final type = t['transaction_type'].toString().toUpperCase();
    final user = t['users_profile'] != null
        ? '${t['users_profile']['first_name']} ${t['users_profile']['last_name']}'
        : 'Unknown';
    final items = t['items'] as List<Map<String, dynamic>>;

    Color typeColor = Colors.blue;
    if (type == 'WASTE') typeColor = Colors.red;
    if (type == 'ADJUSTMENT') typeColor = Colors.orange;
    if (type == 'STOCK_IN') typeColor = Colors.green;

    return Column(
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Column: Details
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Card
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: typeColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    type == 'STOCK_IN'
                                        ? Icons.add_box
                                        : type == 'WASTE'
                                            ? Icons.delete
                                            : Icons.edit,
                                    size: 24,
                                    color: typeColor,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        t['transaction_code'] ?? '---',
                                        style: const TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        type,
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: typeColor,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            _InfoRow(
                              'Date',
                              DateFormat('MMM d, yyyy h:mm a').format(date),
                            ),
                            const SizedBox(height: 12),
                            _InfoRow('Performed by', user),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Details Card
                    if (t['reference_id'] != null || t['remarks'] != null)
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: SizedBox(
                          width: double.infinity,
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (t['reference_id'] != null) ...[
                                  const _InfoLabel('Reference ID / Invoice #'),
                                  Text(t['reference_id'],
                                      style: const TextStyle(fontSize: 14)),
                                  if (t['remarks'] != null)
                                    const SizedBox(height: 16),
                                ],
                                if (t['remarks'] != null) ...[
                                  const _InfoLabel('Remarks'),
                                  Text(t['remarks'],
                                      style: const TextStyle(fontSize: 14)),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 24),

              // Right Column: Items Table
              Expanded(
                flex: 3,
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .primaryColor
                                    .withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.inventory_2,
                                color: Theme.of(context).primaryColor,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'Transaction Items',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                        ),
                        child: const Row(
                          children: [
                            Expanded(
                                flex: 3,
                                child: Text('Item',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13))),
                            Expanded(
                                flex: 2,
                                child: Text('Quantity Change',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13))),
                            Expanded(
                                flex: 2,
                                child: Text('Cost/Unit',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13))),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView.separated(
                          itemCount: items.length,
                          separatorBuilder: (ctx, i) =>
                              const Divider(height: 1),
                          itemBuilder: (ctx, i) {
                            final item = items[i];
                            final name =
                                item['inventory']?['item_name'] ?? 'Unknown';
                            final unit = item['inventory']?['units']
                                    ?['unit_symbol'] ??
                                '';
                            final qty =
                                (item['quantity_change'] as num).toDouble();
                            final cost =
                                (item['cost_per_unit'] as num).toDouble();

                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 24, vertical: 16),
                              child: Row(
                                children: [
                                  Expanded(
                                      flex: 3,
                                      child: Text(name,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14))),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      '${qty > 0 ? '+' : ''}$qty $unit',
                                      style: TextStyle(
                                          color: qty > 0
                                              ? Colors.green
                                              : Colors.red,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14),
                                    ),
                                  ),
                                  Expanded(
                                      flex: 2,
                                      child: Text('₱${cost.toStringAsFixed(2)}',
                                          style:
                                              const TextStyle(fontSize: 14))),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Action Buttons at Bottom Right
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Edit functionality coming soon')),
                  );
                },
                icon: const Icon(Icons.edit, size: 20),
                label: const Text('Edit'),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                onPressed: _deleteTransaction,
                icon: const Icon(Icons.delete, size: 20),
                label: const Text('Delete'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoLabel extends StatelessWidget {
  final String label;
  const _InfoLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.grey.shade600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            '$label:',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.grey[700],
              fontSize: 14,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}
