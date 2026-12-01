import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartcrop/data/disease_guide.dart';
import 'package:smartcrop/services/classifier.dart';

void main() {
  test('label parsing', () {
    const p = Prediction(30, 'Tomato___Late_blight', 0.9);
    expect(p.crop, 'Tomato');
    expect(p.condition, 'Late blight');
    expect(p.isHealthy, isFalse);

    const h = Prediction(10, 'Corn_(maize)___healthy', 0.9);
    expect(h.crop, 'Corn');
    expect(h.condition, 'Healthy');
    expect(h.isHealthy, isTrue);
  });

  test('every disease label has specific offline guidance', () {
    final labels = (jsonDecode(
      File('assets/models/labels.json').readAsStringSync(),
    ) as Map<String, dynamic>)
        .values
        .cast<String>();
    expect(labels.length, 38);
    for (final l in labels) {
      expect(guideFor(l).cause, isNot('Unknown'), reason: 'missing guide: $l');
    }
  });
}
