import 'package:drink_your_wine_pos/services/supabase_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';
import 'employee_report.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _selectedReport = 'sales';
  final String _salesType = 'internal';
  DateTime? _startDate;
  DateTime? _endDate;

  // Sales Data
  Map<String, dynamic>? _salesReportData;
  bool _isLoadingReport = false;

  // Inventory Data
  Map<String, dynamic>? _inventoryReportData;
  bool _isLoadingInventory = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = now;
    _fetchSalesReport();
  }

  void _refreshCurrentTab() {
    if (_selectedReport == 'sales') {
      _fetchSalesReport();
    } else if (_selectedReport == 'inventory') {
      _fetchInventoryReport();
    }
  }

  Future<void> _fetchSalesReport() async {
    if (_startDate == null || _endDate == null) return;
    setState(() => _isLoadingReport = true);
    try {
      final data = await SupabaseService.instance.getSalesReport(
        startDate: _startDate!,
        endDate: _endDate!,
      );
      if (mounted) {
        setState(() {
          _salesReportData = data;
          _isLoadingReport = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingReport = false);
      }
    }
  }

  Future<void> _fetchInventoryReport() async {
    setState(() => _isLoadingInventory = true);
    try {
      final data = await SupabaseService.instance.getInventoryReport();
      if (mounted) {
        setState(() {
          _inventoryReportData = data;
          _isLoadingInventory = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingInventory = false);
      }
    }
  }

  Future<void> _selectStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(picked)) {
          _endDate = picked;
        }
      });
      _refreshCurrentTab();
    }
  }

  Future<void> _selectEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? DateTime.now(),
      firstDate: _startDate ?? DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _endDate = picked;
      });
      _refreshCurrentTab();
    }
  }

  void _exportReport() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Exporting report...'), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          const CompactSideBar(currentRoute: '/reports'),
          Expanded(
            child: Column(
              children: [
                const PageHeader(title: 'Reports'),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // HEADER CONTROLS
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  _ReportTypeButton(
                                    label: 'Sales Report',
                                    icon: Icons.trending_up,
                                    isSelected: _selectedReport == 'sales',
                                    onTap: () {
                                      setState(() => _selectedReport = 'sales');
                                      if (_salesReportData == null) {
                                        _fetchSalesReport();
                                      }
                                    },
                                  ),
                                  const SizedBox(width: 12),
                                  _ReportTypeButton(
                                    label: 'Inventory Report',
                                    icon: Icons.inventory_2,
                                    isSelected: _selectedReport == 'inventory',
                                    onTap: () {
                                      setState(
                                          () => _selectedReport = 'inventory');
                                      _fetchInventoryReport();
                                    },
                                  ),
                                  const SizedBox(width: 12),
                                  _ReportTypeButton(
                                    label: 'Employee Report',
                                    icon: Icons.people,
                                    isSelected: _selectedReport == 'employees',
                                    onTap: () => setState(
                                        () => _selectedReport = 'employees'),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 24),

                            // Date Pickers
                            OutlinedButton.icon(
                              onPressed: _selectStartDate,
                              icon: const Icon(Icons.calendar_today, size: 18),
                              label: Text(_startDate != null
                                  ? DateFormat('MMM d, yyyy')
                                      .format(_startDate!)
                                  : 'Start Date'),
                              style: OutlinedButton.styleFrom(
                                  foregroundColor:
                                      Theme.of(context).primaryColor,
                                  side: BorderSide(
                                      color: Theme.of(context).primaryColor)),
                            ),
                            const SizedBox(width: 8),
                            const Text('to',
                                style: TextStyle(fontWeight: FontWeight.w500)),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: _selectEndDate,
                              icon: const Icon(Icons.calendar_today, size: 18),
                              label: Text(_endDate != null
                                  ? DateFormat('MMM d, yyyy').format(_endDate!)
                                  : 'End Date'),
                              style: OutlinedButton.styleFrom(
                                  foregroundColor:
                                      Theme.of(context).primaryColor,
                                  side: BorderSide(
                                      color: Theme.of(context).primaryColor)),
                            ),
                            const SizedBox(width: 16),
                            ElevatedButton.icon(
                              onPressed: _exportReport,
                              icon: const Icon(Icons.file_download, size: 20),
                              label: const Text('Export'),
                              style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      Theme.of(context).primaryColor,
                                  foregroundColor: Colors.white),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // REPORT CONTENT
                        if (_selectedReport == 'sales') ...[
                          _buildSalesSummaryCards(),
                          const SizedBox(height: 24),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 2, child: _buildSalesTable()),
                              const SizedBox(width: 24),
                              Expanded(flex: 1, child: _buildTopSelling()),
                            ],
                          ),
                        ] else if (_selectedReport == 'inventory') ...[
                          _buildInventorySummaryCards(),
                          const SizedBox(height: 24),
                          _buildInventoryTable(),
                        ] else if (_selectedReport == 'employees') ...[
                          EmployeeReport(
                              startDate: _startDate, endDate: _endDate),
                        ],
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

  // SALES WIDGETS

  Widget _buildTopSelling() {
    if (_isLoadingReport) {
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: SizedBox(
          height: 500,
          child: Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).primaryColor,
              ),
            ),
          ),
        ),
      );
    }

    final topProducts = (_salesReportData?['top_products'] as List?) ?? [];
    if (topProducts.isEmpty) return const SizedBox.shrink();

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Top Selling Products',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ...topProducts.map((item) {
              final name = item['product_name'] ?? 'Unknown';
              final qty = item['total_quantity'] ?? 0;
              final revenue = (item['total_revenue'] as num? ?? 0).toDouble();
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8)),
                      child: const Icon(Icons.star,
                          color: Colors.orange, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 16))),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('$qty sold',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        Text('₱${revenue.toStringAsFixed(2)}',
                            style: TextStyle(
                                color: Colors.grey.shade600, fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSalesSummaryCards() {
    if (_isLoadingReport) {
      return SizedBox(
        height: 120,
        child: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(
              Theme.of(context).primaryColor,
            ),
          ),
        ),
      );
    }

    final totalSales = _salesReportData?['total_sales'] ?? 0;
    final totalOrders = _salesReportData?['total_orders'] ?? 0;
    final avgOrder = _salesReportData?['average_order_value'] ?? 0;
    final totalItems = _salesReportData?['total_items_sold'] ?? 0;

    return Row(
      children: [
        Expanded(
            child: _StatCard(
                title: 'Total Sales',
                value: '₱${totalSales.toStringAsFixed(2)}',
                icon: Icons.attach_money,
                color: Colors.green)),
        const SizedBox(width: 16),
        Expanded(
            child: _StatCard(
                title: 'Total Orders',
                value: '$totalOrders',
                icon: Icons.receipt_long,
                color: Colors.blue)),
        const SizedBox(width: 16),
        Expanded(
            child: _StatCard(
                title: 'Avg. Order Value',
                value: '₱${avgOrder.toStringAsFixed(2)}',
                icon: Icons.calculate,
                color: Colors.orange)),
        const SizedBox(width: 16),
        Expanded(
            child: _StatCard(
                title: 'Total Items Sold',
                value: '$totalItems',
                icon: Icons.shopping_cart,
                color: Colors.purple)),
      ],
    );
  }

  Widget _buildSalesTable() {
    final orders = (_salesReportData?['orders'] as List?) ?? [];

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          // Table Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12))),
            child: const Row(
              children: [
                Expanded(
                    flex: 2,
                    child: Text('Order No.',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                Expanded(
                    flex: 2,
                    child: Text('Date',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                Expanded(
                    flex: 2,
                    child: Text('Employee',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                Expanded(
                    flex: 2,
                    child: Text('Type',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                Expanded(
                    flex: 2,
                    child: Text('Amount',
                        style: TextStyle(fontWeight: FontWeight.bold))),
              ],
            ),
          ),
          // Table Body with fixed height and scrolling
          SizedBox(
            height: 500,
            child: _isLoadingReport
                ? Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Theme.of(context).primaryColor,
                      ),
                    ),
                  )
                : orders.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.receipt_long_outlined,
                                  size: 64, color: Colors.grey.shade300),
                              const SizedBox(height: 16),
                              Text(
                                'No sales found for this period.',
                                style: TextStyle(
                                    color: Colors.grey.shade500, fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: orders.length,
                        separatorBuilder: (context, index) =>
                            Divider(height: 1, color: Colors.grey.shade200),
                        itemBuilder: (context, index) {
                          final sale = orders[index];
                          final receipt =
                              'RCPT-${sale['receipt_number'].toString().padLeft(6, '0')}';
                          final date = DateFormat('MMM d, h:mm a')
                              .format(DateTime.parse(sale['order_date']));
                          final amount =
                              (sale['total_amount'] as num).toDouble();

                          return Padding(
                            padding: const EdgeInsets.all(20),
                            child: Row(
                              children: [
                                Expanded(
                                    flex: 2,
                                    child: Text(receipt,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600))),
                                Expanded(flex: 2, child: Text(date)),
                                Expanded(
                                    flex: 2,
                                    child: Text(
                                        sale['employee_name'] ?? 'Unknown')),
                                Expanded(
                                    flex: 2,
                                    child: Text(
                                        sale['order_source'] ?? 'in_store')),
                                Expanded(
                                    flex: 2,
                                    child: Text('₱${amount.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600))),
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

  // INVENTORY WIDGETS

  Widget _buildInventorySummaryCards() {
    if (_isLoadingInventory) {
      return SizedBox(
        height: 120,
        child: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(
              Theme.of(context).primaryColor,
            ),
          ),
        ),
      );
    }

    final totalItems = _inventoryReportData?['total_items'] ?? 0;
    final lowStock = _inventoryReportData?['low_stock'] ?? 0;
    final outOfStock = _inventoryReportData?['out_of_stock'] ?? 0;
    final totalValue =
        (_inventoryReportData?['total_value'] as num? ?? 0).toDouble();

    return Row(
      children: [
        Expanded(
            child: _StatCard(
                title: 'Total Items',
                value: '$totalItems',
                icon: Icons.inventory,
                color: Colors.blue)),
        const SizedBox(width: 16),
        Expanded(
            child: _StatCard(
                title: 'Low Stock',
                value: '$lowStock',
                icon: Icons.warning,
                color: Colors.orange)),
        const SizedBox(width: 16),
        Expanded(
            child: _StatCard(
                title: 'Out of Stock',
                value: '$outOfStock',
                icon: Icons.error,
                color: Colors.red)),
        const SizedBox(width: 16),
        Expanded(
            child: _StatCard(
                title: 'Total Value',
                value: '₱${totalValue.toStringAsFixed(2)}',
                icon: Icons.account_balance_wallet,
                color: Colors.green)),
      ],
    );
  }

  Widget _buildInventoryTable() {
    final items = (_inventoryReportData?['inventory'] as List?) ?? [];

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          // Table Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12))),
            child: const Row(
              children: [
                Expanded(
                    flex: 3,
                    child: Text('Product Name',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                Expanded(
                    flex: 2,
                    child: Text('Current Stock',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                Expanded(
                    flex: 2,
                    child: Text('Avg Cost',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                Expanded(
                    flex: 2,
                    child: Text('Status',
                        style: TextStyle(fontWeight: FontWeight.bold))),
              ],
            ),
          ),
          // Table Body with fixed height and scrolling
          SizedBox(
            height: 500,
            child: _isLoadingInventory
                ? Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Theme.of(context).primaryColor,
                      ),
                    ),
                  )
                : items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.inventory_2_outlined,
                                  size: 64, color: Colors.grey.shade300),
                              const SizedBox(height: 16),
                              Text(
                                'No inventory items found.',
                                style: TextStyle(
                                    color: Colors.grey.shade500, fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (context, index) =>
                            Divider(height: 1, color: Colors.grey.shade200),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final name = item['item_name'];
                          final unit = item['unit_symbol'] ?? '';
                          final current =
                              (item['quantity_in_stock'] as num).toDouble();
                          final cost = (item['unit_cost'] as num).toDouble();
                          final status = item['status'];

                          Color statusColor = Colors.green;
                          if (status == 'Low Stock')
                            statusColor = Colors.orange;
                          if (status == 'Out of Stock')
                            statusColor = Colors.red;

                          return Padding(
                            padding: const EdgeInsets.all(20),
                            child: Row(
                              children: [
                                Expanded(
                                    flex: 3,
                                    child: Text(name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600))),
                                Expanded(
                                    flex: 2,
                                    child: Text(
                                        '${current.toStringAsFixed(0)} $unit',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold))),
                                Expanded(
                                    flex: 2,
                                    child: Text('₱${cost.toStringAsFixed(2)}')),
                                Expanded(
                                    flex: 2,
                                    child: Text(status,
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: statusColor))),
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

// Shared Widgets

class _ReportTypeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  const _ReportTypeButton(
      {required this.label,
      required this.icon,
      required this.isSelected,
      required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? Theme.of(context).primaryColor : Colors.grey.shade100,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              Icon(icon,
                  color: isSelected ? Colors.white : Colors.grey.shade700,
                  size: 20),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      color: isSelected ? Colors.white : Colors.grey.shade700,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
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
