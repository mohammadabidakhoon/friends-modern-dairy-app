import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

class QrTagScannerPage extends StatefulWidget {
  final String title;
  const QrTagScannerPage({super.key, this.title = 'Scan Animal QR Ear-Tag'});

  @override
  State<QrTagScannerPage> createState() => _QrTagScannerPageState();
}

class _QrTagScannerPageState extends State<QrTagScannerPage> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
  );
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw != null && raw.trim().isNotEmpty) {
        _handled = true;
        final cleaned = raw.trim().split('/').last.trim();
        Navigator.of(context).pop(cleaned);
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: const Color(0xFF1B4332),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            tooltip: 'Toggle Torch (Barn Lighting)',
            onPressed: () => _controller.toggleTorch(),
          ),
          IconButton(
            icon: const Icon(Icons.cameraswitch),
            tooltip: 'Switch Camera',
            onPressed: () => _controller.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.greenAccent, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            bottom: 36,
            left: 24,
            right: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Align the cow’s QR ear-tag inside the green frame.\nUse the torch icon at top-right in dim sheds.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TagIdScanField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final ValueChanged<String>? onScanned;

  const TagIdScanField({
    super.key,
    required this.controller,
    this.label = 'Ear Tag ID',
    this.onScanned,
  });

  Future<void> _scan(BuildContext context) async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => QrTagScannerPage(title: 'Scan $label')),
    );
    if (result != null && result.isNotEmpty) {
      controller.text = result;
      if (onScanned != null) onScanned!(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            decoration: InputDecoration(labelText: label),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          style: IconButton.styleFrom(backgroundColor: const Color(0xFF1B4332)),
          icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
          tooltip: 'Scan QR Ear-Tag',
          onPressed: () => _scan(context),
        ),
      ],
    );
  }
}

void showPrintableQrDialog(BuildContext context, {required String tagId, required String name, required String breed}) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Ear-Tag QR: $tagId'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.black, width: 2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                QrImageView(
                  data: tagId,
                  version: QrVersions.auto,
                  size: 190.0,
                  backgroundColor: Colors.white,
                ),
                const SizedBox(height: 6),
                Text(tagId, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                Text('$name ($breed)', style: const TextStyle(fontSize: 12, color: Colors.black87)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Tip: Use the Print PDF icon in the Herd Registry top bar to export all tags onto a single A4 sheet.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
      ],
    ),
  );
}
