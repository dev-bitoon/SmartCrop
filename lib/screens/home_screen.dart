import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/classifier.dart';
import 'result_screen.dart';

class HomeScreen extends StatefulWidget {
  final PlantDiseaseClassifier classifier;
  const HomeScreen({super.key, required this.classifier});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _picker = ImagePicker();
  bool _loadingModel = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  Future<void> _loadModel() async {
    try {
      await widget.classifier.load();
    } catch (e) {
      _error = 'Failed to load model: $e';
    }
    if (mounted) setState(() => _loadingModel = false);
  }

  @override
  void dispose() {
    widget.classifier.close();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    if (_busy) return;
    try {
      final shot = await _picker.pickImage(
        source: source,
        maxWidth: 1024, // downscale early: faster decode, less memory
        maxHeight: 1024,
        imageQuality: 90,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (shot == null) return;

      setState(() => _busy = true);
      final file = File(shot.path);
      final result = await widget.classifier.classify(file);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ResultScreen(image: file, result: result),
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not analyse image: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ready = !_loadingModel && _error == null && !_busy;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Row(
                children: [
                  Image.asset('assets/icon/app_logo_rounded.png',
                      width: 48, height: 48),
                  const SizedBox(width: 12),
                  Text('SmartCrop',
                      style: theme.textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Take a photo of a single leaf to check it for disease. '
                'Works fully offline.',
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              _StatusChip(loading: _loadingModel, error: _error),
              const Spacer(),
              _TipsCard(),
              const Spacer(),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Column(children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 8),
                    Text('Analysing leaf…'),
                  ]),
                ),
              FilledButton.icon(
                onPressed: ready ? () => _pick(ImageSource.camera) : null,
                icon: const Icon(Icons.camera_alt),
                label: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text('Take Photo', style: TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: ready ? () => _pick(ImageSource.gallery) : null,
                icon: const Icon(Icons.photo_library),
                label: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text('Choose from Gallery'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final bool loading;
  final String? error;
  const _StatusChip({required this.loading, this.error});

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Row(children: [
        SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2)),
        SizedBox(width: 8),
        Text('Loading on-device model…'),
      ]);
    }
    if (error != null) {
      return Text(error!, style: const TextStyle(color: Colors.red));
    }
    return const Row(children: [
      Icon(Icons.offline_bolt, color: Colors.green),
      SizedBox(width: 8),
      Text('Model ready · 38 classes · offline'),
    ]);
  }
}

class _TipsCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.secondaryContainer,
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tips for a good photo',
                style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('• Fill the frame with one leaf, centred'),
            Text('• Use daylight; avoid harsh shadows'),
            Text('• Plain background works best'),
            Text('• Hold steady so the photo is sharp'),
            SizedBox(height: 8),
            Text(
              'Supported crops: apple, blueberry, cherry, corn, grape, orange, '
              'peach, bell pepper, potato, raspberry, soybean, squash, '
              'strawberry, tomato.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
