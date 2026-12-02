import 'dart:io';

import 'package:flutter/material.dart';

import '../data/disease_guide.dart';
import '../services/classifier.dart';

class ResultScreen extends StatelessWidget {
  final File image;
  final ClassificationResult result;

  /// Below this confidence we warn the user the result may be unreliable
  /// (e.g. the photo isn't a leaf, or the crop isn't supported).
  static const lowConfidence = 0.5;

  const ResultScreen({super.key, required this.image, required this.result});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final best = result.best;
    final guide = guideFor(best.rawLabel);
    final color = best.isHealthy ? Colors.green : Colors.orange.shade800;

    return Scaffold(
      appBar: AppBar(title: const Text('Diagnosis')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 1,
              child: Image.file(image, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 16),

          // ---- Crop mismatch warning ----
          if (result.looksLikeOtherCrop)
            Card(
              color: Colors.red.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'This leaf looks more like '
                        '${result.unrestrictedBest.crop} '
                        '(${result.unrestrictedBest.condition}, '
                        '${(result.unrestrictedBest.confidence * 100).toStringAsFixed(0)}%) '
                        'than ${best.crop}. Check that you chose the right '
                        'crop, or retake the photo.',
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ---- Main result ----
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(
                      best.isHealthy ? Icons.check_circle : Icons.warning,
                      color: color,
                      size: 32,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(best.condition,
                          style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold, color: color)),
                    ),
                  ]),
                  const SizedBox(height: 4),
                  Text(
                    result.selectedCropKey != null
                        ? 'Crop: ${best.crop} (selected)'
                        : 'Crop: ${best.crop} (auto-detected)',
                    style: theme.textTheme.titleMedium,
                  ),
                  if (result.classesForCrop == 1) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Note: the model only knows healthy ${best.crop} '
                      'leaves, so it cannot detect diseases for this crop.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 12),
                  _ConfidenceBar(value: best.confidence, color: color),
                  if (best.confidence < lowConfidence ||
                      (result.cropMatch < 0.25 && !result.looksLikeOtherCrop)) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Low confidence. Retake the photo with one clear leaf '
                      'filling the frame, or the crop may not be supported.',
                      style: TextStyle(color: Colors.red),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(guide.summary),
                ],
              ),
            ),
          ),

          // ---- Image processing ----
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(result.processedPng,
                        width: 96, height: 96, filterQuality: FilterQuality.none),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('What the model saw',
                            style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          'Rotation fixed → centre square cropped → '
                          'resized to 224×224 → colours scaled to 0–1. '
                          'Checked against ${result.classesForCrop} '
                          '${result.classesForCrop == 1 ? 'class' : 'classes'}.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ---- Other possibilities ----
          if (result.top.length > 1)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Other possibilities',
                        style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    for (final p in result.top.skip(1))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(children: [
                          Expanded(child: Text('${p.crop} – ${p.condition}')),
                          Text('${(p.confidence * 100).toStringAsFixed(1)}%'),
                        ]),
                      ),
                  ],
                ),
              ),
            ),

          // ---- Actionable guidance (offline) ----
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('What to do', style: theme.textTheme.titleMedium),
                  if (!best.isHealthy) ...[
                    const SizedBox(height: 8),
                    Text('Cause: ${guide.cause}',
                        style: const TextStyle(fontStyle: FontStyle.italic)),
                  ],
                  if (guide.symptoms.isNotEmpty)
                    _Section('Symptoms to confirm', guide.symptoms,
                        Icons.search),
                  _Section('Recommended actions', guide.actions,
                      Icons.medical_services),
                  _Section('Prevention', guide.prevention, Icons.shield),
                  const SizedBox(height: 12),
                  Text(
                    'Guidance is general. Follow local agricultural extension '
                    'advice and always read pesticide labels.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 8),
          Text(
            'On-device · preprocess ${result.preprocessTime.inMilliseconds} ms'
            ' · inference ${result.inferenceTime.inMilliseconds} ms',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.camera_alt),
            label: const Text('Scan another leaf'),
          ),
        ],
      ),
    );
  }
}

class _ConfidenceBar extends StatelessWidget {
  final double value;
  final Color color;
  const _ConfidenceBar({required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Confidence: ${(value * 100).toStringAsFixed(1)}%'),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 10,
            color: color,
            backgroundColor: color.withValues(alpha: 0.15),
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<String> items;
  final IconData icon;
  const _Section(this.title, this.items, this.icon);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 18),
            const SizedBox(width: 6),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 4),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(left: 24, top: 2),
              child: Text('• $item'),
            ),
        ],
      ),
    );
  }
}
