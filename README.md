<p align="center">
  <img src="assets/icon/app_logo_rounded.png" width="120" alt="SmartCrop logo">
</p>

<h1 align="center">SmartCrop</h1>
<p align="center"><b>On-device plant disease detection for farmers, with no internet needed.</b></p>

## What is SmartCrop?

SmartCrop is a mobile app that helps farmers find out whether a crop is sick.
Take a photo of one leaf. SmartCrop tells you which disease it has (or that it
is healthy), how sure it is, and what to do next.

It is built for farms with poor or no mobile signal. Everything runs on the phone:
the AI model, the image processing and the treatment advice. Once the app is
installed, it never needs an internet connection.

- 🌾 **Pick your crop first** so the diagnosis only considers diseases of that crop, with a warning if the leaf looks like a different one
- 📷 **Built-in camera** with a square viewfinder: whatever is inside the square is exactly what gets analysed
- 🧠 **Instant on-device AI**: a TensorFlow Lite MobileNetV2 model recognises 38 classes of healthy and diseased leaves
- 🌱 **14 crops**: apple, blueberry, cherry, corn, grape, orange, peach, bell pepper, potato, raspberry, soybean, squash, strawberry and tomato
- 📋 **Clear results**: the disease name, a confidence score and the next most likely answers
- 🩺 **Practical advice**: cause, symptoms to check, treatment steps and prevention for every disease
- 📴 **100% offline**: no account, no uploads, and your photos stay on your phone

The model is [`rishitdagli/plant-disease`](https://www.kaggle.com/models/rishitdagli/plant-disease/tfLite)
from Kaggle. It was trained on the PlantVillage dataset of about 54,000 leaf images.

> Built with Flutter for *Elective 4 (Special Topics in IT) – Activity 5*.

## Features
- **Camera capture and image processing**: an in-app camera with a live square viewfinder (or a gallery pick). The user first picks the crop, and the classifier only considers that crop's classes.
  The image is downscaled when captured, then decoded in a background isolate. EXIF rotation is corrected,
  the image is centre-cropped to a square and resized to 224×224 RGB, and pixel values are normalised to `[0, 1]`.
- **On-device classification**: TFLite MobileNetV2 trained on PlantVillage, covering 38 classes across 14 crops.
  It runs through `tflite_flutter` with 4 threads. The model outputs logits, and the app applies softmax to them.
- **Results display**: shows the crop, the condition, a confidence bar, the top 3 alternatives,
  a warning when confidence is low, and the preprocessing and inference times.
- **Actionable guidance (offline)**: a built-in guide for each disease covering cause, symptoms,
  recommended actions and prevention. No cloud LLM is used, so the app keeps working with no connectivity.

## Project structure
```
lib/
  main.dart                  App entry and theme
  services/classifier.dart   Model loading, preprocessing, inference, softmax
  data/disease_guide.dart    Offline management guidance for all diseases
  screens/home_screen.dart   Crop selection + start scan
  screens/camera_screen.dart In-app camera with square viewfinder
  screens/result_screen.dart Diagnosis + guidance
assets/models/
  plant_disease.tflite       Kaggle model (tfLite/default/1)
  labels.json                Class index -> label (from the model author's class_indices.json)
```

## Run
```
flutter pub get
flutter run                 # on an Android device/emulator (minSdk 26) or iOS
flutter build apk --release --split-per-abi   # smaller per-device APKs
```
