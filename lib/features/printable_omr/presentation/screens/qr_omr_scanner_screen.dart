import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/repositories/printable_omr_repository.dart';
import '../../../../core/theme/app_theme.dart';
import 'omr_pack_result_screen.dart';
import '../../../../core/widgets/feature_gate.dart';

/// Scans a Prep404 printable OMR QR code or accepts its short set code.
class QrOmrScannerScreen extends StatefulWidget {
  const QrOmrScannerScreen({super.key});

  @override
  State<QrOmrScannerScreen> createState() => _QrOmrScannerScreenState();
}

class _QrOmrScannerScreenState extends State<QrOmrScannerScreen> {
  final _codeController = TextEditingController();
  bool _isResolving = false;
  String? _lastFailedQrCode;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _resolveCode(String rawCode, {bool fromScanner = false}) async {
    final trimmed = rawCode.trim();
    if (_isResolving || trimmed.isEmpty) return;
    if (fromScanner && _lastFailedQrCode == trimmed) return;
    setState(() => _isResolving = true);

    try {
      final pack = await PrintableOmrRepository().resolvePack(trimmed);
      _lastFailedQrCode = null;
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => OmrPackResultScreen(pack: pack),
        ),
      );
    } catch (error) {
      if (fromScanner) _lastFailedQrCode = trimmed;
      if (!mounted) return;
      setState(() => _isResolving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: context.colors.dangerRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) =>
      FeatureGate(feature: 'omrScanner', builder: _page);

  Widget _page(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.surface,
        title: Text(
          'Scan Printable OMR',
          style: TextStyle(color: colors.textPrimary, fontSize: 17),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              child: Text(
                'Point your camera at the QR code on page one of your Prep404 practice pack.',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.textSecondary, height: 1.4),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MobileScanner(
                        onDetect: (capture) {
                          final values = capture.barcodes
                              .map((barcode) => barcode.rawValue)
                              .whereType<String>()
                              .toList(growable: false);
                          if (values.isNotEmpty) {
                            _resolveCode(values.first, fromScanner: true);
                          }
                        },
                      ),
                      IgnorePointer(
                        child: Center(
                          child: Container(
                            width: 240,
                            height: 240,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: colors.primary,
                                width: 3,
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                      ),
                      if (_isResolving)
                        ColoredBox(
                          color: Colors.black54,
                          child: Center(
                            child: CircularProgressIndicator(
                              color: colors.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _codeController,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.go,
                      onSubmitted: _resolveCode,
                      decoration: InputDecoration(
                        hintText: 'Enter set code',
                        filled: true,
                        fillColor: colors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: colors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: colors.border),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 15,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    tooltip: 'Open set',
                    onPressed: _isResolving
                        ? null
                        : () => _resolveCode(_codeController.text),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(52, 52),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
