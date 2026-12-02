import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

/// "Tomato___Late_blight" -> "Tomato"
String cropKeyOf(String rawLabel) => rawLabel.split('___').first;

/// Human-friendly crop name from a label prefix, e.g. "Corn_(maize)" -> "Corn".
String cropDisplayName(String cropKey) => cropKey
    .replaceAll('_(including_sour)', '')
    .replaceAll('_(maize)', '')
    .replaceAll('Pepper_bell', 'Bell Pepper')
    .replaceAll('_', ' ')
    .trim();

/// One ranked prediction from the model.
class Prediction {
  final int index;
  final String rawLabel;
  final double confidence;

  const Prediction(this.index, this.rawLabel, this.confidence);

  String get cropKey => cropKeyOf(rawLabel);

  String get crop => cropDisplayName(cropKey);

  /// "Tomato___Late_blight" -> "Late blight"
  String get condition {
    final parts = rawLabel.split('___');
    if (parts.length < 2) return rawLabel;
    var c = parts[1].replaceAll('_', ' ').trim();
    if (c.toLowerCase() == 'healthy') return 'Healthy';
    return c[0].toUpperCase() + c.substring(1);
  }

  bool get isHealthy => rawLabel.toLowerCase().endsWith('healthy');
}

class ClassificationResult {
  /// Top predictions (restricted to [selectedCropKey] when one was chosen).
  final List<Prediction> top;

  /// The model's best guess over all 38 classes, ignoring the crop filter.
  /// Used to warn when the photo looks like a different crop.
  final Prediction unrestrictedBest;

  /// Crop the user selected, or null for auto-detect.
  final String? selectedCropKey;

  /// Share of the model's total probability that fell on the selected crop
  /// (1.0 for auto-detect). Low values mean the leaf doesn't look like it.
  final double cropMatch;

  /// Number of classes the model knows for the selected crop.
  final int classesForCrop;

  /// The exact 224x224 image fed to the model, as PNG bytes.
  final Uint8List processedPng;

  final Duration preprocessTime;
  final Duration inferenceTime;

  const ClassificationResult({
    required this.top,
    required this.unrestrictedBest,
    required this.selectedCropKey,
    required this.cropMatch,
    required this.classesForCrop,
    required this.processedPng,
    required this.preprocessTime,
    required this.inferenceTime,
  });

  Prediction get best => top.first;

  /// True when a crop was selected but the model strongly thinks it's another.
  bool get looksLikeOtherCrop =>
      selectedCropKey != null &&
      unrestrictedBest.cropKey != selectedCropKey &&
      unrestrictedBest.confidence > 0.6 &&
      cropMatch < 0.25;
}

/// Wraps the Kaggle "rishitdagli/plant-disease" TFLite model
/// (MobileNetV2 trained on PlantVillage, 38 classes).
///
/// Everything here runs on-device; the model and labels ship as app assets,
/// so no network connection is ever required.
class PlantDiseaseClassifier {
  static const _modelAsset = 'assets/models/plant_disease.tflite';
  static const _labelsAsset = 'assets/models/labels.json';

  Interpreter? _interpreter;
  late List<String> _labels;
  late List<int> _inputShape; // [1, H, W, 3]
  late TensorType _inputType;
  late List<int> _outputShape; // [1, 38]

  bool get isReady => _interpreter != null;
  int get inputSize => _inputShape[1];

  /// Crop keys in label order, e.g. ["Apple", "Blueberry", ...].
  List<String> get cropKeys {
    final seen = <String>[];
    for (final l in _labels) {
      final k = cropKeyOf(l);
      if (!seen.contains(k)) seen.add(k);
    }
    return seen;
  }

  int classCountFor(String cropKey) =>
      _labels.where((l) => cropKeyOf(l) == cropKey).length;

  Future<void> load() async {
    if (_interpreter != null) return;

    final options = InterpreterOptions()..threads = 4;
    _interpreter = await Interpreter.fromAsset(_modelAsset, options: options);

    final inputTensor = _interpreter!.getInputTensor(0);
    final outputTensor = _interpreter!.getOutputTensor(0);
    _inputShape = inputTensor.shape;
    _inputType = inputTensor.type;
    _outputShape = outputTensor.shape;

    final raw = await rootBundle.loadString(_labelsAsset);
    final map = (jsonDecode(raw) as Map<String, dynamic>);
    _labels = List.generate(map.length, (i) => map['$i'] as String);

    debugPrint('SmartCrop model loaded: input=$_inputShape ($_inputType) '
        'output=$_outputShape labels=${_labels.length}');
  }

