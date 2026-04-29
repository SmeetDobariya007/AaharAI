# Cal AI - Flutter Calorie Tracker

A beautiful, AI-powered calorie tracking app built with Flutter. Scan your food with the camera and get instant nutrition information!

## 📱 Features

- **🤖 AI Food Recognition** - Take a photo of your food and let AI identify it
- **📊 Nutrition Tracking** - Track calories, protein, carbs, fat, fiber, and sugar
- **📅 Daily Log** - View your daily food intake organized by meals
- **🎯 Macro Goals** - Track your progress towards nutrition goals
- **✨ 60fps Animations** - Smooth, beautiful UI with flutter_animate

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (3.0.0 or higher)
- Dart SDK (3.0.0 or higher)
- Android Studio or VS Code with Flutter extension
- The backend server running (see CAI-Backend folder)

### Installation

1. **Install Flutter dependencies:**
   ```bash
   cd calorie_tracker_flutter
   flutter pub get
   ```

2. **Update the API base URL:**
   Open `lib/services/api_service.dart` and update the `baseUrl` to your server address:
   ```dart
   static const String baseUrl = 'http://YOUR_IP:5000';
   ```

3. **Run the app:**
   ```bash
   flutter run
   ```

### Running on Different Platforms

**Android:**
```bash
flutter run -d android
```

**iOS:**
```bash
flutter run -d ios
```

**Web:**
```bash
flutter run -d chrome
```

## 📁 Project Structure

```
lib/
├── main.dart                 # App entry point & theme
├── models/
│   ├── food_item.dart        # FoodItem model
│   └── daily_log.dart        # DailyLogEntry model
├── screens/
│   ├── daily_log_screen.dart # Home - daily food log
│   ├── camera_screen.dart    # Camera for food scanning
│   ├── food_list_screen.dart # Food database list
│   ├── food_details_screen.dart # Food nutrition details
│   └── add_food_screen.dart  # Manual food entry
└── services/
    └── api_service.dart      # API client (Dio)
```

## 🔌 Backend API

The app connects to a Node.js/Express backend. Make sure the CAI-Backend is running:

```bash
cd ../CAI-Backend
npm install
npm start
```

The backend should be running on port 5000.

## 📦 Dependencies

- **provider** - State management
- **dio** - HTTP client
- **camera** - Camera access
- **image_picker** - Gallery access
- **flutter_animate** - 60fps animations
- **google_fonts** - Poppins font

## 🎨 Design

- Dark theme with Material 3
- Primary color: `#4CAF50` (Green)
- Smooth 60fps animations throughout
- Bottom navigation with floating camera button

## 📄 License

This project is for educational purposes.
