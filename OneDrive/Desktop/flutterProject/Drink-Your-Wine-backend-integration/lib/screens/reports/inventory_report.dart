import 'package:flutter/material.dart';

class InventoryReport extends StatelessWidget {
  final DateTime? startDate;
  final DateTime? endDate;

  const InventoryReport({
    super.key,
    this.startDate,
    this.endDate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildInventorySummaryCards(),
        const SizedBox(height: 24),
        _buildInventoryTable(),
      ],
    );
  }

  Widget _buildInventorySummaryCards() {
    return const Row(
      children: [
        Expanded(
            child: _StatCard(
                title: 'Total Items',
                value: '48',
                icon: Icons.inventory,
                color: Colors.blue)),
        SizedBox(width: 16),
        Expanded(
            child: _StatCard(
                title: 'Low Stock',
                value: '6',
                icon: Icons.warning,
                color: Colors.orange)),
        SizedBox(width: 16),
        Expanded(
            child: _StatCard(
                title: 'Out of Stock',
                value: '2',
                icon: Icons.error,
                color: Colors.red)),
        SizedBox(width: 16),
        Expanded(
            child: _StatCard(
                title: 'Total Value',
                value: '₱124,500.00',
                icon: Icons.account_balance_wallet,
                color: Colors.green)),
      ],
    );
  }

  Widget _buildInventoryTable() {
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
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    'Product Name',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Stock-In (pcs)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Current Stock (pcs)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Price',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Status',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Table Content
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 6,
            separatorBuilder: (context, index) => Divider(
              height: 1,
              color: Colors.grey.shade200,
            ),
            itemBuilder: (context, index) {
              final inventoryData = [
                {
                  'name': 'Espresso Beans',
                  'stockIn': '100',
                  'current': '25',
                  'price': '₱850.00',
                  'status': 'Low Stock',
                  'statusColor': Colors.orange
                },
                {
                  'name': 'Arabica Beans',
                  'stockIn': '200',
                  'current': '150',
                  'price': '₱1,200.00',
                  'status': 'In Stock',
                  'statusColor': Colors.green
                },
                {
                  'name': 'Whole Milk',
                  'stockIn': '100',
                  'current': '50',
                  'price': '₱280.00',
                  'status': 'Low Stock',
                  'statusColor': Colors.orange
                },
                {
                  'name': 'Sugar',
                  'stockIn': '50',
                  'current': '10',
                  'price': '₱85.00',
                  'status': 'Low Stock',
                  'statusColor': Colors.orange
                },
                {
                  'name': 'Paper Cups (M)',
                  'stockIn': '500',
                  'current': '0',
                  'price': '₱2.50',
                  'status': 'Out of Stock',
                  'statusColor': Colors.red
                },
                {
                  'name': 'Chocolate Syrup',
                  'stockIn': '120',
                  'current': '80',
                  'price': '₱320.00',
                  'status': 'In Stock',
                  'statusColor': Colors.green
                },
              ];

              final item = inventoryData[index];
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        item['name'] as String,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        item['stockIn'] as String,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        item['current'] as String,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        item['price'] as String,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        item['status'] as String,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: item['statusColor'] as Color,
                        ),
                      ),
                    ),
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
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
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
