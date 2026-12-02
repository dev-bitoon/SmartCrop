import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// SmartCrop's in-app camera. Pops with the captured [File], or null.
///
/// The square viewfinder shows exactly the centre square of the photo, which
/// is the region the classifier crops and analyses, so what the farmer frames
/// is what the model sees.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  String? _cameraError;
  bool _busy = false;
  FlashMode _flash = FlashMode.off;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _cameraError = 'No camera found on this device.');
        return;
      }
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      await controller.setFlashMode(FlashMode.off);
      _flash = FlashMode.off;
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _cameraError = null;
      });
    } on CameraException catch (e) {
      setState(() => _cameraError = e.code == 'CameraAccessDenied'
          ? 'Camera permission denied.\nEnable it in Settings to scan leaves.'
          : 'Camera error: ${e.description}');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    if (state == AppLifecycleState.inactive) {
      if (c == null) return;
      _controller = null;
      c.dispose();
      if (mounted) setState(() {});
    } else if (state == AppLifecycleState.resumed && _controller == null) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    SystemChrome.setPreferredOrientations([]);
    super.dispose();
  }

  Future<void> _toggleFlash() async {
    final c = _controller;
    if (c == null) return;
    final next = _flash == FlashMode.off ? FlashMode.torch : FlashMode.off;
    await c.setFlashMode(next);
    setState(() => _flash = next);
  }

  Future<void> _capture() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized || _busy) return;
    setState(() => _busy = true);
    try {
      final shot = await c.takePicture();
      if (_flash == FlashMode.torch) {
        await c.setFlashMode(FlashMode.off);
        _flash = FlashMode.off;
      }
      if (!mounted) return;
      Navigator.of(context).pop(File(shot.path));
    } on CameraException catch (e) {
      if (mounted) setState(() => _busy = false);
      _showError('Capture failed: ${e.description}');
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            _topBar(),
            const SizedBox(height: 8),
            _statusLine(),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: AspectRatio(aspectRatio: 1, child: _viewfinder()),
            ),
            const SizedBox(height: 12),
            const Text(
              'Fit ONE leaf inside the square',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 4),
            const Text(
              'Daylight · plain background · hold steady',
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
            const Spacer(),
            _bottomBar(),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 8, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            color: Colors.white,
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          const SizedBox(width: 4),
          const Text(
            'Scan a leaf',
            style: TextStyle(
                color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Flash',
            color: Colors.white,
            onPressed: _controller == null ? null : _toggleFlash,
            icon: Icon(_flash == FlashMode.off ? Icons.flash_off : Icons.flash_on),
          ),
        ],
      ),
    );
  }

  Widget _statusLine() {
    return const Text(
      'Only the area inside the square is analysed',
      style: TextStyle(color: Colors.white70, fontSize: 13),
    );
  }

  Widget _viewfinder() {
    final c = _controller;
    Widget content;
    if (_cameraError != null) {
      content = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_cameraError!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white)),
        ),
      );
    } else if (c == null || !c.value.isInitialized) {
      content = const Center(child: CircularProgressIndicator());
    } else {
      // previewSize is reported in landscape; swap for portrait.
      final size = c.value.previewSize!;
      content = FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: size.height,
          height: size.width,
          child: CameraPreview(c),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(color: Colors.grey.shade900, child: content),
          const IgnorePointer(child: CustomPaint(painter: _FramePainter())),
          if (_busy)
            Container(
              color: Colors.black54,
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Capturing…',
                      style: TextStyle(color: Colors.white)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _bottomBar() {
    final enabled = _controller != null && !_busy;
    return GestureDetector(
      onTap: enabled ? _capture : null,
      child: Container(
        width: 84,
        height: 84,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
        ),
        padding: const EdgeInsets.all(6),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: enabled ? Colors.white : Colors.white38,
          ),
          child: const Icon(Icons.camera_alt, color: Color(0xFF2E7D32), size: 34),
        ),
      ),
    );
  }
}

/// Green corner brackets marking the analysed square.
class _FramePainter extends CustomPainter {
  const _FramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF66BB6A)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    const inset = 14.0;
    final arm = size.width * 0.14;
    final l = inset, t = inset, r = size.width - inset, b = size.height - inset;
    for (final corner in [
      [Offset(l, t + arm), Offset(l, t), Offset(l + arm, t)],
      [Offset(r - arm, t), Offset(r, t), Offset(r, t + arm)],
      [Offset(l, b - arm), Offset(l, b), Offset(l + arm, b)],
      [Offset(r - arm, b), Offset(r, b), Offset(r, b - arm)],
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(corner[0].dx, corner[0].dy)
          ..lineTo(corner[1].dx, corner[1].dy)
          ..lineTo(corner[2].dx, corner[2].dy),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
