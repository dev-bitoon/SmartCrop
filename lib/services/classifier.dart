import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

/// One ranked prediction from the model.
class Prediction {
  final int index;
  final String rawLabel;
  final double confidence;

  const Prediction(this.index, this.rawLabel, this.confidence);

  /// "Tomato___Late_blight" -> "Tomato"
  String get crop {
    final part = rawLabel.split('___').first;
    return part
        .replaceAll('_(including_sour)', '')
        .replaceAll('_(maize)', '')
        .replaceAll('Pepper_bell', 'Bell Pepper')
        .replaceAll('_', ' ')
        .trim();
  }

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
  final List<Prediction> top;
  final Duration preprocessTime;
  final Duration inferenceTime;

  const ClassificationResult(this.top, this.preprocessTime, this.inferenceTime);

  Prediction get best => top.first;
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

  Future<ClassificationResult> classify(File imageFile, {int topK = 3}) async {
    if (_interpreter == null) await load();
    final interpreter = _interpreter!;

    // 1. Pre-process off the UI thread: decode, fix EXIF rotation,
    //    centre-crop to a square, resize to the model input size.
    final sw = Stopwatch()..start();
    final bytes = await imageFile.readAsBytes();
    final rgb = await compute(
      _preprocess,
      _PreprocessRequest(bytes, inputSize),
    );
    final preprocessTime = sw.elapsed;

    // 2. Build the input tensor in the format the model expects.
    final h = _inputShape[1], w = _inputShape[2];
    final Object input;
    if (_inputType == TensorType.float32) {
      // Model expects RGB in [0, 1].
      input = List.generate(
        1,
        (_) => List.generate(
          h,
          (y) => List.generate(w, (x) {
            final o = (y * w + x) * 3;
            return [rgb[o] / 255.0, rgb[o + 1] / 255.0, rgb[o + 2] / 255.0];
          }),
        ),
      );
    } else {
      // Quantised (uint8) variant – feed raw pixel values.
      input = List.generate(
        1,
        (_) => List.generate(
          h,
          (y) => List.generate(w, (x) {
            final o = (y * w + x) * 3;
            return [rgb[o], rgb[o + 1], rgb[o + 2]];
          }),
        ),
      );
    }

    final numClasses = _outputShape.last;
    final output = [List<double>.filled(numClasses, 0)];

    // 3. Run inference.
    sw.reset();
    interpreter.run(input, output);
    final inferenceTime = sw.elapsed;

    // 4. Post-process: the model outputs logits, so apply softmax
    //    (skipped automatically if it already outputs probabilities).
    final probs = _toProbabilities(output.first);
    final ranked = List.generate(probs.length, (i) => i)
      ..sort((a, b) => probs[b].compareTo(probs[a]));

    final top = ranked
        .take(topK)
        .map((i) => Prediction(
              i,
              i < _labels.length ? _labels[i] : 'Class $i',
              probs[i],
            ))
        .toList();

    return ClassificationResult(top, preprocessTime, inferenceTime);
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

/// Runs in a background isolate. Returns tightly packed RGB bytes (size*size*3).
Uint8List _preprocess(_PreprocessRequest req) {
  final decoded = img.decodeImage(req.bytes);
  if (decoded == null) {
    throw const FormatException('Could not decode image');
  }
  final oriented = img.bakeOrientation(decoded);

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
  return out;
}
