import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/supabase_service.dart';
import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _data = {};

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      final data = await SupabaseService.instance.getDashboardData();
      if (mounted) {
        setState(() {
          _data = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kpi = _data['kpi'] ?? {};
    final popular = List<Map<String, dynamic>>.from(_data['popular'] ?? []);
    final pending = List<Map<String, dynamic>>.from(_data['pending'] ?? []);
    final lowStock = List<Map<String, dynamic>>.from(_data['low_stock'] ?? []);

    // Formatters
    final currency = NumberFormat.currency(symbol: '₱', decimalDigits: 2);

    return Scaffold(
      body: Row(
        children: [
          const CompactSideBar(currentRoute: '/dashboard'),
          Expanded(
            child: Column(
              children: [
                const PageHeader(title: 'Dashboard'),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 1. KPI ROW
                              Row(
                                children: [
                                  Expanded(
                                      child: _StatCard(
                                          title: 'Today\'s Sales',
                                          value: currency
                                              .format(kpi['total_sales'] ?? 0),
                                          icon: Icons.trending_up,
                                          color: Colors.green)),
                                  const SizedBox(width: 16),
                                  Expanded(
                                      child: _StatCard(
                                          title: 'Orders',
                                          value: '${kpi['order_count'] ?? 0}',
                                          icon: Icons.receipt_long,
                                          color: Colors.blue)),
                                  const SizedBox(width: 16),
                                  Expanded(
                                      child: _StatCard(
                                          title: 'Revenue',
                                          value: currency.format(
                                              kpi['total_sales'] ??
                                                  0), // Same as sales for now
                                          icon: Icons.account_balance_wallet,
                                          color: Colors.orange)),
                                  const SizedBox(width: 16),
                                  Expanded(
                                      child: _StatCard(
                                          title: 'Avg. Order',
                                          value: currency
                                              .format(kpi['avg_order'] ?? 0),
                                          icon: Icons.attach_money,
                                          color: Colors.purple)),
                                ],
                              ),

                              const SizedBox(height: 24),

                              // 2. MIDDLE ROW (Popular & Ongoing)
                              // Using IntrinsicHeight to force equal height logic if needed,
                              // or just fixed height constraints.
                              SizedBox(
                                height: 400, // Fixed height ensures alignment
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // Popular Items
                                    Expanded(
                                      flex: 1,
                                      child: Card(
                                        elevation: 2,
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12)),
                                        child: Padding(
                                          padding: const EdgeInsets.all(20),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text('Popular Today',
                                                  style: TextStyle(
                                                      fontSize: 20,
                                                      fontWeight:
                                                          FontWeight.bold)),
                                              const SizedBox(height: 16),
                                              if (popular.isEmpty)
                                                const Expanded(
                                                    child: Center(
                                                        child: Text(
                                                            'No sales yet today',
                                                            style: TextStyle(
                                                                color: Colors
                                                                    .grey))))
                                              else
                                                ...popular.map((item) =>
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                              bottom: 12),
                                                      child: _PopularItemTile(
                                                        name: item[
                                                                'product_name'] ??
                                                            'Unknown',
                                                        sales:
                                                            '${item['total_sold']} sold',
                                                        icon: Icons.local_cafe,
                                                        color: Colors.brown,
                                                      ),
                                                    )),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),

                                    // Ongoing Orders (Scrollable List)
                                    Expanded(
                                      flex: 2,
                                      child: Card(
                                        elevation: 2,
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12)),
                                        child: Padding(
                                          padding: const EdgeInsets.all(20),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  const Text('Ongoing Orders',
                                                      style: TextStyle(
                                                          fontSize: 20,
                                                          fontWeight:
                                                              FontWeight.bold)),
                                                  if (pending.isNotEmpty)
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 8,
                                                          vertical: 4),
                                                      decoration: BoxDecoration(
                                                          color: Colors
                                                              .orange.shade100,
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(
                                                                      12)),
                                                      child: Text(
                                                          '${pending.length} Pending',
                                                          style: TextStyle(
                                                              color: Colors
                                                                  .orange
                                                                  .shade800,
                                                              fontSize: 12,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold)),
                                                    )
                                                ],
                                              ),
                                              const SizedBox(height: 16),
                                              Expanded(
                                                child: pending.isEmpty
                                                    ? const Center(
                                                        child: Text(
                                                            'No pending orders',
                                                            style: TextStyle(
                                                                color: Colors
                                                                    .grey)))
                                                    : ListView.separated(
                                                        itemCount:
                                                            pending.length,
                                                        separatorBuilder: (_,
                                                                __) =>
                                                            const Divider(
                                                                height: 16),
                                                        itemBuilder:
                                                            (context, index) {
                                                          final order =
                                                              pending[index];
                                                          final source =
                                                              (order['order_source']
                                                                          as String? ??
                                                                      '')
                                                                  .toString();

                                                          Color statusColor =
                                                              Colors.grey;
                                                          if (source
                                                              .toLowerCase()
                                                              .contains('grab')) {
                                                            statusColor =
                                                                Colors.green;
                                                          }
                                                          if (source
                                                              .toLowerCase()
                                                              .contains(
                                                                  'foodpanda')) {
                                                            statusColor =
                                                                Colors.pink;
                                                          }

                                                          return _RecentOrderItem(
                                                            orderId: order[
                                                                        'order_id']
                                                                    as String? ??
                                                                '',

                                                            // --- NEW: Pass Refresh Callback ---
                                                            onRefresh:
                                                                _fetchData,

                                                            orderNo:
                                                                '#${order['receipt_number']}',
                                                            time: order[
                                                                'time_str'],
                                                            items:
                                                                '${order['item_count']} items',
                                                            amount: currency
                                                                .format(order[
                                                                    'total_amount']),
                                                            status: source,
                                                            statusColor:
                                                                statusColor,
                                                          );
                                                        },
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

                              const SizedBox(height: 24),

                              // 3. LOW STOCK ROW
                              if (lowStock.isNotEmpty)
                                Card(
                                  elevation: 2,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(
                                                Icons.warning_amber_rounded,
                                                color: Colors.orange),
                                            const SizedBox(width: 8),
                                            Text('Low Stock Alert',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleLarge
                                                    ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.bold)),
                                          ],
                                        ),
                                        const SizedBox(height: 16),
                                        Row(
                                          children: lowStock.map((item) {
                                            return Expanded(
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                    right: 16),
                                                child: _LowStockItem(
                                                  name: item['item_name'],
                                                  stock:
                                                      '${item['quantity_in_stock']} ${item['unit_symbol'] ?? ''}',
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ),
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
}

// ... (Keep your _StatCard, _PopularItemTile, _RecentOrderItem, _LowStockItem widgets exactly as they are) ...
// Just ensure you copy them below the main class or keep them in the file.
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
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12))),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(color: Colors.grey[600], fontSize: 14)),
                  const SizedBox(height: 4),
                  Text(value,
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PopularItemTile extends StatelessWidget {
  final String name;
  final String sales;
  final IconData icon;
  final Color color;
  const _PopularItemTile(
      {required this.name,
      required this.sales,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 2),
                Text(sales,
                    style: TextStyle(color: Colors.grey[600], fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentOrderItem extends StatelessWidget {
  final String orderId; // NEW: Required for the update
  final String orderNo;
  final String time;
  final String items;
  final String amount;
  final String status;
  final Color statusColor;
  final VoidCallback onRefresh; // NEW: To reload dashboard after update

  const _RecentOrderItem({
    required this.orderId,
    required this.orderNo,
    required this.time,
    required this.items,
    required this.amount,
    required this.status,
    required this.statusColor,
    required this.onRefresh,
  });

  // Logic to show dialog and call service
  Future<void> _updateStatus(BuildContext context, String newStatus) async {
    // 1. Show Confirmation Dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title:
            Text('${newStatus == 'completed' ? 'Complete' : 'Cancel'} Order?'),
        content: Text(
          'Are you sure you want to mark Order $orderNo as ${newStatus.toUpperCase()}?\n\nThis will update inventory stocks accordingly.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  newStatus == 'completed' ? Colors.green : Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(
                'Yes, ${newStatus == 'completed' ? 'Complete' : 'Cancel'}'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // 2. Perform Update
    try {
      // Show loading snackbar
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Updating order...'),
              duration: Duration(seconds: 1)),
        );
      }

      // Call the service
      await SupabaseService.instance.updateOrderStatus(orderId, newStatus);

      // 3. Refresh the Dashboard to remove the item from the list
      onRefresh();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order marked as $newStatus'),
            backgroundColor:
                newStatus == 'completed' ? Colors.green : Colors.red,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // 1. Order Info
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(orderNo,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 4),
              Text('$time • $items',
                  style: TextStyle(color: Colors.grey[600], fontSize: 14)),
            ],
          ),
        ),

        // 2. Amount & Status Label
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(amount,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 4),
            Text(status,
                style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ],
        ),

        const SizedBox(width: 4),

        // 3. Action Menu (The 3-dot button)
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: Colors.grey),
          onSelected: (value) => _updateStatus(context, value),
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'completed',
              child: Row(
                children: [
                  Icon(Icons.check_circle_outline,
                      color: Colors.green, size: 20),
                  SizedBox(width: 12),
                  Text('Mark Completed'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'cancelled',
              child: Row(
                children: [
                  Icon(Icons.cancel_outlined, color: Colors.red, size: 20),
                  SizedBox(width: 12),
                  Text('Cancel Order'),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LowStockItem extends StatelessWidget {
  final String name;
  final String stock;
  const _LowStockItem({required this.name, required this.stock});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 4),
          Text('Only $stock left',
              style: TextStyle(color: Colors.grey[600], fontSize: 12)),
        ],
      ),
    );
  }
}
