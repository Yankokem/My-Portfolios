import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../services/printer_service.dart';
import '../../widgets/compact_side_bar.dart';
import '../../widgets/page_header.dart';

class PrinterSettingsScreen extends StatefulWidget {
  const PrinterSettingsScreen({super.key});

  @override
  State<PrinterSettingsScreen> createState() => _PrinterSettingsScreenState();
}

class _PrinterSettingsScreenState extends State<PrinterSettingsScreen> {
  final PrinterService _printerService = PrinterService();
  List<ScanResult> _scanResults = [];
  bool _isScanning = false;
  bool _isConnecting = false;
  StreamSubscription<List<ScanResult>>? _scanSubscription;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    await [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();
  }

  void _startScan() async {
    setState(() {
      _isScanning = true;
      _scanResults = [];
    });

    _scanSubscription = _printerService.scanForDevices().listen((results) {
      if (mounted) {
        setState(() {
          _scanResults = results;
        });
      }
    });

    await Future.delayed(const Duration(seconds: 10));
    _stopScan();
  }

  void _stopScan() {
    _scanSubscription?.cancel();
    _printerService.stopScan();
    if (mounted) {
      setState(() {
        _isScanning = false;
      });
    }
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    setState(() {
      _isConnecting = true;
    });

    bool success = await _printerService.connectToDevice(device);

    if (mounted) {
      setState(() {
        _isConnecting = false;
      });
    }

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Connected to printer!'),
          backgroundColor: Colors.green,
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to connect'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _disconnect() async {
    await _printerService.disconnect();
    if (mounted) {
      setState(() {});
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Disconnected from printer')),
      );
    }
  }

  Future<void> _printTest() async {
    bool success = await _printerService.printTest();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Test print sent!' : 'Print failed'),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          const CompactSideBar(currentRoute: '/settings'),
          Expanded(
            child: Column(
              children: [
                const PageHeader(title: 'Printer Settings'),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Status Card
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      _printerService.isConnected
                                          ? Icons.check_circle
                                          : Icons.error_outline,
                                      color: _printerService.isConnected
                                          ? Colors.green
                                          : Colors.grey,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Printer Status',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                              fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _printerService.isConnected
                                      ? 'Connected: ${_printerService.connectedDeviceName ?? "Unknown"}'
                                      : 'No printer connected',
                                  style: TextStyle(
                                    color: _printerService.isConnected
                                        ? Colors.green
                                        : Colors.grey,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (_printerService.isConnected) ...[
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      ElevatedButton.icon(
                                        onPressed: _printTest,
                                        icon: const Icon(Icons.print),
                                        label: const Text('Test Print'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.blue,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      OutlinedButton.icon(
                                        onPressed: _disconnect,
                                        icon: const Icon(
                                            Icons.bluetooth_disabled),
                                        label: const Text('Disconnect'),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Scan Card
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
                                    Text(
                                      'Available Devices',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                              fontWeight: FontWeight.bold),
                                    ),
                                    ElevatedButton.icon(
                                      onPressed:
                                          _isScanning ? _stopScan : _startScan,
                                      icon: Icon(_isScanning
                                          ? Icons.stop
                                          : Icons.bluetooth_searching),
                                      label:
                                          Text(_isScanning ? 'Stop' : 'Scan'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                if (_isScanning)
                                  const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(20),
                                      child: CircularProgressIndicator(),
                                    ),
                                  )
                                else if (_scanResults.isEmpty)
                                  const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(20),
                                      child: Text(
                                          'No devices found. Tap "Scan" to search.'),
                                    ),
                                  )
                                else
                                  ListView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: _scanResults.length,
                                    itemBuilder: (context, index) {
                                      final result = _scanResults[index];
                                      final device = result.device;
                                      final name =
                                          device.platformName.isNotEmpty
                                              ? device.platformName
                                              : 'Unknown Device';

                                      return Card(
                                        margin:
                                            const EdgeInsets.only(bottom: 8),
                                        child: ListTile(
                                          leading: const Icon(Icons.print),
                                          title: Text(name),
                                          subtitle:
                                              Text(device.remoteId.toString()),
                                          trailing: _isConnecting
                                              ? const SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                  ),
                                                )
                                              : ElevatedButton(
                                                  onPressed: () =>
                                                      _connectToDevice(device),
                                                  child: const Text('Connect'),
                                                ),
                                        ),
                                      );
                                    },
                                  ),
                              ],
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

  @override
  void dispose() {
    _scanSubscription?.cancel();
    _printerService.stopScan();
    super.dispose();
  }
}