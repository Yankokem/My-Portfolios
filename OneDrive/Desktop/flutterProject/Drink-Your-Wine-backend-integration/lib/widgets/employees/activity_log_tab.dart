import 'package:drink_your_wine_pos/widgets/compact_side_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/supabase_service.dart';

class ActivityLogTab extends StatefulWidget {
  // If provided, we show logs ONLY for this user.
  // If null, we show GLOBAL logs for all users.
  final Map<String, dynamic>? employeeData;

  const ActivityLogTab({
    super.key,
    this.employeeData,
  });

  @override
  State<ActivityLogTab> createState() => _ActivityLogTabState();
}

class _ActivityLogTabState extends State<ActivityLogTab> {
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isLoading = true;
  List<Map<String, dynamic>> _logs = [];

  @override
  void initState() {
    super.initState();
    _setDefaultDateRange();
    _fetchLogs();
  }

  void _setDefaultDateRange() {
    final now = DateTime.now();

    // Start Date: Year, Month, Day 1
    _startDate = DateTime(now.year, now.month, 1);

    // End Date: Today at 23:59:59 (End of day)
    _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
  }

  Future<void> _fetchLogs() async {
    setState(() => _isLoading = true);

    try {
      final userId = widget.employeeData?['id'];

      final logs = await SupabaseService.instance.getActivityLogs(
        userId: userId,
        startDate: _startDate,
        endDate: _endDate,
      );

      if (mounted) {
        setState(() {
          _logs = logs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        print('Error loading logs: $e');
      }
    }
  }

  Future<void> _selectDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime.now(),
      // Use the current values as the initial selection
      initialDateRange: (_startDate != null && _endDate != null)
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        // Ensure we capture the full end day
        _endDate = DateTime(
            picked.end.year, picked.end.month, picked.end.day, 23, 59, 59);
      });
      _fetchLogs();
    }
  }

  void _clearFilter() {
    setState(() {
      _setDefaultDateRange();
    });
    _fetchLogs();
  }

  // --- HELPER: Format JSON details into readable string ---
  String _formatDetails(Map<String, dynamic> details) {
    if (details.isEmpty) return 'No additional details';

    final buffer = StringBuffer();
    details.forEach((key, value) {
      // Clean up the key (e.g., "new_price" -> "New Price")
      final cleanKey = key.replaceAll('_', ' ').capitalize();
      buffer.write('$cleanKey: $value | ');
    });

    // Remove trailing " | "
    String result = buffer.toString();
    if (result.endsWith(' | ')) {
      result = result.substring(0, result.length - 3);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final isGlobalMode = widget.employeeData == null;
    final title = isGlobalMode ? 'System Activity Log' : 'Activity Log';
    final subtitle = isGlobalMode
        ? 'All activities across the system'
        : 'Recent activities by ${widget.employeeData!['first_name']}';

    return Column(
      children: [
        // --- HEADER SECTION ---
        Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.history,
                  color: Theme.of(context).primaryColor,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                  ),
                ],
              ),
              const Spacer(),

              // Date Filter Button
              OutlinedButton.icon(
                onPressed: () => _selectDateRange(context),
                icon: const Icon(Icons.calendar_today, size: 18),
                label: Text(_startDate == null
                    ? 'Filter by Date'
                    : '${DateFormat('MMM dd').format(_startDate!)} - ${DateFormat('MMM dd').format(_endDate!)}'),
              ),
              if (_startDate != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _clearFilter,
                  icon: const Icon(Icons.close, color: Colors.grey),
                  tooltip: 'Clear Filter',
                ),
              ]
            ],
          ),
        ),

        // --- LIST SECTION ---
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _logs.isEmpty
                  ? const Center(
                      child: Text('No activities found for this period.'))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      itemCount: _logs.length,
                      separatorBuilder: (_, __) => const Divider(),
                      itemBuilder: (context, index) {
                        final log = _logs[index];
                        final details =
                            log['details'] as Map<String, dynamic>? ?? {};
                        final date =
                            DateTime.parse(log['created_at']).toLocal();

                        // For Global Mode, show WHO did it
                        final userName = isGlobalMode
                            ? '${log['user_first_name']} ${log['user_last_name']}'
                            : null;

                        return _ActivityRow(
                          action: log['action_type'] ?? 'Unknown',
                          module: log['module'] ?? 'general',
                          detailsText: _formatDetails(details),
                          timestamp:
                              DateFormat('MMM dd, yyyy • hh:mm a').format(date),
                          userName: userName,
                          role: log['user_role'],
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

// --- ROW WIDGET ---
class _ActivityRow extends StatelessWidget {
  final String action;
  final String module;
  final String detailsText;
  final String timestamp;
  final String? userName; // Only used in Global Mode
  final String? role;

  const _ActivityRow({
    required this.action,
    required this.module,
    required this.detailsText,
    required this.timestamp,
    this.userName,
    this.role,
  });

  Color _getModuleColor() {
    switch (module) {
      case 'inventory':
        return Colors.orange;
      case 'menu':
        return Colors.purple;
      case 'employee':
        return Colors.blue;
      case 'auth':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  IconData _getModuleIcon() {
    switch (module) {
      case 'inventory':
        return Icons.inventory_2;
      case 'menu':
        return Icons.restaurant_menu;
      case 'employee':
        return Icons.people;
      case 'auth':
        return Icons.security;
      default:
        return Icons.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getModuleColor();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Icon Box
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(_getModuleIcon(), color: color, size: 20),
          ),
          const SizedBox(width: 16),

          // 2. Main Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Action Name + User Name (if global)
                Row(
                  children: [
                    Text(
                      action.replaceAll('_', ' ').toUpperCase(),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: color,
                        letterSpacing: 0.5,
                      ),
                    ),
                    if (userName != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '$userName ($role)',
                          style:
                              TextStyle(fontSize: 11, color: Colors.grey[800]),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),

                // Details Text
                Text(
                  detailsText,
                  style: const TextStyle(fontSize: 14, height: 1.4),
                ),
                const SizedBox(height: 4),

                // Timestamp
                Text(
                  timestamp,
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
