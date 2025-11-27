import 'package:flutter/material.dart';
import 'package:drink_your_wine_pos/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BackendTestScreen extends StatefulWidget {
  const BackendTestScreen({super.key});

  @override
  State<BackendTestScreen> createState() => _BackendTestScreenState();
}

class _BackendTestScreenState extends State<BackendTestScreen> {
  String _status = 'Ready to Test';
  final _service = SupabaseService.instance;

  void _log(String message) {
    setState(() => _status += '\n$message');
    print(message); // Also print to debug console
  }

  Future<void> _runCategoryTests() async {
    setState(() => _status = 'Testing Categories...');

    try {
      // 1. Create
      _log('1. Creating "Test Category"...');
      await _service.addCategory(
          name: 'Test Category',
          code: 'TEST-001',
          description: 'A temporary category');
      _log('✅ Created.');

      // 2. Read
      _log('2. Reading Categories...');
      var categories = await _service.getCategories();
      // Find our new category
      var testCat = categories.firstWhere(
        (c) => c['category_code'] == 'TEST-001',
        orElse: () => {},
      );

      if (testCat.isEmpty) throw Exception('Category creation failed!');
      String catId = testCat['product_category_id'];
      _log('✅ Read successful. ID: $catId');

      // 3. Update
      _log('3. Updating Name to "UPDATED Category"...');
      await _service.updateCategory(id: catId, name: 'UPDATED Category');

      // Verify update
      categories = await _service.getCategories();
      testCat = categories.firstWhere((c) => c['product_category_id'] == catId);
      if (testCat['category_name'] != 'UPDATED Category') {
        throw Exception('Update failed!');
      }
      _log('✅ Update Verified.');

      // 4. Delete
      _log('4. Deleting Category...');
      await _service.deleteCategory(catId);

      // Verify delete
      categories = await _service.getCategories();
      bool exists = categories.any((c) => c['product_category_id'] == catId);
      if (exists) throw Exception('Delete failed! Item still exists.');
      _log('✅ Delete Verified.');

      _log('🎉 ALL CATEGORY TESTS PASSED!');
    } catch (e) {
      _log('❌ TEST FAILED: $e');
    }
  }

  Future<void> _runProductTest() async {
    setState(() => _status = 'Testing Product Creation...');
    try {
      _log('1. Creating "Test Product" with variants...');

      // We need a category ID first. Let's fetch the first one.
      final categories = await _service.getCategories();
      if (categories.isEmpty) {
        throw Exception('No categories found! Run Category test first.');
      }
      final catId = categories.first['product_category_id'];

      // We need inventory items for the recipe. Let's fetch the first one.
      final inventory =
          await _service.client.from('inventory').select().limit(1);
      if (inventory.isEmpty) {
        throw Exception('No inventory found! Add manual inventory first.');
      }
      final invId = inventory.first['inventory_id'];

      // Define the product structure
      final variants = [
        {
          'variant_name': 'Small',
          'price': 150,
          'sku': 'TEST-S',
          'recipe': [
            {'inventory_id': invId, 'quantity_required': 1}
          ]
        }
      ];

      await _service.createProductWithVariants(
          name: 'Test Latte',
          categoryId: catId,
          description: 'Backend Test Product',
          status: 'active',
          variants: variants);

      _log('✅ Product Created successfully.');
      _log('🎉 PRODUCT TEST PASSED!');
    } catch (e) {
      _log('❌ PRODUCT TEST FAILED: $e');
    }
  }

  Future<void> _runStockInTest() async {
    setState(() => _status = 'Testing Stock In...');
    try {
      _log('1. Fetching an inventory item...');

      final response = await _service.client
          .from('inventory')
          .select()
          .count(CountOption.exact);

      // If count is null/error, it's usually a permission thing or connection
      final count = response.count;
      _log('   (Database contains $count inventory items visible to you)');

      if (count == 0) {
        throw Exception(
            'The "inventory" table appears empty to you. \nPossible causes:\n1. You forgot to INSERT seed data.\n2. RLS is blocking you (Permission Denied).');
      }

      final inventory =
          await _service.client.from('inventory').select().limit(1);
      if (inventory.isEmpty) throw Exception('No inventory found!');

      final item = inventory.first;
      final startQty = item['quantity_in_stock'] as num;
      final invId = item['inventory_id'];
      _log('   Starting Stock: $startQty');

      _log('2. Adding 50 units...');
      await _service.recordStockIn(
          referenceId: 'TEST-REF-001',
          remarks: 'Backend Test Stock In',
          items: [
            {
              'inventory_id': invId,
              'quantity_change': 50,
              'cost_per_unit': 10.00
            }
          ]);
      _log('✅ Transaction Recorded.');

      _log('3. Verifying new stock level...');
      final updatedInv = await _service.client
          .from('inventory')
          .select()
          .eq('inventory_id', invId)
          .single();
      final newQty = updatedInv['quantity_in_stock'] as num;
      _log('   New Stock: $newQty');

      if (newQty == startQty + 50) {
        _log('✅ Stock updated correctly (+50).');
        _log('🎉 STOCK-IN TEST PASSED!');
      } else {
        throw Exception(
            'Stock calculation failed! Expected ${startQty + 50}, got $newQty');
      }
    } catch (e) {
      _log('❌ STOCK-IN TEST FAILED: $e');
    }
  }

