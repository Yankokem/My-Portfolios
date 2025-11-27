import 'package:drink_your_wine_pos/screens/auth/login_screen.dart';
import 'package:drink_your_wine_pos/screens/auth/auth_gate.dart';

//clock
import 'package:drink_your_wine_pos/screens/clock/employee_clock_screen.dart';
import 'package:drink_your_wine_pos/screens/dashboard/dashboard_screen.dart';
import 'package:drink_your_wine_pos/screens/employees/add_employee_screen.dart';
import 'package:drink_your_wine_pos/screens/employees/edit_employee_screen.dart';
import 'package:drink_your_wine_pos/screens/employees/employee_profile_screen.dart';
import 'package:drink_your_wine_pos/screens/employees/employees_screen.dart';
import 'package:drink_your_wine_pos/screens/inventory/inventory_transaction_detail_screen.dart';
//inventory
import 'package:drink_your_wine_pos/screens/inventory/inventory_transaction_screen.dart';
import 'package:drink_your_wine_pos/screens/inventory/edit_product_screen.dart';
import 'package:drink_your_wine_pos/screens/inventory/inventory_screen.dart';
import 'package:drink_your_wine_pos/screens/menu/add_item_screen.dart';
import 'package:drink_your_wine_pos/screens/menu/add_bundle_screen.dart';
import 'package:drink_your_wine_pos/screens/menu/category_settings_screen.dart';
import 'package:drink_your_wine_pos/screens/menu/edit_item_screen.dart';
import 'package:drink_your_wine_pos/screens/menu/edit_bundle_screen.dart';
import 'package:drink_your_wine_pos/screens/menu/menu_screen.dart';
import 'package:drink_your_wine_pos/screens/menu/view_item_screen.dart';
import 'package:drink_your_wine_pos/screens/menu/view_bundle_screen.dart';
import 'package:drink_your_wine_pos/screens/pos/pos_screen.dart';

//profile
import 'package:drink_your_wine_pos/screens/profile/profile_screen.dart';
//reports
import 'package:drink_your_wine_pos/screens/reports/reports_screen.dart';
import 'package:drink_your_wine_pos/screens/settings/printer_settings_screen.dart';
import 'package:drink_your_wine_pos/screens/settings/settings_screen.dart';
// import 'package:drink_your_wine_pos/test_backend.dart';
import 'package:drink_your_wine_pos/screens/settings/receipt_template_screen.dart'; // NEW!
import 'package:drink_your_wine_pos/widgets/employees/activity_log_tab.dart';
import 'package:drink_your_wine_pos/widgets/employees/attendance_tab.dart';
import 'package:drink_your_wine_pos/widgets/employees/profile_tab.dart';
import 'package:drink_your_wine_pos/widgets/employees/sales_history_tab.dart';
import 'package:flutter/material.dart';

class Routes {
  // Route names
  static const String splash = '/';
  static const String login = '/login';
  static const String dashboard = '/dashboard';
  static const String pos = '/pos';
  static const String checkout = '/checkout';

  // MENU ROUTES
  static const String menu = '/menu';
  static const String categorySettings = '/menu/categories';

  static const String addItem = '/menu/item/add';
  static const String editItem = '/menu/item/edit';
  static const String viewItem = '/menu/item/view';

  static const String addBundle = '/menu/bundle/add';
  static const String editBundle = '/menu/bundle/edit';
  static const String viewBundle = '/menu/bundle/view';

  // INVENTORY ROUTES
  static const String inventory = '/inventory';
  static const String addProduct = '/inventory/add';
  static const String editProduct = '/inventory/edit';

  // EMPLOYEE ROUTES
  static const String employees = '/employees';
  static const String addEmployee = '/employees/add';
  static const String editEmployee = '/employees/edit';
  static const String employeeProfile = '/employees/profile';
  static const String activityLog = '/employees/activity-log';
  static const String attendance = '/employees/attendance';
  static const String salesHistory = '/employees/sales-history';
  static const String profileTab = '/employees/profile-tab';

  // EMPLOYEE CLOCK
  static const String clock = '/clock';

  // USER PROFILE
  static const String profile = '/profile';

