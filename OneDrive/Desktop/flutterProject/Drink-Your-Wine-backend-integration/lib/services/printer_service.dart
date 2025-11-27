import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class PrinterService {
  static final PrinterService _instance = PrinterService._internal();
  factory PrinterService() => _instance;
  PrinterService._internal();

  BluetoothDevice? connectedDevice;
  BluetoothCharacteristic? writeCharacteristic;

  // Scan for Bluetooth devices
  Stream<List<ScanResult>> scanForDevices() {
    FlutterBluePlus.startScan(timeout: const Duration(seconds: 10));
    return FlutterBluePlus.scanResults;
  }

  // Stop scanning
  void stopScan() {
    FlutterBluePlus.stopScan();
  }

  // Connect to a device
  Future<bool> connectToDevice(BluetoothDevice device) async {
    try {
      await device.connect(timeout: const Duration(seconds: 15));
      connectedDevice = device;

      // Discover services
      List<BluetoothService> services = await device.discoverServices();

      // Find write characteristic
      for (var service in services) {
        for (var characteristic in service.characteristics) {
          if (characteristic.properties.write) {
            writeCharacteristic = characteristic;
            break;
          }
        }
      }

      return true;
    } catch (e) {
      print('Connection error: $e');
      return false;
    }
  }

  // Disconnect from device
  Future<void> disconnect() async {
    if (connectedDevice != null) {
      await connectedDevice!.disconnect();
      connectedDevice = null;
      writeCharacteristic = null;
    }
  }

  // Check connection status
  bool get isConnected => connectedDevice != null;

  // Print test receipt
  Future<bool> printTest() async {
    if (writeCharacteristic == null) return false;

    try {
      final profile = await CapabilityProfile.load();
      final generator = Generator(PaperSize.mm80, profile);
      List<int> bytes = [];

      bytes += generator.text('Drink Your Wine Cafe',
          styles: const PosStyles(align: PosAlign.center, bold: true));
      bytes += generator.text('Test Print',
          styles: const PosStyles(align: PosAlign.center));
      bytes += generator.hr();
      bytes += generator.text('Printer Connected Successfully!');
      bytes += generator.feed(2);
      bytes += generator.cut();

      await writeCharacteristic!.write(bytes, withoutResponse: false);
      return true;
    } catch (e) {
      print('Print error: $e');
      return false;
    }
  }

  // Get connected device name
  String? get connectedDeviceName => connectedDevice?.platformName;
}
