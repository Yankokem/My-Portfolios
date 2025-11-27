import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/supabase_service.dart';

class SalesLogTab extends StatefulWidget {
  const SalesLogTab({super.key});

  @override
  State<SalesLogTab> createState() => _SalesLogTabState();
}

class _SalesLogTabState extends State<SalesLogTab> {
  String _salesType = 'all'; // 'internal' or 'external'
  DateTime? _startDate;
  DateTime? _endDate;

  bool _isLoading = true;
  String? _errorMessage;

  // Data containers
  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _allTransactions = [];

  @override
  void initState() {
    super.initState();
    // Default to today
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, now.day); // Start of today
    _endDate = now; // Current time

    _fetchReport();
  }

  Future<void> _fetchReport() async {
    if (_startDate == null || _endDate == null) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await SupabaseService.instance.getSalesReport(
        startDate: _startDate!,
        endDate: _endDate!,
      );

      if (mounted) {
        setState(() {
          _summary = {
            'total_sales': data['total_sales'],
            'total_orders': data['total_orders'],
            'avg_order_value': data['average_order_value'],
            'total_items': data['total_items_sold'],
          };

          // UPDATED: Read transactions from 'orders' key
          _allTransactions =
              List<Map<String, dynamic>>.from(data['orders'] ?? []);

          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error loading report: $e';
          _isLoading = false;
        });
      }
    }
  }

  // --- Local Filtering Logic ---
  List<Map<String, dynamic>> get _filteredTransactions {
    if (_salesType == 'all') {
      return _allTransactions;
    }

    return _allTransactions.where((txn) {
      final source = (txn['order_source'] as String? ?? '').toLowerCase();
      final isDelivery = source == 'grab' || source == 'foodpanda';

      if (_salesType == 'external') return isDelivery;
      return !isDelivery; // Internal = Dine-in/Takeout
    }).toList();
  }

  Map<String, dynamic> get _filteredSummary {
    double totalSales = 0;
    int totalOrders = 0;
    int totalItems = 0;

    for (var txn in _filteredTransactions) {
      final status =
          (txn['current_status'] as String? ?? 'completed').toLowerCase();

      if (status == 'completed') {
        totalSales += (txn['total_amount'] as num).toDouble();
        totalOrders++;
        totalItems += (txn['item_count'] as num).toInt();
      }
    }

    return {
      'total_sales': totalSales,
      'total_orders': totalOrders,
      'total_items': totalItems, // Matches UI key
      'avg_order_value': totalOrders == 0 ? 0.0 : totalSales / totalOrders,
    };
  }

  Future<void> _selectStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
      _fetchReport(); // Refresh data
    }
  }

  Future<void> _selectEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? DateTime.now(),
      firstDate: _startDate ?? DateTime(2023),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      // Set to end of that day
      final endOfDay =
          DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
      setState(() => _endDate = endOfDay);
      _fetchReport(); // Refresh data
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = _filteredSummary;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- Controls Row ---
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    _SalesTypeButton(
                      label: 'All',
                      isSelected: _salesType == 'all',
                      onTap: () => setState(() => _salesType = 'all'),
                    ),
                    const SizedBox(width: 12),
                    _SalesTypeButton(
                      label: 'In-Store (Internal)',
                      isSelected: _salesType == 'internal',
                      onTap: () => setState(() => _salesType = 'internal'),
                    ),
                    const SizedBox(width: 12),
                    _SalesTypeButton(
                      label: 'Delivery (External)',
                      isSelected: _salesType == 'external',
                      onTap: () => setState(() => _salesType = 'external'),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              OutlinedButton.icon(
                onPressed: _selectStartDate,
                icon: const Icon(Icons.calendar_today, size: 18),
                label: Text(_startDate != null
                    ? DateFormat('MMM d, yyyy').format(_startDate!)
                    : 'Start Date'),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child:
                    Text('to', style: TextStyle(fontWeight: FontWeight.w500)),
              ),
              OutlinedButton.icon(
                onPressed: _selectEndDate,
                icon: const Icon(Icons.calendar_today, size: 18),
                label: Text(_endDate != null
                    ? DateFormat('MMM d, yyyy').format(_endDate!)
                    : 'End Date'),
              ),
              const SizedBox(width: 16),
              IconButton(
                onPressed: _fetchReport,
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh Data',
              ),
            ],
          ),
          const SizedBox(height: 24),

          // --- Summary Cards ---
          if (_isLoading)
            const Center(
                child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator()))
          else
            Row(
              children: [
                Expanded(
                    child: _StatCard(
                        title: 'Total Sales',
                        value:
                            '₱${(summary['total_sales'] as num).toStringAsFixed(2)}',
                        icon: Icons.attach_money,
                        color: Colors.green)),
                const SizedBox(width: 16),
                Expanded(
                    child: _StatCard(
                        title: 'Total Orders (Completed)',
                        value: '${summary['total_orders']}',
                        icon: Icons.receipt_long,
                        color: Colors.blue)),
                const SizedBox(width: 16),
                Expanded(
                    child: _StatCard(
                        title: 'Avg. Order Value',
                        value:
                            '₱${(summary['avg_order_value'] as num).toStringAsFixed(2)}',
                        icon: Icons.calculate,
                        color: Colors.orange)),
                const SizedBox(width: 16),
                Expanded(
                    child: _StatCard(
                        title: 'Items Sold',
                        value: '${summary['total_items']}',
                        icon: Icons.shopping_cart,
                        color: Colors.purple)),
              ],
            ),

          const SizedBox(height: 24),

          // --- Transactions Table ---
          if (!_isLoading) _buildSalesTable(),
        ],
      ),
    );
  }

  Widget _buildSalesTable() {
    if (_filteredTransactions.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Text('No transactions found for this period.',
              style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: const Row(
              children: [
                Expanded(flex: 2, child: _Header('Receipt #')),
                Expanded(flex: 2, child: _Header('Date & Time')),
                Expanded(flex: 2, child: _Header('Staff')),
                Expanded(flex: 1, child: _Header('Items')),
                Expanded(flex: 2, child: _Header('Source')),
                Expanded(flex: 2, child: _Header('Status')),
                Expanded(flex: 2, child: _Header('Payment')),
                Expanded(flex: 2, child: _Header('Amount')),
              ],
            ),
          ),
          // List
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _filteredTransactions.length,
            separatorBuilder: (_, __) =>
                Divider(height: 1, color: Colors.grey.shade200),
            itemBuilder: (context, index) {
              final txn = _filteredTransactions[index];
              final date = DateTime.parse(txn['order_date']).toLocal();
              final amount = (txn['total_amount'] as num).toDouble();
              final staff = txn['employee_name'] ?? 'Unknown';
              final source = txn['order_source'].toString().capitalize();

              Color sourceColor = Colors.blue;
              if (source.toLowerCase().contains('grab')) {
                sourceColor = Colors.green;
              }
              if (source.toLowerCase().contains('panda')) {
                sourceColor = Colors.pink;
              }

              final status = (txn['current_status'] ?? 'completed')
                  .toString()
                  .toUpperCase();
              Color statusColor = Colors.green;
              if (status == 'PENDING') statusColor = Colors.orange;
              if (status == 'CANCELLED') statusColor = Colors.red;

              return Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(
                        flex: 2,
                        child: Text('#${txn['receipt_number'] ?? '---'}',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold))),
                    Expanded(
                        flex: 2,
                        child: Text(DateFormat('MMM d, h:mm a').format(date))),
                    Expanded(flex: 2, child: Text(staff)),
                    Expanded(flex: 1, child: Text('${txn['item_count']}')),
                    Expanded(
                        flex: 2,
                        child: Text(source,
                            style: TextStyle(
                                color: sourceColor,
                                fontWeight: FontWeight.w600))),
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                          border:
                              Border.all(color: statusColor.withOpacity(0.3)),
                        ),
                        child: Text(status,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: statusColor,
                                fontSize: 11,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                    Expanded(
                        flex: 2, child: Text(txn['payment_method'] ?? 'Cash')),
                    Expanded(
                        flex: 2,
                        child: Text('₱${amount.toStringAsFixed(2)}',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold))),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// --- Helpers ---
class _Header extends StatelessWidget {
  final String text;
  const _Header(this.text);
  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(fontWeight: FontWeight.bold));
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }
}

// (Keep your _SalesTypeButton and _StatCard classes exactly as they were in your file)
class _SalesTypeButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  const _SalesTypeButton(
      {required this.label, required this.isSelected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor:
            isSelected ? Colors.white : Theme.of(context).primaryColor,
        backgroundColor:
            isSelected ? Theme.of(context).primaryColor : Colors.transparent,
        side: BorderSide(color: Theme.of(context).primaryColor),
      ),
      child: Text(label),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  const _StatCard(
      {required this.title,
      required this.value,
      required this.icon,
      required this.color});
  @override
  Widget build(BuildContext context) {
    return Card(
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
                child: Icon(icon, color: color, size: 24)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value,
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: color)),
                  Text(title,
                      style:
                          TextStyle(fontSize: 14, color: Colors.grey.shade600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
