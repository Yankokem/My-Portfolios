// lib/services/supabase_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  // --- Singleton Setup ---
  // This makes sure you only have one instance of this service
  SupabaseService._privateConstructor();
  static final SupabaseService instance = SupabaseService._privateConstructor();

  final _client = Supabase.instance.client;
  SupabaseClient get client => _client;

  // --- AUTH METHODS ---

  // Standard login for your login_screen.dart
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      // It's better to re-throw the specific error
      // so the UI can handle it.
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Future<void> createNewUser({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String role,
    String? contact,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'create-user', // The name of our Edge Function
        body: {
          'email': email,
          'password': password,
          'first_name': firstName,
          'last_name': lastName,
          'role': role, // e.g., 'cashier', 'manager'
          'contact': contact,
        },
      );

      if (response.status != 201) {
        // Handle non-success statuses
        throw Exception(
            'Failed to create user: ${response.data['error'] ?? 'Unknown error'}');
      }

      await logActivity(
        action: 'create_user',
        module: 'employee',
        details: {
          'new_user_email': email,
          'role': role,
          'name': '$firstName $lastName',
        },
      );
      // Success!
    } catch (e) {
      rethrow;
    }
  }

  // --- PROFILE & ROLE CHECKING ---

  // Gets the logged-in user's profile from 'users_profile'
  Future<Map<String, dynamic>?> getMyProfile() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('Not logged in.');
      }

      final data = await _client
          .from('users_profile')
          .select()
          .eq('id', userId)
          .single();

      return data;
    } catch (e) {
      print('Error getting profile: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getEmployees() async {
    try {
      // --- THIS IS THE CHANGE ---
      // We've removed the .eq('account_status', 'active') filter
      // to fetch ALL employees.
      final data = await _client.from('users_profile').select();
      // -------------------------

      return (data as List).cast<Map<String, dynamic>>();
    } catch (e) {
      print('Error fetching employees: $e');
      rethrow;
    }
  }

  Future<void> updateEmployee({
    required String userId,
    String? firstName,
    String? lastName,
    String? role,
    String? contact,
    String? password, // Only include if changing
  }) async {
    // 1. Build the request body
    final updateData = <String, dynamic>{
      'id': userId,
    };

    // 2. Add only the fields that are not null
    if (firstName != null) updateData['first_name'] = firstName;
    if (lastName != null) updateData['last_name'] = lastName;
    if (role != null) updateData['role'] = role;
    if (contact != null) updateData['contact'] = contact;
    if (password != null && password.isNotEmpty) {
      updateData['password'] = password;
    }

    try {
      // 3. Call the Edge Function
      final response = await _client.functions.invoke(
        'update-employee', // The name of our new function
        body: updateData,
      );

      if (response.status != 200) {
        // Handle non-success statuses
        throw Exception(
            'Failed to update user: ${response.data['error'] ?? 'Unknown error'}');
      }

      await logActivity(
        action: 'update_user',
        module: 'employee',
        details: {
          'target_user_id': userId,
          'changes': updateData.keys
              .toList()
              .toString(), // Helper to show what fields changed
        },
      );
      // Success!
    } catch (e) {
      rethrow;
    }
  }

  Future<void> setEmployeeStatus({
    required String userId,
    required String status,
  }) async {
    if (status != 'active' && status != 'inactive') {
      throw Exception("Status must be 'active' or 'inactive'");
    }

    try {
      final response = await _client.functions.invoke(
        'set-employee-status', // The name of our new function
        body: {
          'user_id': userId,
          'status': status,
        },
      );

      if (response.status != 200) {
        throw Exception(
            'Failed to set status: ${response.data['error'] ?? 'Unknown error'}');
      }

      await logActivity(
        action: 'change_user_status',
        module: 'employee',
        details: {
          'target_user_id': userId,
          'new_status': status,
        },
      );
      // Success!
    } catch (e) {
      rethrow;
    }
  }

  Future<void> saveNewProduct(String productName, int categoryId, double price,
      String description) async {
    final recipe = [
      {'inventory_id': 1, 'quantity_required': 1},
      {'inventory_id': 2, 'quantity_required': 1},
    ];

    try {
      final newProductId =
          await Supabase.instance.client.rpc('create_product', params: {
        'p_product_name': productName,
        'p_category_id': categoryId,
        'p_price': price,
        'p_description': description,
        'p_recipe_json': recipe,
      });

      print('Successfully created new product with ID: $newProductId');
    } catch (e) {
      print('Error creating product: $e');
    }
  }

  Future<String> createInventoryItem({
    required String name,
    required String type, // e.g., 'Supply'
    required String unitId,
    required int reorderLevel,
    String? code,
  }) async {
    try {
      // Insert and return the new ID
      final response = await _client
          .from('inventory')
          .insert({
            'item_name': name,
            'inventory_type': type,
            'unit_id': unitId,
            'reorder_level': reorderLevel,
            'inventory_code': code,
            'quantity_in_stock': 0, // Start at 0, then stock in
            'unit_cost': 0,
          })
          .select('inventory_id')
          .single();

      return response['inventory_id'] as String;
    } catch (e) {
      print('Error creating inventory item: $e');
      rethrow;
    }
  }

  // In lib/services/supabase_service.dart

  Future<void> recordStockIn({
    required String referenceId,
    required String remarks,
    required List<Map<String, dynamic>> items,
  }) async {
    try {
      await _client.rpc('record_stock_in', params: {
        'p_reference_id': referenceId,
        'p_remarks': remarks,
        'p_items_json': items,
      });

      await logActivity(
        action: 'stock_in',
        module: 'inventory',
        details: {
          'reference_id': referenceId,
          'item_count': items.length,
          'remarks': remarks,
        },
      );
    } catch (e) {
      print('Error recording stock-in: $e');
      rethrow;
    }
  }

  Future<void> createProductWithVariants({
    required String name,
    required String categoryId,
    required String description,
    required String status,
    required List<Map<String, dynamic>> variants,
  }) async {
    try {
      await _client.rpc('create_product_with_variants', params: {
        'p_name': name,
        'p_category_id': categoryId,
        'p_description': description,
        'p_status': status,
        'p_variants_json': variants,
      });

      await logActivity(
        action: 'create_product',
        module: 'menu',
        details: {
          'name': name,
          'category_id': categoryId,
          'variant_count': variants.length,
          'status': status,
        },
      );
    } catch (e) {
      print('Error creating product: $e');
      rethrow;
    }
  }

  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    try {
      await _client.rpc('update_order_status', params: {
        'p_order_id': orderId,
        'p_new_status': newStatus,
      });
    } catch (e) {
      print('Error updating order status: $e');
      rethrow;
    }
  }

  Future<String> processOrder({
    required String paymentMethod,
    required double totalAmount,
    required double amountReceived,
    required double change,
    required List<Map<String, dynamic>> cartItems,
    String? paymentReference,
    String? thirdPartyOrderId,
    String orderSource = 'in_store',
    String status = 'completed',
  }) async {
    try {
      // 1. Transform the simple Cart Maps into the structure the SQL type needs
      // SQL Type: (variant_id UUID, quantity DECIMAL, price DECIMAL)
      final formattedCart = cartItems.map((item) {
        return {
          'variant_id': item['variant_id'],
          'quantity': item['quantity'],
          'price': double.parse(item['price'].toString()),
        };
      }).toList();

      // 2. Call the RPC function
      final response = await _client.rpc('process_order', params: {
        'p_payment_method': paymentMethod,
        'p_total_amount': totalAmount,
        'p_amount_received': amountReceived,
        'p_change': change,
        'p_cart_json': formattedCart, // Passing the formatted list
        'p_payment_reference': paymentReference,
        'p_third_party_order_id': thirdPartyOrderId,
        'p_order_source': orderSource,
        'p_status': status,
      });

      return response as String; // Returns the new Order ID
    } catch (e) {
      print('Error processing order: $e');
      // We rethrow so the UI can show the specific error (e.g., "Insufficient Stock")
      rethrow;
    }
  }

  // INVENTORY

  Future<List<Map<String, dynamic>>> getInventory() async {
    try {
      final data = await _client
          .from('inventory')
          .select('*, units(unit_symbol), previous_unit_cost')
          .order('item_name', ascending: true);
      return (data as List).cast<Map<String, dynamic>>();
    } catch (e) {
      print('Error fetching inventory: $e');
      rethrow;
    }
  }

  Future<void> deleteInventoryItem(String id) async {
    try {
      // 1. Optional: Fetch name first for the log
      String itemName = 'Unknown Item';
      try {
        final data = await _client
            .from('inventory')
            .select('item_name')
            .eq('inventory_id', id)
            .single();
        itemName = data['item_name'];
      } catch (_) {
        // If fetch fails, we just continue with default name
      }

      // 2. Perform the delete
      await _client.from('inventory').delete().eq('inventory_id', id);

      await logActivity(
        action: 'delete_inventory_item',
        module: 'inventory',
        details: {
          'item_id': id,
          'item_name': itemName,
        },
      );
      // ---------------------------
    } catch (e) {
      print('Error deleting inventory item: $e');
      rethrow;
    }
  }

  // --- CATEGORY MANAGEMENT ---

  // 1. READ
  Future<List<Map<String, dynamic>>> getCategories() async {
    try {
      final data = await _client
          .from('product_categories')
          .select()
          .order('category_name', ascending: true);
      return (data as List).cast<Map<String, dynamic>>();
    } catch (e) {
      print('Error fetching categories: $e');
      rethrow;
    }
  }

  // 2. CREATE
  Future<void> addCategory({
    required String name,
    required String code,
    String? description,
  }) async {
    try {
      await _client.from('product_categories').insert({
        'category_name': name,
        'category_code': code,
        'category_description': description,
      });
    } catch (e) {
      print('Error adding category: $e');
      rethrow;
    }
  }

  // 3. UPDATE
  Future<void> updateCategory({
    required String id,
    String? name,
    String? code,
    String? description,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (name != null) updates['category_name'] = name;
      if (code != null) updates['category_code'] = code;
      if (description != null) updates['category_description'] = description;

      await _client
          .from('product_categories')
          .update(updates)
          .eq('product_category_id', id);
    } catch (e) {
      print('Error updating category: $e');
      rethrow;
    }
  }

  // 4. DELETE
  Future<void> deleteCategory(String id) async {
    try {
      await _client
          .from('product_categories')
          .delete()
          .eq('product_category_id', id);
    } catch (e) {
      print('Error deleting category: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getCategoryOptions() async {
    try {
      final data = await _client
          .from('product_categories')
          .select('product_category_id, category_name')
          .order('category_name');
      return (data as List).cast<Map<String, dynamic>>();
    } catch (e) {
      print('Error fetching categories: $e');
      return [];
    }
  }

  // --- UNIT MANAGEMENT (Same Pattern) ---

  Future<List<Map<String, dynamic>>> getUnits() async {
    try {
      final data = await _client
          .from('units')
          .select()
          .order('unit_name', ascending: true);
      return (data as List).cast<Map<String, dynamic>>();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> addUnit({required String name, required String symbol}) async {
    await _client
        .from('units')
        .insert({'unit_name': name, 'unit_symbol': symbol});
  }

  Future<void> updateUnit(
      {required String id, String? name, String? symbol}) async {
    final updates = <String, dynamic>{};
    if (name != null) updates['unit_name'] = name;
    if (symbol != null) updates['unit_symbol'] = symbol;
    await _client.from('units').update(updates).eq('unit_id', id);
  }

  Future<void> deleteUnit(String id) async {
    await _client.from('units').delete().eq('unit_id', id);
  }

  Future<List<Map<String, dynamic>>> getProducts() async {
    try {
      // We fetch products and JOIN categories and variants
      final data = await _client.from('products').select('''
        *,
        product_categories(category_name),
        product_variants(
          variant_id, 
          variant_name, 
          price, 
          sku,
          product_inventory(
            quantity_required,
            inventory(quantity_in_stock)
          )
        )
      ''').order('product_name');

      return (data as List).cast<Map<String, dynamic>>();
    } catch (e) {
      print('Error fetching products: $e');
      rethrow;
    }
  }

  Future<void> deleteProduct(String productId) async {
    try {
      String prodName = 'Unknown Product';
      try {
        final data = await _client
            .from('products')
            .select('product_name')
            .eq('product_id', productId)
            .single();
        prodName = data['product_name'];
      } catch (_) {}

      await _client.from('products').delete().eq('product_id', productId);

      await logActivity(
        action: 'delete_product',
        module: 'menu',
        details: {'product_id': productId, 'product_name': prodName},
      );
    } catch (e) {
      print('Error deleting product: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getProductDetails(String productId) async {
    try {
      final data = await _client.from('products').select('''
        *,
        product_categories(category_name),
        product_variants(
          *,
          product_inventory(
            inventory_id,
            quantity_required,
            inventory(item_name, unit_id)
          )
        )
      ''').eq('product_id', productId).single();

      return data;
    } catch (e) {
      print('Error fetching product details: $e');
      rethrow;
    }
  }

  // In lib/services/supabase_service.dart

  Future<void> updateProductWithVariants({
    required String productId,
    required String name,
    required String categoryId,
    required String description,
    required String status,
    required List<Map<String, dynamic>> variants,
  }) async {
    try {
      await _client.rpc('update_product_with_variants', params: {
        'p_product_id': productId,
        'p_name': name,
        'p_category_id': categoryId,
        'p_description': description,
        'p_status': status,
        'p_variants_json': variants,
      });

      await logActivity(
        action: 'update_product',
        module: 'menu',
        details: {
          'product_id': productId,
          'new_name': name,
          'new_status': status,
          'variant_count': variants.length,
        },
      );
    } catch (e) {
      print('Error updating product: $e');
      rethrow;
    }
  }

  Future<void> recordAdjustment({
    required String type,
    required String remarks,
    required List<Map<String, dynamic>> items,
  }) async {
    try {
      await _client.rpc('record_adjustment', params: {
        'p_transaction_type': type,
        'p_remarks': remarks,
        'p_items_json': items,
      });

      await logActivity(
        action: 'inventory_adjustment',
        module: 'inventory',
        details: {
          'adjustment_type': type,
          'reason': remarks,
          'item_count': items.length,
        },
      );
    } catch (e) {
      print('Error recording adjustment: $e');
      rethrow;
    }
  }

  Future<void> processInventoryTransaction({
    required String type, // 'stock_in', 'waste', 'adjustment'
    required String referenceId,
    required String remarks,
    required List<Map<String, dynamic>> items,
  }) async {
    try {
      await _client.rpc('process_inventory_transaction', params: {
        'p_transaction_type': type,
        'p_reference_id': referenceId,
        'p_remarks': remarks,
        'p_items_json': items,
      });

      await logActivity(
        action: 'inventory_transaction',
        module: 'inventory',
        details: {
          'type': type,
          'reference_id': referenceId,
          'remarks': remarks,
          'items_count': items.length,
        },
      );
    } catch (e) {
      print('Error processing inventory transaction: $e');
      rethrow;
    }
  }

  // --- INVENTORY: UPDATE ITEM DEFINITION ---
  Future<void> updateInventoryItem({
    required String id,
    required String name,
    required String type,
    required int reorderLevel,
    String? code,
  }) async {
    try {
      final updates = {
        'item_name': name,
        'inventory_type': type,
        'reorder_level': reorderLevel,
        'inventory_code': code,
      };
      await _client.from('inventory').update(updates).eq('inventory_id', id);
      await logActivity(
        action: 'update_inventory_item',
        module: 'inventory',
        details: {
          'item_id': id,
          'new_name': name,
          'new_type': type,
          'new_reorder_level': reorderLevel,
        },
      );
    } catch (e) {
      print('Error updating inventory item: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getSalesReport({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      // Ensure we cover the full end day (set time to 23:59:59)
      final start = startDate.toUtc().toIso8601String();
      final end = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59)
          .toUtc()
          .toIso8601String();

      final response = await _client.rpc('get_sales_report', params: {
        'p_start_date': start,
        'p_end_date': end,
      });

      return response as Map<String, dynamic>;
    } catch (e) {
      print('Error fetching sales report: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getInventoryReport() async {
    try {
      final response = await _client.rpc('get_inventory_report');
      return response as Map<String, dynamic>;
    } catch (e) {
      print('Error fetching inventory report: $e');
      rethrow;
    }
  }

  // --- INVENTORY TRANSACTIONS ---

  Future<List<Map<String, dynamic>>> getInventoryTransactions() async {
    try {
      final data = await _client
          .from('inventory_transaction')
          .select('*, users_profile(first_name, last_name)')
          .order('transaction_date', ascending: false);
      return (data as List).cast<Map<String, dynamic>>();
    } catch (e) {
      print('Error fetching transactions: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getInventoryTransactionDetails(String id) async {
    try {
      // Fetch header with user info
      final header = await _client
          .from('inventory_transaction')
          .select('*, users_profile(first_name, last_name)')
          .eq('transaction_id', id)
          .single();

      // Fetch items with inventory name and unit
      final items = await _client
          .from('inventory_transaction_details')
          .select('*, inventory(item_name, units(unit_symbol))')
          .eq('transaction_id', id);

      // Combine them for the UI
      final result = Map<String, dynamic>.from(header);
      result['items'] = (items as List).cast<Map<String, dynamic>>();
      return result;
    } catch (e) {
      print('Error fetching transaction details: $e');
      rethrow;
    }
  }

  Future<void> createBundle({
    required String name,
    required String description,
    required String categoryId,
    required String sku,
    required double price,
    required bool isAvailable,
    required List<Map<String, dynamic>>
        items, // Must contain 'variant_id' and 'qty'
  }) async {
    try {
      await _client.rpc('create_bundle_product', params: {
        'name': name,
        'desc_text': description,
        'cat_id': categoryId,
        'sku_text': sku,
        'price_val': price,
        'is_avail': isAvailable,
        'bundle_items': items,
      });

      await logActivity(
        action: 'create_bundle',
        module: 'menu',
        details: {'name': name, 'price': price, 'sku': sku},
      );
    } catch (e) {
      print('Error creating bundle: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getBundleItems(String productId) async {
    try {
      final response = await _client.rpc('get_bundle_items', params: {
        'p_product_id': productId,
      });
      return (response as List).cast<Map<String, dynamic>>();
    } catch (e) {
      print('Error fetching bundle items: $e');
      return [];
    }
  }

  // --- BUNDLES (Update) ---
  Future<void> updateBundle({
    required String productId,
    required String name,
    required String description,
    required String categoryId,
    required String sku,
    required double price,
    required bool isAvailable,
    required List<Map<String, dynamic>> items,
  }) async {
    try {
      await _client.rpc('update_bundle_product', params: {
        'p_product_id': productId,
        'p_name': name,
        'p_desc': description,
        'p_cat_id': categoryId,
        'p_sku': sku,
        'p_price': price,
        'p_is_avail': isAvailable,
        'p_bundle_items': items,
      });

      await logActivity(
        action: 'update_bundle',
        module: 'menu',
        details: {'bundle_id': productId, 'new_name': name, 'new_price': price},
      );
    } catch (e) {
      print('Error updating bundle: $e');
      rethrow;
    }
  }

  Future<void> deleteBundle(String productId) async {
    try {
      String bundleName = 'Unknown Bundle';
      try {
        final data = await _client
            .from('products')
            .select('product_name')
            .eq('product_id', productId)
            .single();
        bundleName = data['product_name'];
      } catch (_) {}

      await _client.rpc('delete_bundle_product', params: {
        'p_product_id': productId,
      });

      await logActivity(
        action: 'delete_bundle',
        module: 'menu',
        details: {'bundle_id': productId, 'bundle_name': bundleName},
      );
    } catch (e) {
      print('Error deleting bundle: $e');
      rethrow;
    }
  }

  Future<void> logActivity({
    required String action, // e.g., 'login', 'logout'
    required String module, // e.g., 'auth'
    Map<String, dynamic>? details,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return; // Can't log if we don't know who it is

      await _client.from('system_activity_log').insert({
        'user_id': userId,
        'action_type': action,
        'module': module,
        'details': details ?? {},
      });
    } catch (e) {
      print('Error logging activity: $e');
      // We silently fail here so we don't crash the app if logging fails
    }
  }

  Future<List<Map<String, dynamic>>> getActivityLogs({
    String? userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final params = <String, dynamic>{
        'p_user_id': userId,
      };

      if (startDate != null) {
        params['p_date_start'] = startDate.toUtc().toIso8601String();
      }
      if (endDate != null) {
        params['p_date_end'] = endDate.toUtc().toIso8601String();
      }

      final response =
          await _client.rpc('get_system_activity_logs', params: params);
      return (response as List).cast<Map<String, dynamic>>();
    } catch (e) {
      print('Error fetching logs: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> getDashboardData() async {
    try {
      // Pass today's date (localized if possible, but passing UTC start of day is safest)
      final now = DateTime.now().toUtc().toIso8601String();

      final response = await _client.rpc('get_dashboard_data', params: {
        'p_date': now,
      });

      return response as Map<String, dynamic>;
    } catch (e) {
      print('Error fetching dashboard: $e');
      rethrow;
    }
  }
}
