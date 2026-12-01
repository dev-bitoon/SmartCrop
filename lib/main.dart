import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'services/classifier.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(SmartCropApp(classifier: PlantDiseaseClassifier()));
}

class SmartCropApp extends StatelessWidget {
  final PlantDiseaseClassifier classifier;
  const SmartCropApp({super.key, required this.classifier});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartCrop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
        useMaterial3: true,
      ),
      home: HomeScreen(classifier: classifier),
    );
  }
}