  /// Classifies [imageFile]. When [cropKey] is given, only that crop's
  /// classes are considered and their probabilities are re-normalised.
  Future<ClassificationResult> classify(
    File imageFile, {
    String? cropKey,
    int topK = 3,
  }) async {
    if (_interpreter == null) await load();
    final interpreter = _interpreter!;

    // 1. Pre-process off the UI thread: decode, fix EXIF rotation,
    //    centre-crop to a square, resize to the model input size.
    final sw = Stopwatch()..start();
    final bytes = await imageFile.readAsBytes();
    final pre = await compute(_preprocess, _PreprocessRequest(bytes, inputSize));
    final rgb = pre.rgb;
    final preprocessTime = sw.elapsed;

    // 2. Build the input tensor in the format the model expects.
    final h = _inputShape[1], w = _inputShape[2];
    final bool isFloat = _inputType == TensorType.float32;
    final input = List.generate(
      1,
      (_) => List.generate(
        h,
        (y) => List.generate(w, (x) {
          final o = (y * w + x) * 3;
          return isFloat
              // Model expects RGB in [0, 1].
              ? [rgb[o] / 255.0, rgb[o + 1] / 255.0, rgb[o + 2] / 255.0]
              // Quantised (uint8) variant: raw pixel values.
              : [rgb[o], rgb[o + 1], rgb[o + 2]];
        }),
      ),
    );

    final numClasses = _outputShape.last;
    final output = [List<double>.filled(numClasses, 0)];

    // 3. Run inference.
    sw.reset();
    interpreter.run(input, output);
    final inferenceTime = sw.elapsed;

    // 4. Post-process: logits -> probabilities.
    final probs = _toProbabilities(output.first);
    String label(int i) => i < _labels.length ? _labels[i] : 'Class $i';

    final allRanked = List.generate(probs.length, (i) => i)
      ..sort((a, b) => probs[b].compareTo(probs[a]));
    final unrestrictedBest =
        Prediction(allRanked.first, label(allRanked.first), probs[allRanked.first]);

    // 5. Restrict to the selected crop and re-normalise.
    var candidates = allRanked;
    var scale = 1.0;
    var cropMatch = 1.0;
    if (cropKey != null) {
      candidates =
          allRanked.where((i) => cropKeyOf(label(i)) == cropKey).toList();
      cropMatch = candidates.fold<double>(0, (s, i) => s + probs[i]);
      scale = cropMatch > 0 ? 1 / cropMatch : 1;
    }

    final top = candidates
        .take(topK)
        .map((i) => Prediction(i, label(i), probs[i] * scale))
        .toList();

    return ClassificationResult(
      top: top,
      unrestrictedBest: unrestrictedBest,
      selectedCropKey: cropKey,
      cropMatch: cropMatch,
      classesForCrop: cropKey == null ? _labels.length : candidates.length,
      processedPng: pre.png,
      preprocessTime: preprocessTime,
      inferenceTime: inferenceTime,
    );
  }

  static List<double> _toProbabilities(List<double> values) {
    final sum = values.fold<double>(0, (a, b) => a + b);
    final allPositive = values.every((v) => v >= 0 && v <= 1);
    if (allPositive && (sum - 1).abs() < 0.01) return values;

    final maxV = values.reduce(math.max);
    final exps = values.map((v) => math.exp(v - maxV)).toList();
    final total = exps.fold<double>(0, (a, b) => a + b);
    return exps.map((e) => e / total).toList();
  }

  void close() {
    _interpreter?.close();
    _interpreter = null;
  }
}

class _PreprocessRequest {
  final Uint8List bytes;
  final int size;
  const _PreprocessRequest(this.bytes, this.size);
}

class _PreprocessResult {
  final Uint8List rgb; // tightly packed RGB, size*size*3
  final Uint8List png; // same image as PNG, for display
  const _PreprocessResult(this.rgb, this.png);
}

/// Runs in a background isolate.
_PreprocessResult _preprocess(_PreprocessRequest req) {
  final decoded = img.decodeImage(req.bytes);
  if (decoded == null) {
    throw const FormatException('Could not decode image');
  }
  final oriented = img.bakeOrientation(decoded);

  // Centre square: matches the square viewfinder in the in-app camera.
  final side = math.min(oriented.width, oriented.height);
  final cropped = img.copyCrop(
    oriented,
    x: (oriented.width - side) ~/ 2,
    y: (oriented.height - side) ~/ 2,
    width: side,
    height: side,
  );
  final resized = img.copyResize(
    cropped,
    width: req.size,
    height: req.size,
    interpolation: img.Interpolation.linear,
  );

  final out = Uint8List(req.size * req.size * 3);
  var i = 0;
  for (var y = 0; y < req.size; y++) {
    for (var x = 0; x < req.size; x++) {
      final p = resized.getPixel(x, y);
      out[i++] = p.r.toInt();
      out[i++] = p.g.toInt();
      out[i++] = p.b.toInt();
    }
  }
  return _PreprocessResult(out, img.encodePng(resized));
}
