import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/receipt_template_model.dart';

class ReceiptTemplateService {
  static const String _storageKey = 'receipt_template';
  
  static ReceiptTemplateService? _instance;
  static ReceiptTemplateService get instance {
    _instance ??= ReceiptTemplateService();
    return _instance!;
  }

  ReceiptTemplate _template = ReceiptTemplate();

  ReceiptTemplate get template => _template;

  // Load template from storage
  Future<void> loadTemplate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_storageKey);
      
      if (jsonString != null) {
        final json = jsonDecode(jsonString);
        _template = ReceiptTemplate.fromJson(json);
      }
    } catch (e) {
      print('Error loading template: $e');
      _template = ReceiptTemplate(); // Use default if error
    }
  }

  // Save template to storage
  Future<bool> saveTemplate(ReceiptTemplate template) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = jsonEncode(template.toJson());
      final success = await prefs.setString(_storageKey, jsonString);
      
      if (success) {
        _template = template;
      }
      
      return success;
    } catch (e) {
      print('Error saving template: $e');
      return false;
    }
  }

  // Reset to default template
  Future<bool> resetToDefault() async {
    return await saveTemplate(ReceiptTemplate());
  }
}