import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/classifier.dart';
import 'camera_screen.dart';
import 'result_screen.dart';

/// Sentinel for the "Not sure" (auto-detect over all crops) choice.
const _autoDetect = '__auto__';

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
  String? _selectedCrop; // crop key, _autoDetect, or null (not chosen yet)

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

  String? get _cropFilter =>
      _selectedCrop == _autoDetect ? null : _selectedCrop;

  String get _cropName => _cropFilter == null
      ? 'plant'
      : cropDisplayName(_cropFilter!);

  Future<void> _openCamera() async {
    final file = await Navigator.of(context).push<File>(
      MaterialPageRoute(builder: (_) => CameraScreen(cropName: _cropName)),
    );
    if (file != null) await _analyse(file);
  }

  Future<void> _openGallery() async {
    final shot = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
    );
    if (shot != null) await _analyse(File(shot.path));
  }

  Future<void> _analyse(File file) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result =
          await widget.classifier.classify(file, cropKey: _cropFilter);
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
    final modelOk = !_loadingModel && _error == null;
    final ready = modelOk && !_busy && _selectedCrop != null;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                children: [
                  Row(children: [
                    Image.asset('assets/icon/app_logo_rounded.png',
                        width: 48, height: 48),
                    const SizedBox(width: 12),
                    Text('SmartCrop',
                        style: theme.textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 8),
                  Text(
                    'Check a leaf for disease. Works fully offline.',
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 12),
                  _StatusChip(loading: _loadingModel, error: _error),
                  const SizedBox(height: 24),
                  Text('1. Choose your crop',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    'SmartCrop only looks for diseases of the crop you pick, '
                    'so the diagnosis matches your plant.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  if (modelOk) _cropChips(),
                  const SizedBox(height: 24),
                  Text('2. Scan a leaf',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const _TipsCard(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_busy)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                              width: 18,
                              height: 18,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2)),
                          SizedBox(width: 10),
                          Text('Processing image and analysing leaf…'),
                        ],
                      ),
                    ),
                  if (modelOk && _selectedCrop == null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('Choose a crop above to start',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: theme.colorScheme.error)),
                    ),
                  FilledButton.icon(
                    onPressed: ready ? _openCamera : null,
                    icon: const Icon(Icons.camera_alt),
                    label: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        _selectedCrop == null
                            ? 'Take Photo'
                            : 'Take Photo of $_cropName Leaf',
                        style: const TextStyle(fontSize: 17),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: ready ? _openGallery : null,
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Use a photo from the gallery'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cropChips() {
    final keys = widget.classifier.cropKeys;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final k in keys)
          ChoiceChip(
            label: Text(cropDisplayName(k)),
            selected: _selectedCrop == k,
            onSelected: (_) => setState(() => _selectedCrop = k),
          ),
        ChoiceChip(
          avatar: const Icon(Icons.help_outline, size: 18),
          label: const Text('Not sure'),
          selected: _selectedCrop == _autoDetect,
          onSelected: (_) => setState(() => _selectedCrop = _autoDetect),
        ),
      ],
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
  const _TipsCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.secondaryContainer,
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tips for a good photo',
                style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('• Fit one leaf inside the square, filling most of it'),
            Text('• Use daylight; avoid harsh shadows'),
            Text('• A plain background works best'),
            Text('• Hold steady so the photo is sharp'),
          ],
        ),
      ),
    );
  }
}
