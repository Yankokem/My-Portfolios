import 'package:flutter/material.dart';

class ClockDialog extends StatefulWidget {
  final Map<String, dynamic> employee;
  final bool isClockIn;
  final Function(String) onConfirm;

  const ClockDialog({
    super.key,
    required this.employee,
    required this.isClockIn,
    required this.onConfirm,
  });

  @override
  State<ClockDialog> createState() => _ClockDialogState();
}

class _ClockDialogState extends State<ClockDialog> {
  final _passwordController = TextEditingController();
  final _focusNode = FocusNode();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String _getStatusMessage() {
    // Get status from employee data or default based on clock action
    if (widget.employee.containsKey('dialog_status')) {
      return widget.employee['dialog_status'];
    }

    if (!widget.isClockIn) return 'Clocking Out';
    return 'On Time ✓';
  }

  String _getStatusSubtext() {
    // Get subtext from employee data or default based on clock action
    if (widget.employee.containsKey('dialog_subtext')) {
      return widget.employee['dialog_subtext'];
    }

    if (!widget.isClockIn) return 'Ending work shift';
    return 'Right on schedule!';
  }

  Color _getStatusColor() {
    // Get color from employee data or default based on clock action
    if (widget.employee.containsKey('dialog_color')) {
      final colorStr = widget.employee['dialog_color'];
      switch (colorStr) {
        case 'green':
          return Colors.green;
        case 'orange':
          return Colors.orange;
        case 'red':
          return Colors.red;
        case 'blue':
          return Colors.blue;
        default:
          return Colors.green;
      }
    }

    if (!widget.isClockIn) return Colors.blue;
    return Colors.green;
  }

  IconData _getStatusIcon() {
    // Get icon from employee data or default based on clock action
    if (widget.employee.containsKey('dialog_icon')) {
      final iconStr = widget.employee['dialog_icon'];
      switch (iconStr) {
        case 'check_circle':
          return Icons.check_circle;
        case 'warning':
          return Icons.warning;
        case 'error':
          return Icons.error;
        case 'logout':
          return Icons.logout;
        default:
          return Icons.check_circle;
      }
    }

    if (!widget.isClockIn) return Icons.logout;
    return Icons.check_circle;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        width: 600,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.isClockIn ? 'Clock In' : 'Clock Out',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 20),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Employee Info
                Expanded(
                  flex: 3,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: Theme.of(context).primaryColor,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              widget.employee['name']
                                  .toString()
                                  .substring(0, 1),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.employee['name'],
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'ID: ${widget.employee['id_number']}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // Status Card - HORIZONTAL
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _getStatusColor().withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _getStatusColor(),
                        width: 2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _getStatusIcon(),
                          size: 32,
                          color: _getStatusColor(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _getStatusMessage(),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: _getStatusColor(),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _getStatusSubtext(),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: _getStatusColor().withOpacity(0.8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Password Field
            TextField(
              controller: _passwordController,
              focusNode: _focusNode,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Enter Password',
                prefixIcon: const Icon(Icons.lock),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onSubmitted: (_) {
                if (_passwordController.text.isNotEmpty) {
                  widget.onConfirm(_passwordController.text);
                }
              },
            ),
            const SizedBox(height: 20),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (_passwordController.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter password'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }
                      widget.onConfirm(_passwordController.text);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          widget.isClockIn ? Colors.green : Colors.orange,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(widget.isClockIn ? 'Clock In' : 'Clock Out'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ForceClockOutDialog extends StatefulWidget {
  final Map<String, dynamic> employee;
  final Function(String) onConfirm;

  const ForceClockOutDialog({
    super.key,
    required this.employee,
    required this.onConfirm,
  });

  @override
  State<ForceClockOutDialog> createState() => _ForceClockOutDialogState();
}

class _ForceClockOutDialogState extends State<ForceClockOutDialog> {
  final _passwordController = TextEditingController();
  final _focusNode = FocusNode();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        width: 500,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Force Clock Out',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.red.withOpacity(0.3),
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning, color: Colors.red, size: 32),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Force Clock Out',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Forcing ${widget.employee['name']} to clock out',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _passwordController,
              focusNode: _focusNode,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Enter Admin Password',
                prefixIcon: const Icon(Icons.admin_panel_settings),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onSubmitted: (_) {
                if (_passwordController.text.isNotEmpty) {
                  widget.onConfirm(_passwordController.text);
                }
              },
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (_passwordController.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter admin password'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }
                      widget.onConfirm(_passwordController.text);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Force Clock Out'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
