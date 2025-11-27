import 'package:flutter/material.dart';

class EmployeeReport extends StatelessWidget {
  final DateTime? startDate;
  final DateTime? endDate;

  const EmployeeReport({
    super.key,
    this.startDate,
    this.endDate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildEmployeeSummaryCards(),
        const SizedBox(height: 24),
        _buildEmployeeTable(),
      ],
    );
  }

  Widget _buildEmployeeSummaryCards() {
    return const Row(
      children: [
        Expanded(
            child: _StatCard(
                title: 'Total Employees',
                value: '24',
                icon: Icons.people,
                color: Colors.blue)),
        SizedBox(width: 16),
        Expanded(
            child: _StatCard(
                title: 'Total Sales',
                value: '₱45,280',
                icon: Icons.trending_up,
                color: Colors.green)),
        SizedBox(width: 16),
        Expanded(
            child: _StatCard(
                title: 'Avg. Sales/Employee',
                value: '₱1,887',
                icon: Icons.person,
                color: Colors.orange)),
        SizedBox(width: 16),
        Expanded(
            child: _StatCard(
                title: 'Total Hours',
                value: '192',
                icon: Icons.access_time,
                color: Colors.purple)),
      ],
    );
  }

  Widget _buildEmployeeTable() {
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
                  flex: 2,
                  child: Text(
                    'Employee Name',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Position',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Text(
                    'Orders',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Total Sales',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Text(
                    'Hours',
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
              final employeeData = [
                {
                  'name': 'John Doe',
                  'position': 'Cashier',
                  'orders': '45',
                  'sales': '₱12,450.00',
                  'hours': '8.5'
                },
                {
                  'name': 'Jane Smith',
                  'position': 'Barista',
                  'orders': '38',
                  'sales': '₱9,680.00',
                  'hours': '8.0'
                },
                {
                  'name': 'Alice Johnson',
                  'position': 'Server',
                  'orders': '32',
                  'sales': '₱7,280.00',
                  'hours': '7.5'
                },
                {
                  'name': 'Bob Wilson',
                  'position': 'Cashier',
                  'orders': '28',
                  'sales': '₱6,520.00',
                  'hours': '8.0'
                },
                {
                  'name': 'Carol Brown',
                  'position': 'Barista',
                  'orders': '24',
                  'sales': '₱5,890.00',
                  'hours': '6.5'
                },
                {
                  'name': 'Dave Miller',
                  'position': 'Server',
                  'orders': '20',
                  'sales': '₱3,460.00',
                  'hours': '6.0'
                },
              ];

              final employee = employeeData[index];
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(
                        employee['name'] as String,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        employee['position'] as String,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    Expanded(
                      flex: 1,
                      child: Text(
                        employee['orders'] as String,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        employee['sales'] as String,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 1,
                      child: Text(
                        employee['hours'] as String,
                        style: const TextStyle(fontSize: 14),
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