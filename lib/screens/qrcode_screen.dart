import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cmsc23/models/item_model.dart';
import 'package:cmsc23/providers/item_provider.dart';
import 'package:cmsc23/providers/auth_provider.dart';

class QRcodeScreen extends StatefulWidget {
  final ItemModel item;
  const QRcodeScreen({super.key, required this.item});

  @override
  State<QRcodeScreen> createState() => _QRcodeScreenState();
}

class _QRcodeScreenState extends State<QRcodeScreen> {
  String? _claimerUsername;
  StreamSubscription? _statusSub;

  @override
  void initState() {
    super.initState();
    _loadUsername();
    _listenForCompletion();
  }

  Future<void> _loadUsername() async {
    final username = await context.read<AuthProvider>().getUsername(
      widget.item.claimerId ?? '',
    );
    if (mounted) setState(() => _claimerUsername = username);
  }

  // After succesful transaction (QR scanned by claimer), returns back to reservations screen
  void _listenForCompletion() {
    _statusSub = context
        .read<ItemProvider>()
        .itemService
        .getItemsByOwner(widget.item.ownerId)
        .listen((items) {
          final updated = items.firstWhere(
            (i) => i.id == widget.item.id,
            orElse: () => widget.item,
          );
          if (updated.status == 'completed' && mounted) {
            Navigator.pop(context);
          }
        });
  }

  @override
  void dispose() {
    _statusSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final qrData = jsonEncode({
      'itemId': widget.item.id,
      'ownerId': widget.item.ownerId,
      'claimerId': widget.item.claimerId,
      'status': widget.item.status,
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reservation QR Code'),
        backgroundColor: const Color(0xFF0C5C2E),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Show this QR at pickup to complete transaction',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: QrImageView(
                  data: qrData,
                  version: QrVersions.auto,
                  size: 240,
                ),
              ),
              const SizedBox(height: 32),
              _infoRow('Item', widget.item.productName),
              _infoRow('Reserved by', '@${_claimerUsername ?? '…'}'),
              _infoRow('Status', 'Reserved'),
              _infoRow('Pickup at', widget.item.locationAddress),
              _infoRow(
                'Expires',
                widget.item.expirationDate.toLocal().toString().split(' ')[0],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
