# GestureForge

**On-device motion gesture recognition + musical performance, powered by CreateML Components.**

GestureForge lets you teach your iPhone to recognise custom motion gestures—then uses each gesture to play a synthesised musical note. No server. No pre-trained model. Everything trains on-device in seconds using Apple's **CreateMLComponents** framework.

---

## Feature: CreateML Components (iOS 16.2+)

| API | Purpose |
|-----|---------|
| `CreateMLComponents.LinearClassifier<String>` | Logistic-regression classifier, fitted on-device |
| `CreateMLComponents.AnnotatedFeature<MLShapedArray<Float>, String>` | Labelled training pairs |
| `AsyncStream` → `fitted(to:validateOn:)` | Streaming data into the training pipeline |
| `CoreMotion.CMMotionManager` | 50 Hz accelerometer + gyroscope capture |
| `AVAudioEngine` + `AVAudioPlayerNode` | Real-time sine-wave tone synthesis |

---

## Architecture

Strict MVVM with `@MainActor` view models:

```
GestureForge
├── Models/
│   ├── MotionSample       – Codable accelerometer + gyroscope reading
│   ├── MotionWindow       – 1.5-second capture window + 18-feature extractor
│   ├── GestureClass       – Named class with colour, MIDI note, and sample history
│   └── TrainingResult     – Accuracy, class count, sample count, duration
├── Services/
│   ├── MotionService      – CMMotionManager wrapper; record + continuous-stream modes
│   ├── GestureMLService   – CreateMLComponents training + type-erased prediction closure
│   └── AudioSynthService  – AVAudioEngine sine-wave tone player (ADSR envelope)
└── ViewModels/
    ├── GestureLibraryViewModel  – CRUD of gesture classes; UserDefaults persistence
    ├── RecordingViewModel       – 3-2-1 countdown → 1.5 s capture state machine
    ├── TrainingViewModel        – Async training lifecycle with progress phases
    └── PlayViewModel            – Continuous classification → audio trigger loop
```

---

## How the ML pipeline works

1. **Feature extraction** – each 1.5-second motion window is compressed to **18 float values**: mean, standard deviation, and maximum absolute value for each of the 6 sensor axes (ax, ay, az, gx, gy, gz).

2. **Training** – the 18-element `MLShapedArray<Float>` vectors are wrapped as `AnnotatedFeature` pairs and streamed to `LinearClassifier<String>.fitted(to:validateOn:)`. Training is fully on-device, typically completing in under 2 seconds for ≤8 classes.

3. **Inference** – the fitted classifier is captured in a type-erased closure. Each new 1.5-second window is featurised and classified; if confidence exceeds 60 % the matched gesture's tone plays.

---

## Apple Documentation

- [CreateML Components overview](https://developer.apple.com/documentation/createmlcomponents)
- [LinearClassifier — CreateML Components](https://developer.apple.com/documentation/createmlcomponents/linearclassifier)
- [Composing custom models with Create ML Components (WWDC 2022)](https://developer.apple.com/videos/play/wwdc2022/10019/)
- [CMMotionManager — CoreMotion](https://developer.apple.com/documentation/coremotion/cmmotionmanager)

---

## Requirements

- iOS 16.2+ device (motion sensors required; simulator has no real motion data)
- Xcode 15+
- Minimum 3 recorded samples per gesture class before training