  // REPORTS & SETTINGS
  static const String reports = '/reports';
  static const String salesReport = '/reports/sales';
  static const String inventoryReport = '/reports/inventory';
  static const String settings = '/settings';
  static const String printerSettings = '/settings/printer';
  static const String receiptTemplate = '/settings/receipt-template'; // NEW!

  // Route generator
  static Route<dynamic> generateRoute(RouteSettings routeSettings) {
    switch (routeSettings.name) {
      case splash:
        return MaterialPageRoute(builder: (_) => const AuthGate());

      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());

      case dashboard:
        return MaterialPageRoute(builder: (_) => const DashboardScreen());

      case pos:
        return MaterialPageRoute(builder: (_) => const POSScreen());

      // MENU ROUTES
      case menu:
        return MaterialPageRoute(builder: (_) => const MenuScreen());

      case categorySettings:
        return MaterialPageRoute(
            builder: (_) => const CategorySettingsScreen());

      case addItem:
        return MaterialPageRoute(builder: (_) => const AddItemScreen());

      case editItem:
        final itemData = routeSettings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => EditItemScreen(itemData: itemData),
        );

      case viewItem:
        final itemData = routeSettings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => ViewItemScreen(itemData: itemData),
        );

      case addBundle:
        return MaterialPageRoute(builder: (_) => const AddBundleScreen());

      case editBundle:
        final bundleData = routeSettings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => EditBundleScreen(bundleData: bundleData),
        );

      case viewBundle:
        final bundleData = routeSettings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => ViewBundleScreen(bundleData: bundleData),
        );

      // INVENTORY ROUTES
      case inventory:
        return MaterialPageRoute(builder: (_) => const InventoryScreen());

      case addProduct:
        final preSelected =
            (routeSettings.arguments as List?)?.cast<Map<String, dynamic>>();
        return MaterialPageRoute(
          builder: (_) =>
              InventoryTransactionScreen(preSelectedItems: preSelected),
        );

      case editProduct:
        final productData = routeSettings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => EditProductScreen(productData: productData),
        );

      case '/inventory/transaction/view': // Use a string or constant
        final txId = routeSettings.arguments as String;
        return MaterialPageRoute(
          builder: (_) => InventoryTransactionDetailScreen(transactionId: txId),
        );

      // EMPLOYEE ROUTES
      case employees:
        return MaterialPageRoute(builder: (_) => const EmployeesScreen());

      case addEmployee:
        return MaterialPageRoute(builder: (_) => const AddEmployeeScreen());

      case editEmployee:
        final employeeData = routeSettings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => EditEmployeeScreen(employeeData: employeeData),
        );

      case employeeProfile:
        final employeeData = routeSettings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => EmployeeProfileScreen(employeeData: employeeData),
        );

      // CLOCK ROUTE
      case clock:
        return MaterialPageRoute(builder: (_) => const EmployeeClockScreen());

      case activityLog:
        final employeeData =
            routeSettings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) => ActivityLogTab(employeeData: employeeData),
        );

      case attendance:
        final employeeData =
            routeSettings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) => AttendanceTab(employeeData: employeeData),
        );

      case salesHistory:
        final employeeData =
            routeSettings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) => SalesHistoryTab(employeeData: employeeData),
        );

      case profileTab:
        final employeeData =
            routeSettings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) => ProfileTab(employeeData: employeeData),
        );

      // USER PROFILE ROUTE
      case profile:
        return MaterialPageRoute(builder: (_) => const ProfileScreen());

      // REPORTS ROUTES
      case reports:
        return MaterialPageRoute(builder: (_) => const ReportsScreen());

      // SETTINGS ROUTES
      case settings:
        return MaterialPageRoute(builder: (_) => const SettingsScreen());

      case printerSettings:
        return MaterialPageRoute(builder: (_) => const PrinterSettingsScreen());

      case receiptTemplate: // NEW!
        return MaterialPageRoute(builder: (_) => const ReceiptTemplateScreen());

      // inventory ROUTES
      case inventoryReport:
        return MaterialPageRoute(builder: (_) => const InventoryScreen());

      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('No route defined for ${routeSettings.name}'),
            ),
          ),
        );
    }
  }
}
