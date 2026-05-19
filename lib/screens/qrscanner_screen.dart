import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:cmsc23/providers/item_provider.dart';
import 'package:cmsc23/services/firebase_auth_api.dart';

class QRScannerScreen extends StatefulWidget {
  final String expectedItemId;
  const QRScannerScreen({super.key, required this.expectedItemId});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  static const _green = Color(0xFF0C5C2E);
  final MobileScannerController _scannerController = MobileScannerController();
  bool _isProcessing = false;

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final rawValue = capture.barcodes.first.rawValue;
    if (rawValue == null) return;

    setState(() => _isProcessing = true);
    await _scannerController.stop();
    if (!mounted) return;

    try {
      final data = jsonDecode(rawValue);
      final itemId = data['itemId'] as String?;
      final claimerId = data['claimerId'] as String?;
      final status = data['status'] as String?;

      final currentUid = FirebaseAuthAPI.auth.currentUser?.uid;

      // Validation checks
      if (itemId == null || claimerId == null || status == null) {
        _showError('Invalid QR code.');
        return;
      }
      if (claimerId != currentUid) {
        _showError('This QR code is not for your reservation.');
        return;
      }
      if (status != 'reserved') {
        _showError('This reservation is not in a valid state.');
        return;
      }
      if (itemId != widget.expectedItemId) {
        _showError('This QR code is for a different item.');
        return;
      }

      // Complete the transaction
      final itemProv = context.read<ItemProvider>();
      final error = await itemProv.completeTransaction(itemId);

      if (!mounted) return;

      if (error != null) {
        _showError('Failed to complete transaction: $error');
        return;
      }

      // Success
      _showSuccess();
    } catch (e) {
      _showError('Could not read QR code.');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _isProcessing = false);
    _scannerController.start();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showSuccess() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: _green),
            SizedBox(width: 8),
            Flexible(
              child: Text('Transaction Complete'),
            ),
          ],
        ),
        content: const Text('The reservation has been successfully completed!'),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx); // close dialog
              Navigator.pop(context); // close scanner
            },
            style: ElevatedButton.styleFrom(backgroundColor: _green),
            child: const Text('Done', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        backgroundColor: _green,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          MobileScanner(controller: _scannerController, onDetect: _onDetect),
          // Overlay with scan window
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          // Instruction text
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Point your camera at the QR code to complete transaction',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
          ),
          // Processing indicator
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}
