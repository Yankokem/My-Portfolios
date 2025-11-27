import 'package:drink_your_wine_pos/services/supabase_service.dart';
import 'package:flutter/material.dart';

import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';

class EditEmployeeScreen extends StatefulWidget {
  final Map<String, dynamic>? employeeData;

  const EditEmployeeScreen({
    super.key,
    this.employeeData,
  });

  @override
  State<EditEmployeeScreen> createState() => _EditEmployeeScreenState();
}

class _EditEmployeeScreenState extends State<EditEmployeeScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _emailController;
  late TextEditingController _contactController;

  late String _userId; // The UUID for the backend
  late String _displayId; // The "EMP-001" for the UI
  late String selectedRole;

  DateTime? selectedDateHired;
  bool _changePassword = false;
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final employee = widget.employeeData ?? {};

    // 1. Setup Controllers
    _firstNameController =
        TextEditingController(text: employee['first_name'] ?? '');
    _lastNameController =
        TextEditingController(text: employee['last_name'] ?? '');
    _emailController = TextEditingController(text: employee['email'] ?? '');
    _contactController = TextEditingController(text: employee['contact'] ?? '');

    // 2. Setup IDs and Role
    _userId = employee['id'] ?? '';
    selectedRole = (employee['role'] as String? ?? 'staff').toLowerCase();

    // 3. Format Display ID (EMP-001)
    final seq = employee['employee_seq'];
    _displayId = seq != null ? 'EMP-${seq.toString().padLeft(3, '0')}' : '---';

    // 4. Setup Date
    if (employee['created_at'] != null) {
      try {
        selectedDateHired = DateTime.parse(employee['created_at']);
      } catch (e) {
        selectedDateHired = null;
      }
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _contactController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _updateEmployee() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await SupabaseService.instance.updateEmployee(
        userId: _userId,
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        contact: _contactController.text.trim(),
        role: selectedRole,
        password: _changePassword && _newPasswordController.text.isNotEmpty
            ? _newPasswordController.text
            : null,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Employee updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update employee: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // resizeToAvoidBottomInset: false, // Allow scrolling when keyboard opens
      body: Row(
        children: [
          const CompactSideBar(currentRoute: '/employees'),
          Expanded(
            child: Column(
              children: [
                PageHeader(
                  title: 'Edit Employee',
                  actions: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'ID: $_displayId', // Showing formatted ID
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                      tooltip: 'Close',
                    )
                  ],
                ),
                Expanded(
                  child: Container(
                    color: const Color(0xFFF5F5F5),
                    padding: const EdgeInsets.all(32),
                    child: Form(
                      key: _formKey,
                      child: SingleChildScrollView(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Left Column
                            Expanded(
                              child: Card(
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                child: Padding(
                                  padding: const EdgeInsets.all(32),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const _SectionHeader(
                                          title: 'Personal Information',
                                          icon: Icons.person),
                                      const SizedBox(height: 32),
                                      TextFormField(
                                        controller: _firstNameController,
                                        decoration: const InputDecoration(
                                            labelText: 'First Name',
                                            prefixIcon:
                                                Icon(Icons.person_outline)),
                                        validator: (val) =>
                                            val == null || val.isEmpty
                                                ? 'Required'
                                                : null,
                                      ),
                                      const SizedBox(height: 20),
                                      TextFormField(
                                        controller: _lastNameController,
                                        decoration: const InputDecoration(
                                            labelText: 'Last Name',
                                            prefixIcon:
                                                Icon(Icons.person_outline)),
                                        validator: (val) =>
                                            val == null || val.isEmpty
                                                ? 'Required'
                                                : null,
                                      ),
                                      const SizedBox(height: 20),
                                      TextFormField(
                                        controller: _contactController,
                                        decoration: const InputDecoration(
                                            labelText: 'Contact Number',
                                            prefixIcon: Icon(Icons.phone),
                                            hintText: '0917...'),
                                        keyboardType: TextInputType.phone,
                                        // Optional validation
                                      ),
                                      const SizedBox(height: 20),
                                      // Date Hired (Display Only / Non-editable typically)
                                      InputDecorator(
                                        decoration: const InputDecoration(
                                          labelText: 'Date Created',
                                          prefixIcon:
                                              Icon(Icons.calendar_today),
                                          enabled: false,
                                        ),
                                        child: Text(
                                          selectedDateHired == null
                                              ? 'N/A'
                                              : '${selectedDateHired!.year}-${selectedDateHired!.month.toString().padLeft(2, '0')}-${selectedDateHired!.day.toString().padLeft(2, '0')}',
                                          style: TextStyle(
                                              fontSize: 16,
                                              color: Colors.grey.shade600),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 24),
                            // Right Column
                            Expanded(
                              child: Column(
                                children: [
                                  Card(
                                    elevation: 2,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                    child: Padding(
                                      padding: const EdgeInsets.all(32),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const _SectionHeader(
                                              title: 'Account Information',
                                              icon: Icons.lock_outline),
                                          const SizedBox(height: 32),

                                          // Email Read Only
                                          TextFormField(
                                            controller: _emailController,
                                            readOnly: true,
                                            decoration: const InputDecoration(
                                                labelText: 'Email (Read-only)',
                                                prefixIcon: Icon(
                                                    Icons.alternate_email)),
                                            style: const TextStyle(
                                                color: Colors.grey),
                                          ),
                                          const SizedBox(height: 20),

                                          // Password Reset
                                          CheckboxListTile(
                                            value: _changePassword,
                                            onChanged: (val) {
                                              setState(() {
                                                _changePassword = val ?? false;
                                                if (!_changePassword) {
                                                  _newPasswordController
                                                      .clear();
                                                  _confirmPasswordController
                                                      .clear();
                                                }
                                              });
                                            },
                                            title:
                                                const Text('Change Password'),
                                            contentPadding: EdgeInsets.zero,
                                            controlAffinity:
                                                ListTileControlAffinity.leading,
                                          ),
                                          if (_changePassword) ...[
                                            const SizedBox(height: 12),
                                            TextFormField(
                                              controller:
                                                  _newPasswordController,
                                              obscureText: _obscureNewPassword,
                                              decoration: InputDecoration(
                                                labelText: 'New Password',
                                                prefixIcon:
                                                    const Icon(Icons.lock),
                                                suffixIcon: IconButton(
                                                  icon: Icon(_obscureNewPassword
                                                      ? Icons.visibility_off
                                                      : Icons.visibility),
                                                  onPressed: () => setState(() =>
                                                      _obscureNewPassword =
                                                          !_obscureNewPassword),
                                                ),
                                              ),
                                              validator: (val) =>
                                                  _changePassword &&
                                                          (val == null ||
                                                              val.length < 6)
                                                      ? 'Min 6 chars'
                                                      : null,
                                            ),
                                            const SizedBox(height: 20),
                                            TextFormField(
                                              controller:
                                                  _confirmPasswordController,
                                              obscureText:
                                                  _obscureConfirmPassword,
                                              decoration: InputDecoration(
                                                labelText:
                                                    'Confirm New Password',
                                                prefixIcon: const Icon(
                                                    Icons.lock_outline),
                                                suffixIcon: IconButton(
                                                  icon: Icon(
                                                      _obscureConfirmPassword
                                                          ? Icons.visibility_off
                                                          : Icons.visibility),
                                                  onPressed: () => setState(() =>
                                                      _obscureConfirmPassword =
                                                          !_obscureConfirmPassword),
                                                ),
                                              ),
                                              validator: (val) => _changePassword &&
                                                      val !=
                                                          _newPasswordController
                                                              .text
                                                  ? 'Mismatch'
                                                  : null,
                                            ),
                                            const SizedBox(height: 20),
                                          ],

                                          const SizedBox(height: 32),

                                          // Role Selection
                                          const Text('Role',
                                              style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 12),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: _RoleOption(
                                                  label: 'Staff',
                                                  icon: Icons.person,
                                                  color: Colors.blue,
                                                  isSelected:
                                                      selectedRole == 'staff',
                                                  onTap: () => setState(() =>
                                                      selectedRole = 'staff'),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: _RoleOption(
                                                  label: 'Manager',
                                                  icon: Icons.manage_accounts,
                                                  color: Colors.orange,
                                                  isSelected:
                                                      selectedRole == 'manager',
                                                  onTap: () => setState(() =>
                                                      selectedRole = 'manager'),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: _RoleOption(
                                                  label: 'Admin',
                                                  icon: Icons
                                                      .admin_panel_settings,
                                                  color: Colors.purple,
                                                  isSelected:
                                                      selectedRole == 'admin',
                                                  onTap: () => setState(() =>
                                                      selectedRole = 'admin'),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),

                                  // Buttons
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: _isLoading
                                              ? null
                                              : () =>
                                                  Navigator.pop(context, false),
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 20),
                                            shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8)),
                                          ),
                                          child: const Text('Cancel',
                                              style: TextStyle(fontSize: 16)),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed: _isLoading
                                              ? null
                                              : _updateEmployee,
                                          style: ElevatedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 20),
                                            shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8)),
                                          ),
                                          child: _isLoading
                                              ? const SizedBox(
                                                  height: 20,
                                                  width: 20,
                                                  child:
                                                      CircularProgressIndicator(
                                                          color: Colors.white))
                                              : const Text('Update Employee',
                                                  style:
                                                      TextStyle(fontSize: 16)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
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

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: Theme.of(context).primaryColor, size: 24),
        ),
        const SizedBox(width: 12),
        Text(title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

class _RoleOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleOption({
    required this.label,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: isSelected ? color : Colors.grey.shade300,
              width: isSelected ? 2 : 1),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? color : Colors.grey, size: 32),
            const SizedBox(height: 8),
            Text(label,
                style: TextStyle(
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? color : Colors.grey)),
          ],
        ),
      ),
    );
  }
}
