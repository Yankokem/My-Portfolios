import 'package:flutter/material.dart';

import '../../models/receipt_template_model.dart';
import '../../services/receipt_template_service.dart';
import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';
import '../../widgets/settings/receipt_preview_widget.dart';

class ReceiptTemplateScreen extends StatefulWidget {
  const ReceiptTemplateScreen({super.key});

  @override
  State<ReceiptTemplateScreen> createState() => _ReceiptTemplateScreenState();
}

class _ReceiptTemplateScreenState extends State<ReceiptTemplateScreen> {
  final _templateService = ReceiptTemplateService.instance;
  ReceiptTemplate? _template; // Changed from late to nullable
  bool _isLoading = true; // Add loading state

  final _cafeNameController = TextEditingController();
  final _taglineController = TextEditingController();
  final List<TextEditingController> _footerControllers = [];

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadTemplate();
  }

  Future<void> _loadTemplate() async {
    setState(() {
      _isLoading = true;
    });

    await _templateService.loadTemplate();

    if (mounted) {
      setState(() {
        _template = _templateService.template;
        _cafeNameController.text = _template!.cafeName;
        _taglineController.text = _template!.tagline;

        // Initialize footer controllers
        _footerControllers.clear();
        for (var line in _template!.footerLines) {
          final controller = TextEditingController(text: line);
          _footerControllers.add(controller);
        }
        _isLoading = false;
      });
    }
  }

  void _addFooterLine() {
    setState(() {
      _footerControllers.add(TextEditingController());
    });
  }

  void _removeFooterLine(int index) {
    setState(() {
      _footerControllers[index].dispose();
      _footerControllers.removeAt(index);
    });
  }

  Future<void> _saveTemplate() async {
    if (_template == null) return;

    setState(() {
      _isSaving = true;
    });

    final footerLines = _footerControllers
        .map((c) => c.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();

    final updatedTemplate = _template!.copyWith(
      cafeName: _cafeNameController.text.trim(),
      tagline: _taglineController.text.trim(),
      footerLines: footerLines,
    );

    final success = await _templateService.saveTemplate(updatedTemplate);

    if (mounted) {
      setState(() {
        _isSaving = false;
        if (success) {
          _template = updatedTemplate;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success
              ? 'Template saved successfully!'
              : 'Failed to save template'),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
    }
  }

  void _showPreview() {
    if (_template == null) return;

    final footerLines = _footerControllers
        .map((c) => c.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();

    final previewTemplate = _template!.copyWith(
      cafeName: _cafeNameController.text.trim(),
      tagline: _taglineController.text.trim(),
      footerLines: footerLines,
    );

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF2D2D2D)
                : Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Receipt Preview',
                    style: TextStyle(
                      fontSize: 20,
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
              const SizedBox(height: 16),
              // The preview widget with scrolling built-in
              ReceiptPreviewWidget(template: previewTemplate),
              const SizedBox(height: 16),
              const Text(
                'This is how your receipt will look',
                style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _resetToDefault() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset to Default'),
        content: const Text(
          'Are you sure you want to reset the template to default settings? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await _templateService.resetToDefault();
      if (success) {
        await _loadTemplate();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Template reset to default'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _cafeNameController.dispose();
    _taglineController.dispose();
    for (var controller in _footerControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Show loading indicator while template is loading
    if (_isLoading || _template == null) {
      return const Scaffold(
        body: Row(
          children: [
            CompactSideBar(currentRoute: '/settings'),
            Expanded(
              child: Column(
                children: [
                  PageHeader(title: 'Receipt Template'),
                  Expanded(
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          const CompactSideBar(currentRoute: '/settings'),
          Expanded(
            child: Column(
              children: [
                const PageHeader(title: 'Receipt Template'),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Action Buttons Row
                        Row(
                          children: [
                            ElevatedButton.icon(
                              onPressed: _showPreview,
                              icon: const Icon(Icons.visibility),
                              label: const Text('Preview Receipt'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 14,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            OutlinedButton.icon(
                              onPressed: _resetToDefault,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Reset to Default'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Header Section
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.title,
                                      color: Theme.of(context).primaryColor,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Header Section',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                TextField(
                                  controller: _cafeNameController,
                                  decoration: const InputDecoration(
                                    labelText: 'Cafe Name',
                                    border: OutlineInputBorder(),
                                    prefixIcon: Icon(Icons.store),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TextField(
                                  controller: _taglineController,
                                  decoration: const InputDecoration(
                                    labelText: 'Tagline',
                                    border: OutlineInputBorder(),
                                    prefixIcon: Icon(Icons.tag),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Print Options Section
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.checklist,
                                      color: Theme.of(context).primaryColor,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Print Options',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                CheckboxListTile(
                                  title: const Text('Show Date & Time'),
                                  value: _template!.showDateTime,
                                  onChanged: (value) {
                                    setState(() {
                                      _template = _template!.copyWith(
                                        showDateTime: value,
                                      );
                                    });
                                  },
                                ),
                                CheckboxListTile(
                                  title: const Text('Show Order Type'),
                                  value: _template!.showOrderType,
                                  onChanged: (value) {
                                    setState(() {
                                      _template = _template!.copyWith(
                                        showOrderType: value,
                                      );
                                    });
                                  },
                                ),
                                CheckboxListTile(
                                  title: const Text('Show Order Number'),
                                  value: _template!.showOrderNumber,
                                  onChanged: (value) {
                                    setState(() {
                                      _template = _template!.copyWith(
                                        showOrderNumber: value,
                                      );
                                    });
                                  },
                                ),
                                CheckboxListTile(
                                  title: const Text('Show Payment Method'),
                                  value: _template!.showPaymentMethod,
                                  onChanged: (value) {
                                    setState(() {
                                      _template = _template!.copyWith(
                                        showPaymentMethod: value,
                                      );
                                    });
                                  },
                                ),
                                CheckboxListTile(
                                  title: const Text('Show Item Details'),
                                  value: _template!.showItemDetails,
                                  onChanged: (value) {
                                    setState(() {
                                      _template = _template!.copyWith(
                                        showItemDetails: value,
                                      );
                                    });
                                  },
                                ),
                                CheckboxListTile(
                                  title: const Text('Show Change Amount'),
                                  value: _template!.showChangeAmount,
                                  onChanged: (value) {
                                    setState(() {
                                      _template = _template!.copyWith(
                                        showChangeAmount: value,
                                      );
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Footer Section
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.notes,
                                          color: Theme.of(context).primaryColor,
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          'Footer Section',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge
                                              ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                      ],
                                    ),
                                    ElevatedButton.icon(
                                      onPressed: _addFooterLine,
                                      icon: const Icon(Icons.add, size: 18),
                                      label: const Text('Add Line'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                ..._footerControllers.asMap().entries.map(
                                      (entry) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 12),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: TextField(
                                                controller: entry.value,
                                                decoration: InputDecoration(
                                                  labelText:
                                                      'Line ${entry.key + 1}',
                                                  border:
                                                      const OutlineInputBorder(),
                                                  prefixIcon: const Icon(
                                                      Icons.format_quote),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            IconButton(
                                              onPressed: () =>
                                                  _removeFooterLine(entry.key),
                                              icon: const Icon(
                                                Icons.delete,
                                                color: Colors.red,
                                              ),
                                              tooltip: 'Remove line',
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                if (_footerControllers.isEmpty)
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(Icons.info_outline,
                                            color: Colors.grey),
                                        SizedBox(width: 12),
                                        Text(
                                          'No footer lines added. Click "Add Line" to add one.',
                                          style: TextStyle(color: Colors.grey),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Paper Size Section
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.straighten,
                                      color: Theme.of(context).primaryColor,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Paper Size',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .primaryColor
                                        .withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.receipt_long,
                                        color: Theme.of(context).primaryColor,
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        '80mm (Default)',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: Theme.of(context).primaryColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Save Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _isSaving ? null : _saveTemplate,
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.save),
                            label:
                                Text(_isSaving ? 'Saving...' : 'Save Template'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              backgroundColor: Colors.green,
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
