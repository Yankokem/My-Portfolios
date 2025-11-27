import 'package:flutter/material.dart';
import 'package:drink_your_wine_pos/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';

class AddEmployeeScreen extends StatefulWidget {
  const AddEmployeeScreen({super.key});

  @override
  State<AddEmployeeScreen> createState() => _AddEmployeeScreenState();
}

class _AddEmployeeScreenState extends State<AddEmployeeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _contactController = TextEditingController();

  // Default role
  String selectedRole = 'staff';
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  void _saveEmployee() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final contactValue = _contactController.text.trim();

    setState(() => _isLoading = true);

    try {
      // Call the service
      await SupabaseService.instance.createNewUser(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        role: selectedRole, // This is now guaranteed lowercase
        contact: contactValue.isEmpty ? null : contactValue,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Employee added successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        // Return 'true' to tell the list to refresh
        Navigator.pop(context, true);
      }
    } catch (e) {
      String errorMessage = 'An unknown error occurred.';

      if (e is FunctionException) {
        final details = e.details;
        if (details is Map && details['error'] != null) {
          errorMessage = details['error'].toString();

          // Friendly error messages
          if (errorMessage.contains(
              'A user with this email address has already been registered')) {
            errorMessage = 'This email address has already been registered.';
          } else if (errorMessage
              .contains('This contact number is already in use.')) {
            errorMessage = 'This contact number is already in use.';
          }
        } else if (e.details != null) {
          errorMessage = e.details.toString();
        }
      } else {
        errorMessage = e.toString();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Row(
        children: [
          const CompactSideBar(currentRoute: '/employees'),
          Expanded(
            child: Column(
              children: [
                const PageHeader(title: 'Add Employee'),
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
                            // Left Column - Personal Info
                            Expanded(
                              child: Card(
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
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
                                            val == null || val.trim().isEmpty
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
                                            val == null || val.trim().isEmpty
                                                ? 'Required'
                                                : null,
                                      ),
                                      const SizedBox(height: 20),
                                      TextFormField(
                                        controller: _contactController,
                                        decoration: const InputDecoration(
                                            labelText: 'Contact Number',
                                            prefixIcon: Icon(Icons.phone),
                                            hintText: '09171234567'),
                                        keyboardType: TextInputType.phone,
                                        validator: (val) {
                                          if (val == null || val.trim().isEmpty) {
                                            return 'Required';
                                          }
                                          if (val.length < 11) {
                                            return 'Must be at least 11 digits';
                                          }
                                          return null;
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 24),

                            // Right Column - Account Info
                            Expanded(
                              child: Column(
                                children: [
                                  Card(
                                    elevation: 2,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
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

                                          // Email
                                          TextFormField(
                                            controller: _emailController,
                                            decoration: const InputDecoration(
                                                labelText: 'Email',
                                                prefixIcon:
                                                    Icon(Icons.email_outlined)),
                                            keyboardType:
                                                TextInputType.emailAddress,
                                            validator: (val) {
                                              if (val == null ||
                                                  val.trim().isEmpty) {
                                                return 'Required';
                                              }
                                              if (!val.contains('@')) {
                                                return 'Invalid email';
                                              }
                                              return null;
                                            },
                                          ),
                                          const SizedBox(height: 20),

                                          // Password
                                          TextFormField(
                                            controller: _passwordController,
                                            obscureText: _obscurePassword,
                                            decoration: InputDecoration(
                                              labelText: 'Password',
                                              prefixIcon:
                                                  const Icon(Icons.lock),
                                              suffixIcon: IconButton(
                                                icon: Icon(_obscurePassword
                                                    ? Icons.visibility_off
                                                    : Icons.visibility),
                                                onPressed: () => setState(() =>
                                                    _obscurePassword =
                                                        !_obscurePassword),
                                              ),
                                            ),
                                            validator: (val) =>
                                                (val == null || val.length < 6)
                                                    ? 'Min 6 characters'
                                                    : null,
                                          ),
                                          const SizedBox(height: 20),

                                          // Confirm Password
                                          TextFormField(
                                            controller:
                                                _confirmPasswordController,
                                            obscureText:
                                                _obscureConfirmPassword,
                                            decoration: InputDecoration(
                                              labelText: 'Confirm Password',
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
                                            validator: (val) =>
                                                val != _passwordController.text
                                                    ? 'Passwords do not match'
                                                    : null,
                                          ),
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
                                              : () => Navigator.pop(context),
                                          style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 20),
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8))),
                                          child: const Text('Cancel',
                                              style: TextStyle(fontSize: 16)),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed:
                                              _isLoading ? null : _saveEmployee,
                                          style: ElevatedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 20),
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8))),
                                          child: _isLoading
                                              ? const SizedBox(
                                                  height: 20,
                                                  width: 20,
                                                  child:
                                                      CircularProgressIndicator(
                                                          color: Colors.white))
                                              : const Text('Add Employee',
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

// Helper Widgets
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
  const _RoleOption(
      {required this.label,
      required this.icon,
      required this.color,
      required this.isSelected,
      required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(16),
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
