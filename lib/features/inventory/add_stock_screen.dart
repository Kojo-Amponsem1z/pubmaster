import 'package:flutter/material.dart';
import '../../core/utils/barcode_scanner.dart';

class AddStockScreen extends StatefulWidget {
  const AddStockScreen({super.key});

  @override
  State<AddStockScreen> createState() => _AddStockScreenState();
}

class _AddStockScreenState extends State<AddStockScreen> {
  String? scannedBarcode;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Stock')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (scannedBarcode != null)
              Text(
                'Scanned: $scannedBarcode',
                style: const TextStyle(fontSize: 18),
              ),
            const SizedBox(height: 24),

            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BarcodeScannerPage(
                      onDetect: (code) {
                        setState(() {
                          scannedBarcode = code;
                        });
                      },
                    ),
                  ),
                );
              },
              child: const Text('Scan Barcode'),
            ),
          ],
        ),
      ),
    );
  }
}
