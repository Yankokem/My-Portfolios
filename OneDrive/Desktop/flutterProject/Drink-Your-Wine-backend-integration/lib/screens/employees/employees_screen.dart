import 'package:drink_your_wine_pos/services/supabase_service.dart';
import 'package:drink_your_wine_pos/widgets/employees/activity_log_tab.dart';
import 'package:flutter/material.dart';

// import 'package:drink_your_wine_pos/utils/string_extensions.dart';

import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  String selectedTab = 'Employees';
  String searchQuery = '';
  String sortBy = 'Name';

  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _realEmployees = [];

  @override
  void initState() {
    super.initState();
    _fetchEmployees();
  }

  Future<void> _fetchEmployees() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Fetch ALL employees (Active and Inactive)
      final employees = await SupabaseService.instance.getEmployees();
      if (mounted) {
        setState(() {
          _realEmployees = employees;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error fetching employees: $e';
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> get filteredEmployees {
    var filtered = _realEmployees.where((employee) {
      final firstName = (employee['first_name'] as String? ?? '').toLowerCase();
      final lastName = (employee['last_name'] as String? ?? '').toLowerCase();
      final fullName = '$firstName $lastName';
      final email = (employee['email'] as String? ?? '').toLowerCase();
      final status =
          (employee['account_status'] as String? ?? '').toLowerCase();
      final search = searchQuery.toLowerCase();

      return fullName.contains(search) ||
          email.contains(search) ||
          status.contains(search);
    }).toList();

    // Sorting Logic
    if (sortBy == 'Name') {
      filtered.sort((a, b) => '${a['first_name'] ?? ''} ${a['last_name'] ?? ''}'
          .compareTo('${b['first_name'] ?? ''} ${b['last_name'] ?? ''}'));
    } else if (sortBy == 'Role') {
      filtered.sort((a, b) =>
          (a['role'] as String? ?? '').compareTo(b['role'] as String? ?? ''));
    } else if (sortBy == 'Email') {
      filtered.sort((a, b) =>
          (a['email'] as String? ?? '').compareTo(a['email'] as String? ?? ''));
    } else if (sortBy == 'Status') {
      filtered.sort((a, b) => (a['account_status'] as String? ?? '')
          .compareTo(b['account_status'] as String? ?? ''));
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          const CompactSideBar(currentRoute: '/employees'),
          Expanded(
            child: Column(
              children: [
                const PageHeader(title: 'Employee Management'),
                Expanded(
                  child: Container(
                    color: const Color(0xFFF5F5F5),
                    child: Column(
                      children: [
                        // Controls Section
                        Container(
                          padding: const EdgeInsets.all(24),
                          color: Colors.white,
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  _TabButton(
                                    label: 'Employees',
                                    isSelected: selectedTab == 'Employees',
                                    onTap: () => setState(
                                        () => selectedTab = 'Employees'),
                                  ),
                                  const SizedBox(width: 16),
                                  _TabButton(
                                    label: 'Attendance',
                                    isSelected: selectedTab == 'Attendance',
                                    onTap: () => setState(
                                        () => selectedTab = 'Attendance'),
                                  ),
                                  const SizedBox(width: 16),
                                  _TabButton(
                                    label: 'Activity Log',
                                    isSelected: selectedTab == 'Activity Log',
                                    onTap: () => setState(
                                        () => selectedTab = 'Activity Log'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      enabled: selectedTab == 'Employees',
                                      decoration: InputDecoration(
                                        hintText: 'Search employees...',
                                        prefixIcon: const Icon(Icons.search),
                                        filled: true,
                                        fillColor: const Color(0xFFF5F5F5),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          borderSide: BorderSide.none,
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 16, vertical: 12),
                                      ),
                                      onChanged: (value) =>
                                          setState(() => searchQuery = value),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF5F5F5),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: DropdownButton<String>(
                                      value: sortBy,
                                      underline: const SizedBox(),
                                      items: ['Name', 'Role', 'Email', 'Status']
                                          .map((String value) {
                                        return DropdownMenuItem<String>(
                                          value: value,
                                          enabled: selectedTab == 'Employees',
                                          child: Text('Sort by: $value'),
                                        );
                                      }).toList(),
                                      onChanged: selectedTab == 'Employees'
                                          ? (value) =>
                                              setState(() => sortBy = value!)
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  ElevatedButton.icon(
                                    onPressed: () async {
                                      final result = await Navigator.pushNamed(
                                          context, '/employees/add');
                                      if (result == true || result == null) {
                                        _fetchEmployees();
                                      }
                                    },
                                    icon: const Icon(Icons.add),
                                    label: const Text('Add Employee'),
                                    style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 24, vertical: 16),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Expanded(child: _buildTabContent()),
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

  Widget _buildTabContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 64),
            const SizedBox(height: 16),
            Text(_errorMessage!,
                style: const TextStyle(fontSize: 16),
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchEmployees,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    switch (selectedTab) {
      case 'Employees':
        return _buildEmployeesTable();
      case 'Attendance':
        return _buildAttendanceView();
      case 'Activity Log':
        return _buildActivityLogView();
      default:
        return _buildEmployeesTable();
    }
  }

  Widget _buildEmployeesTable() {
    if (filteredEmployees.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text('No employees found',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.people,
                    color: Theme.of(context).primaryColor, size: 32),
              ),
              const SizedBox(width: 16),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Employees',
                      style:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text('All registered employees',
                      style: TextStyle(color: Colors.grey, fontSize: 14)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Employees Table
          Expanded(
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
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
                            flex: 1,
                            child: Text('ID',
                                style: TextStyle(fontWeight: FontWeight.bold))),
                        Expanded(
                            flex: 3,
                            child: Text('Name',
                                style: TextStyle(fontWeight: FontWeight.bold))),
                        Expanded(
                            flex: 3,
                            child: Text('Email',
                                style: TextStyle(fontWeight: FontWeight.bold))),
                        Expanded(
                            flex: 2,
                            child: Text('Position',
                                style: TextStyle(fontWeight: FontWeight.bold))),
                        Expanded(
                            flex: 2,
                            child: Text('Contact Number',
                                style: TextStyle(fontWeight: FontWeight.bold))),
                        Expanded(
                            flex: 1,
                            child: Text('Status',
                                style: TextStyle(fontWeight: FontWeight.bold))),
                      ],
                    ),
                  ),

                  // Table Content
                  Expanded(
                    child: ListView.separated(
                      itemCount: filteredEmployees.length,
                      separatorBuilder: (context, index) =>
                          Divider(height: 1, color: Colors.grey.shade200),
                      itemBuilder: (context, index) {
                        final employee = filteredEmployees[index];

                        // --- SAFE DATA MAPPING ---
                        final seq = employee['employee_seq']; // Can be null
                        final displayId = seq != null
                            ? 'EMP-${seq.toString().padLeft(3, '0')}'
                            : '---';

                        final firstName =
                            employee['first_name'] as String? ?? '';
                        final lastName = employee['last_name'] as String? ?? '';
                        final email =
                            employee['email'] as String? ?? 'No Email';
                        final role = employee['role'] as String? ?? 'Staff';
                        final contact = employee['contact'] as String? ?? 'N/A';
                        final status =
                            employee['account_status'] as String? ?? 'active';

                        return _EmployeeRow(
                          displayId: displayId,
                          name: '$firstName $lastName'.trim(),
                          email: email,
                          position: role.capitalize(),
                          contact: contact,
                          status: status,
                          onTap: () async {
                            final result = await Navigator.pushNamed(
                              context,
                              '/employees/profile',
                              arguments: employee,
                            );
                            if (result == true || result == null) {
                              _fetchEmployees();
                            }
                          },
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
    );
  }

  // Placeholder views
  Widget _buildAttendanceView() {
    return const Center(child: Text('Attendance View (Placeholder)'));
  }

  Widget _buildActivityLogView() {
    return const ActivityLogTab(employeeData: null);
  }
}

// --- Helper Widgets ---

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
              width: 3,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected
                ? Theme.of(context).primaryColor
                : Colors.grey.shade600,
          ),
        ),
      ),
    );
  }
}

// --- Updated Row: Accepts String ID ---
class _EmployeeRow extends StatelessWidget {
  final String displayId;
  final String name;
  final String email;
  final String position;
  final String contact;
  final String status;
  final VoidCallback onTap;

  const _EmployeeRow({
    required this.displayId,
    required this.name,
    required this.email,
    required this.position,
    required this.contact,
    required this.status,
    required this.onTap,
  });

  Color _getStatusColor(String status) {
    return status.toLowerCase() == 'active' ? Colors.green : Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              flex: 1,
              child: Text(
                displayId,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(name,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600)),
            ),
            Expanded(
              flex: 3,
              child: Text(email,
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600)),
            ),
            Expanded(
              flex: 2,
              child: Text(position, style: const TextStyle(fontSize: 14)),
            ),
            Expanded(
              flex: 2,
              child: Text(contact, style: const TextStyle(fontSize: 14)),
            ),
            Expanded(
              flex: 1,
              child: Text(
                status.capitalize(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _getStatusColor(status),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
