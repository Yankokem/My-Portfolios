import 'package:flutter/material.dart';
import 'package:drink_your_wine_pos/services/supabase_service.dart';

class ProfileTab extends StatefulWidget {
  final Map<String, dynamic> employeeData;

  const ProfileTab({
    super.key,
    required this.employeeData,
  });

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  late Map<String, dynamic> employee;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    employee = widget.employeeData;
  }

  // --- Logic Helpers ---

  Color getRoleColor() {
    final role = (employee['role'] as String? ?? 'staff').toLowerCase();
    return role == 'admin' ? Colors.purple : Colors.blue;
  }

  IconData getRoleIcon() {
    final role = (employee['role'] as String? ?? 'staff').toLowerCase();
    return role == 'admin' ? Icons.admin_panel_settings : Icons.person;
  }

  String _capitalize(String s) {
    if (s.isEmpty) return '';
    return '${s[0].toUpperCase()}${s.substring(1).toLowerCase()}';
  }

  // --- Actions ---

  void _setEmployeeStatus(String newStatus) {
    final bool isActivating = newStatus == 'active';
    final String actionText = isActivating ? 'Reactivate' : 'Deactivate';

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('$actionText Employee'),
        content: Text(
          'Are you sure you want to $actionText ${employee['first_name']}? \n\n'
          'Their account will be ${isActivating ? 'enabled' : 'disabled'}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _isLoading
                ? null
                : () async {
                    setState(() => _isLoading = true);
                    try {
                      // Call the service
                      await SupabaseService.instance.setEmployeeStatus(
                        userId: employee['id'] as String,
                        status: newStatus,
                      );

                      if (!mounted) return;
                      Navigator.pop(dialogContext); // Close dialog
                      Navigator.pop(context, true); // Close tab & Refresh list

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Employee ${actionText.toLowerCase()}d successfully'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } catch (e) {
                      if (!mounted) return;
                      Navigator.pop(dialogContext);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Failed: $e'),
                          backgroundColor: Theme.of(context).colorScheme.error,
                        ),
                      );
                    } finally {
                      if (mounted) setState(() => _isLoading = false);
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: isActivating ? Colors.green : Colors.red,
              foregroundColor: Colors.white,
            ),
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : Text(actionText),
          ),
        ],
      ),
    );
  }

  void _navigateToEdit() async {
    final result = await Navigator.pushNamed(
      context,
      '/employees/edit',
      arguments: employee,
    );

    // If edit saved successfully, refresh
    if (result == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  String get initials {
    final f = (employee['first_name'] as String? ?? '').isNotEmpty
        ? employee['first_name'][0]
        : '';
    final l = (employee['last_name'] as String? ?? '').isNotEmpty
        ? employee['last_name'][0]
        : '';
    return (f + l).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    // Extract Data
    final role = _capitalize(employee['role'] as String? ?? 'staff');
    final fullName =
        '${employee['first_name'] ?? ''} ${employee['last_name'] ?? ''}'.trim();
    final email = employee['email'] as String? ?? 'No Email';
    final contact = employee['contact'] as String? ?? 'N/A';

    // Status Logic
    final status = employee['account_status'] as String? ?? 'active';
    final bool isActive = status == 'active';

    // Readable ID
    final seq = employee['employee_seq'];
    final displayId =
        seq != null ? 'EMP-${seq.toString().padLeft(3, '0')}' : '---';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- LEFT COLUMN: Profile Card ---
          Expanded(
            flex: 2,
            child: Opacity(
              opacity: isActive ? 1.0 : 0.7,
              child: Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      // Avatar
                      Container(
                        width: 150,
                        height: 150,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: getRoleColor().withOpacity(0.1),
                          border: Border.all(
                            color: getRoleColor(),
                            width: 4,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            initials,
                            style: TextStyle(
                              fontSize: 60,
                              fontWeight: FontWeight.bold,
                              color: getRoleColor(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Name & Email
                      Text(
                        fullName,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        email,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Role Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: getRoleColor().withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              getRoleIcon(),
                              size: 20,
                              color: getRoleColor(),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              role,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: getRoleColor(),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      // Actions
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _navigateToEdit,
                              icon: const Icon(Icons.edit),
                              label: const Text('Edit'),
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _setEmployeeStatus(
                                  isActive ? 'inactive' : 'active'),
                              icon: Icon(isActive
                                  ? Icons.block
                                  : Icons.check_circle_outline),
                              label:
                                  Text(isActive ? 'Deactivate' : 'Reactivate'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    isActive ? Colors.red : Colors.green,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 24),

          // --- RIGHT COLUMN: Info Cards ---
          Expanded(
            flex: 3,
            child: Column(
              children: [
                // INACTIVE WARNING CARD
                if (!isActive)
                  Card(
                    color: Colors.red.shade50,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.red.shade200),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Icon(Icons.warning_amber_rounded,
                              color: Colors.red.shade700),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              'This account is currently inactive. The user cannot log in.',
                              style: TextStyle(
                                  color: Colors.red.shade900,
                                  fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (!isActive) const SizedBox(height: 16),

                // PERSONAL INFO
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const _SectionHeader(
                            title: 'Personal Information', icon: Icons.person),
                        const SizedBox(height: 24),
                        _InfoRow(
                          label: 'First Name',
                          value: employee['first_name'] ?? '',
                          icon: Icons.badge_outlined,
                        ),
                        const SizedBox(height: 16),
                        _InfoRow(
                          label: 'Last Name',
                          value: employee['last_name'] ?? '',
                          icon: Icons.badge_outlined,
                        ),
                        const SizedBox(height: 16),
                        _InfoRow(
                          label: 'Contact Number',
                          value: contact,
                          icon: Icons.phone,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ACCOUNT INFO
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const _SectionHeader(
                            title: 'Account Information', icon: Icons.lock),
                        const SizedBox(height: 24),
                        _InfoRow(
                          label: 'Employee ID',
                          value: displayId,
                          icon: Icons.numbers,
                        ),
                        const SizedBox(height: 16),
                        _InfoRow(
                          label: 'Email Address',
                          value: email,
                          icon: Icons.email_outlined,
                        ),
                        // Note: Password row removed for security.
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

// --- Helper Widgets ---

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
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Theme.of(context).primaryColor, size: 24),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _InfoRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.grey.shade600),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
