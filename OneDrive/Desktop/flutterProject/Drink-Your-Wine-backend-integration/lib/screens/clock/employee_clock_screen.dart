import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../widgets/clock/clock_forms.dart';
import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';

class EmployeeClockScreen extends StatefulWidget {
  const EmployeeClockScreen({super.key});

  @override
  State<EmployeeClockScreen> createState() => _EmployeeClockScreenState();
}

class _EmployeeClockScreenState extends State<EmployeeClockScreen> {
  late Timer _timer;
  DateTime _currentTime = DateTime.now();

  // Sample employee attendance data - 3 EXAMPLES ONLY!
  final List<Map<String, dynamic>> employees = [
    {
      'user_id': 1,
      'id_number': '000001',
      'name': 'John Doe',
      'time_in': null,
      'time_out': null,
      'hours': '0.0',
      'status': 'Not Clocked In',
      'is_clocked_in': false,
      // Dialog display data for "On Time" status
      'dialog_status': 'On Time ✓',
      'dialog_subtext': 'Right on schedule!',
      'dialog_color': 'green',
      'dialog_icon': 'check_circle',
    },
    {
      'user_id': 2,
      'id_number': '000002',
      'name': 'Jane Smith',
      'time_in': null,
      'time_out': null,
      'hours': '0.0',
      'status': 'Not Clocked In',
      'is_clocked_in': false,
      // Dialog display data for "Late" status
      'dialog_status': 'Late ⚠️',
      'dialog_subtext': 'Arrived after 9:00 AM',
      'dialog_color': 'orange',
      'dialog_icon': 'warning',
    },
    {
      'user_id': 3,
      'id_number': '000003',
      'name': 'Michael Johnson',
      'time_in': '08:45 AM',
      'time_out': null,
      'hours': '3.5',
      'status': 'On Time',
      'is_clocked_in': true,
      // Dialog display data for "Clock Out" status
      'dialog_status': 'Clocking Out',
      'dialog_subtext': 'Ending work shift',
      'dialog_color': 'blue',
      'dialog_icon': 'logout',
    },
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _currentTime = DateTime.now();
        });
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _showClockDialog(Map<String, dynamic> employee, bool isClockIn) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => ClockDialog(
        employee: employee,
        isClockIn: isClockIn,
        onConfirm: (password) {
          setState(() {
            if (isClockIn) {
              employee['time_in'] =
                  DateFormat('hh:mm a').format(DateTime.now());
              employee['is_clocked_in'] = true;
              employee['status'] = 'On Time';
            } else {
              employee['time_out'] =
                  DateFormat('hh:mm a').format(DateTime.now());
              employee['status'] = 'Clocked Out';
              employee['is_clocked_in'] = false;
              employee['hours'] = '8.0';
            }
          });
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isClockIn
                    ? '${employee['name']} clocked in successfully!'
                    : '${employee['name']} clocked out successfully!',
              ),
              backgroundColor: Colors.green,
            ),
          );
        },
      ),
    );
  }

  void _showForceClockOutDialog(Map<String, dynamic> employee) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => ForceClockOutDialog(
        employee: employee,
        onConfirm: (password) {
          setState(() {
            employee['time_out'] = DateFormat('hh:mm a').format(DateTime.now());
            employee['status'] = 'Clocked Out';
            employee['is_clocked_in'] = false;
            employee['hours'] = '8.0';
          });
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text('${employee['name']} force clocked out successfully!'),
              backgroundColor: Colors.orange,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Row(
        children: [
          const CompactSideBar(currentRoute: '/clock'),
          Expanded(
            child: Column(
              children: [
                const PageHeader(title: 'Employee Clock'),

                // Big Time and Date Card
                Container(
                  margin: const EdgeInsets.all(24),
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Theme.of(context).primaryColor,
                        Theme.of(context).primaryColor.withValues(alpha: 0.8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.access_time,
                        size: 48,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 24),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormat('hh:mm:ss a').format(_currentTime),
                            style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('EEEE, MMMM dd, yyyy')
                                .format(_currentTime),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w500,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Employee Table
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(12),
                                topRight: Radius.circular(12),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Expanded(flex: 1, child: _TableHeader('ID')),
                                Expanded(flex: 2, child: _TableHeader('Name')),
                                Expanded(
                                    flex: 1, child: _TableHeader('Time In')),
                                Expanded(
                                    flex: 1, child: _TableHeader('Time Out')),
                                Expanded(flex: 1, child: _TableHeader('Hours')),
                                Expanded(
                                    flex: 1, child: _TableHeader('Status')),
                                Expanded(
                                    flex: 2, child: _TableHeader('Actions')),
                              ],
                            ),
                          ),
                          Expanded(
                            child: ListView.separated(
                              itemCount: employees.length,
                              separatorBuilder: (context, index) => Divider(
                                height: 1,
                                color: Colors.grey.shade200,
                              ),
                              itemBuilder: (context, index) {
                                final employee = employees[index];
                                return _buildEmployeeRow(employee);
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
        ],
      ),
    );
  }

  Widget _buildEmployeeRow(Map<String, dynamic> employee) {
    Color statusColor = Colors.grey;
    if (employee['status'] == 'On Time') statusColor = Colors.green;
    if (employee['status'] == 'Late') statusColor = Colors.orange;
    if (employee['status'] == 'Clocked Out') statusColor = Colors.blue;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child:
                _TableCell(employee['id_number'], fontWeight: FontWeight.bold),
          ),
          Expanded(
            flex: 2,
            child: _TableCell(employee['name'], fontWeight: FontWeight.w600),
          ),
          Expanded(
            flex: 1,
            child: _TableCell(employee['time_in'] ?? '--'),
          ),
          Expanded(
            flex: 1,
            child: _TableCell(employee['time_out'] ?? '--'),
          ),
          Expanded(
            flex: 1,
            child: _TableCell('${employee['hours']} hrs',
                fontWeight: FontWeight.w600),
          ),
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                employee['status'],
                style: TextStyle(
                  color: statusColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: employee['is_clocked_in']
                        ? null
                        : () => _showClockDialog(employee, true),
                    icon: const Icon(Icons.login, size: 14),
                    label: const Text('In', style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade300,
                      disabledForegroundColor: Colors.grey.shade600,
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 8),
                      minimumSize: Size.zero,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: !employee['is_clocked_in']
                        ? null
                        : () => _showClockDialog(employee, false),
                    icon: const Icon(Icons.logout, size: 14),
                    label: const Text('Out', style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade300,
                      disabledForegroundColor: Colors.grey.shade600,
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 8),
                      minimumSize: Size.zero,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: !employee['is_clocked_in']
                      ? null
                      : () => _showForceClockOutDialog(employee),
                  icon: const Icon(Icons.exit_to_app, size: 18),
                  tooltip: 'Force Clock Out',
                  color: Colors.red,
                  disabledColor: Colors.grey.shade400,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
              ],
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }
}

class _TableCell extends StatelessWidget {
  final String text;
  final FontWeight fontWeight;

  const _TableCell(this.text, {this.fontWeight = FontWeight.normal});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: fontWeight,
        ),
      ),
    );
  }
}