  Future<void> _runSalesTest() async {
    setState(() => _status = 'Testing Sales Logic...');
    try {
      // 1. Setup: Get a product variant to sell
      _log('1. Finding a product variant to sell...');

      // --- CHANGE: Split the query to be safer ---

      // Step A: Just get the variant first
      final variantsList =
          await _service.client.from('product_variants').select().limit(1);

      if (variantsList.isEmpty) {
        throw Exception(
            'No variants found in database! Did Test 3 actually save?');
      }

      final variant = variantsList.first;
      final variantId = variant['variant_id'];
      final price = (variant['price'] as num).toDouble();
      _log('   Found Variant: ${variant['variant_name']} (ID: $variantId)');

      // Step B: Manually fetch its recipe
      final recipeList = await _service.client
          .from('product_inventory')
          .select()
          .eq('variant_id', variantId);

      if (recipeList.isEmpty) {
        throw Exception(
            'Variant exists, but has NO RECIPE (product_inventory is empty). Cannot sell.');
      }

      final recipeItem = recipeList.first;
      final invId = recipeItem['inventory_id'];
      final qtyRequired = (recipeItem['quantity_required'] as num).toDouble();
      _log('   Recipe found: Needs $qtyRequired of Inventory ID: $invId');

      // -------------------------------------------

      // Get current stock of that item
      final invBefore = await _service.client
          .from('inventory')
          .select()
          .eq('inventory_id', invId)
          .single();
      final startStock = (invBefore['quantity_in_stock'] as num).toDouble();
      _log('   Stock before sale: $startStock');

      // 2. Process the Order
      _log('2. Selling 1 item...');
      final orderId = await _service.processOrder(
          paymentMethod: 'Cash',
          totalAmount: price,
          amountReceived: 1000, // Dummy cash
          change: 1000 - price,
          cartItems: [
            {'variant_id': variantId, 'quantity': 1, 'price': price}
          ]);
      _log('✅ Order processed. ID: $orderId');

      // 3. Verify Inventory Deduction
      _log('3. Verifying inventory deduction...');
      final invAfter = await _service.client
          .from('inventory')
          .select()
          .eq('inventory_id', invId)
          .single();
      final endStock = (invAfter['quantity_in_stock'] as num).toDouble();
      _log('   Stock after sale: $endStock');

      // Allow for floating point tiny differences
      if ((endStock - (startStock - qtyRequired)).abs() < 0.01) {
        _log('✅ Inventory successfully deducted!');
        _log('🎉 SALES TEST PASSED!');
      } else {
        throw Exception(
            'Inventory mismatch! Expected ${startStock - qtyRequired}, got $endStock');
      }
    } catch (e) {
      _log('❌ SALES TEST FAILED: $e');
    }
  }

  Future<void> _runDebugCheck() async {
    setState(() => _status = 'Running Diagnostic...');
    try {
      // Call the debug function
      final data = await _service.client.rpc('debug_my_access');
      _log('🔎 DIAGNOSTIC RESULT: $data');
    } catch (e) {
      _log('❌ DIAGNOSTIC FAILED: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backend Tester')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ElevatedButton(
                  onPressed: _runDebugCheck,
                  child: const Text('Test Access Debug'),
                ),
                ElevatedButton(
                  onPressed: _runCategoryTests,
                  child: const Text('Test 1: Categories (CRUD)'),
                ),
                ElevatedButton(
                  onPressed: _runStockInTest,
                  // Important: You need at least 1 item in 'inventory' table first!
                  child: const Text('Test 2: Stock In'),
                ),
                ElevatedButton(
                  onPressed: _runProductTest,
                  // Important: Needs Category & Inventory items first!
                  child: const Text('Test 3: Create Product'),
                ),
                ElevatedButton(
                  style:
                      ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  onPressed: _runSalesTest,
                  // Important: Needs a Product with a Recipe first!
                  child: const Text('Test 4: Process Sale (FINAL)'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                color: Colors.black,
                child: SingleChildScrollView(
                  child: Text(
                    _status,
                    style: const TextStyle(
                        color: Colors.greenAccent, fontFamily: 'Courier'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
