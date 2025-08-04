# SaveManager for Flutter

A modular save system for Flutter games with protobuf serialization, dependency resolution, and async operations. Inspired by Unity's modular save systems, this package provides a robust and extensible way to manage game state persistence.

## Features

- **Modular Architecture**: Save different parts of your game state independently
- **Dependency Resolution**: Modules can depend on each other and are restored in the correct order
- **Protobuf Serialization**: Uses Protocol Buffers for efficient, cross-platform serialization
- **Async Operations**: Save operations run asynchronously to avoid blocking the UI
- **Auto-Save**: Configurable periodic auto-saving with dirty state tracking
- **Cross-Platform**: Works on all Flutter-supported platforms using `path_provider`
- **Extensible**: Easy to add custom serializers and extend functionality

## Getting Started

Add this package to your `pubspec.yaml`:

```yaml
dependencies:
  save_manager: ^0.0.1
```

## Quick Start

1. **Initialize SaveManager** in your app startup:

```dart
import 'package:save_manager/save_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize SaveManager
  await SaveManager.instance.initialize(
    autoSaveInterval: Duration(minutes: 5),
    autoSaveEnabled: true,
    saveFileName: 'game_save.dat',
  );
  
  runApp(MyApp());
}
```

2. **Create a SaveModule** for your game data:

```dart
class PlayerDataModule extends SaveModule {
  @override
  String get saveId => 'PlayerData';
  
  // Your game data
  String playerName = 'Player';
  int score = 0;
  int level = 1;
  
  // Optional: Define dependencies
  @override
  List<String> get dependencies => ['GameSettings'];
  
  @override
  Map<String, dynamic> toJson() {
    return {
      'playerName': playerName,
      'score': score,
      'level': level,
    };
  }
  
  @override
  void fromJson(Map<String, dynamic> json) {
    playerName = json['playerName'] ?? 'Player';
    score = json['score'] ?? 0;
    level = json['level'] ?? 1;
  }
  
  // Helper method to update score and mark dirty
  void updateScore(int newScore) {
    if (newScore != score) {
      score = newScore;
      markDirty(); // Marks module for saving
    }
  }
}
```

3. **Register and use your modules**:

```dart
class GameManager {
  late PlayerDataModule playerData;
  
  Future<void> initialize() async {
    // Create and register modules
    playerData = PlayerDataModule();
    SaveManager.instance.registerModule(playerData);
    
    // Load existing save data
    await SaveManager.instance.loadAllModules();
  }
  
  void updatePlayerScore(int newScore) {
    playerData.updateScore(newScore);
    // Auto-save will handle this, or manually request save:
    // SaveManager.instance.requestSave(playerData.saveId);
  }
  
  Future<void> forceSave() async {
    await SaveManager.instance.forceSave();
  }
}
```

## Advanced Usage

### Custom Serializers

While protobuf is the default, you can implement custom serializers:

```dart
class JsonSerializer implements SaveSerializer {
  @override
  String get name => 'json';
  
  @override
  List<int> serialize<T>(T data) {
    final jsonString = jsonEncode(data);
    return utf8.encode(jsonString);
  }
  
  @override
  T deserialize<T>(List<int> serializedData, T Function() constructor) {
    final jsonString = utf8.decode(serializedData);
    final decoded = jsonDecode(jsonString);
    // Custom deserialization logic here
    return decoded as T;
  }
  
  @override
  dynamic deserializeType(List<int> serializedData, Type type) {
    final jsonString = utf8.decode(serializedData);
    return jsonDecode(jsonString);
  }
}

// Use custom serializer
await SaveManager.instance.initialize(
  serializer: JsonSerializer(),
);
```

### Module Lifecycle Hooks

```dart
class AdvancedModule extends SaveModule {
  @override
  String get saveId => 'AdvancedModule';
  
  @override
  Future<void> onBeforeSave() async {
    print('Preparing to save...');
    // Perform validation, cleanup, etc.
  }
  
  @override
  Future<void> onAfterLoad() async {
    print('Data loaded successfully!');
    // Trigger UI updates, validate data, etc.
  }
  
  @override
  Future<void> onSaveError(dynamic error) async {
    print('Save failed: $error');
    // Handle save errors
  }
  
  @override
  Future<void> onLoadError(dynamic error) async {
    print('Load failed: $error');
    // Handle load errors, reset to defaults, etc.
  }
}
```

### Dependency Management

```dart
class GameSettingsModule extends SaveModule {
  @override
  String get saveId => 'GameSettings';
  
  @override
  int get loadPriority => 1; // Load first
  
  // Settings data...
}

class PlayerDataModule extends SaveModule {
  @override
  String get saveId => 'PlayerData';
  
  @override
  List<String> get dependencies => ['GameSettings']; // Load after GameSettings
  
  @override
  int get loadPriority => 10;
  
  // Player data...
}
```

## Protobuf Setup (Optional)

For advanced protobuf usage, you can define custom `.proto` files:

1. Install Protocol Buffers compiler (`protoc`)
2. Add your `.proto` files to the `proto/` directory
3. Run the generation script: `dart run tool/generate_protos.dart`

## API Reference

### SaveManager

- `initialize()` - Initialize the save manager
- `registerModule(SaveModule)` - Register a save module
- `unregisterModule(String)` - Unregister a module
- `requestSave(String)` - Request save for specific module
- `forceSave()` - Force immediate save of all dirty modules
- `saveAllModules()` - Save all registered modules
- `loadAllModules()` - Load all modules from save file

### SaveModule

- `saveId` - Unique identifier for the module
- `dependencies` - List of module IDs this depends on
- `savePriority/loadPriority` - Processing order
- `autoSave` - Whether to include in auto-save
- `markDirty()` - Mark module as needing save
- `toJson()/fromJson()` - Serialization methods

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is licensed under the MIT License.
