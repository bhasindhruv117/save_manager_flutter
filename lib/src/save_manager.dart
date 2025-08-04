import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

import 'save_module.dart';
import 'serializers/save_serializer.dart';
import 'serializers/protobuf_serializer.dart';

/// Main SaveManager class - singleton pattern similar to Unity's SaveManager
class SaveManager {
  static SaveManager? _instance;
  static SaveManager get instance => _instance ??= SaveManager._internal();
  
  SaveManager._internal();

  // Core components
  SaveSerializer _serializer = ProtobufSerializer();
  final Map<String, SaveModule> _modules = {};
  final Set<String> _pendingSaves = {};
  Timer? _autoSaveTimer;
  
  // Configuration
  Duration autoSaveInterval = const Duration(minutes: 5);
  bool autoSaveEnabled = true;
  String saveFileName = 'game_save.dat';
  
  // State tracking
  bool _isInitialized = false;
  bool _isSaving = false;
  bool _isLoading = false;

  /// Initialize the SaveManager
  Future<void> initialize({
    SaveSerializer? serializer,
    Duration? autoSaveInterval,
    bool? autoSaveEnabled,
    String? saveFileName,
  }) async {
    if (_isInitialized) return;
    
    if (serializer != null) _serializer = serializer;
    if (autoSaveInterval != null) this.autoSaveInterval = autoSaveInterval;
    if (autoSaveEnabled != null) this.autoSaveEnabled = autoSaveEnabled;
    if (saveFileName != null) this.saveFileName = saveFileName;
    
    _setupAutoSave();
    _isInitialized = true;
  }

  /// Register a save module
  void registerModule(SaveModule module) {
    if (_modules.containsKey(module.saveId)) {
      throw ArgumentError('Module with ID "${module.saveId}" is already registered');
    }
    
    _modules[module.saveId] = module;
    print('Registered save module: ${module.saveId}');
  }

  /// Unregister a save module
  void unregisterModule(String saveId) {
    _modules.remove(saveId);
    _pendingSaves.remove(saveId);
    print('Unregistered save module: $saveId');
  }

  /// Get a registered module by ID
  T? getModule<T extends SaveModule>(String saveId) {
    return _modules[saveId] as T?;
  }

  /// Request save for a specific module
  Future<void> requestSave(String saveId) async {
    if (!_modules.containsKey(saveId)) {
      throw ArgumentError('Module with ID "$saveId" is not registered');
    }
    
    _pendingSaves.add(saveId);
    
    // Trigger save after a short delay to batch multiple requests
    Timer(const Duration(milliseconds: 100), () {
      if (_pendingSaves.isNotEmpty) {
        _saveModules(_pendingSaves.toList());
        _pendingSaves.clear();
      }
    });
  }

  /// Force immediate save of all dirty modules
  Future<void> forceSave() async {
    final dirtyModules = _modules.values
        .where((module) => module.isDirty)
        .map((module) => module.saveId)
        .toList();
    
    if (dirtyModules.isNotEmpty) {
      await _saveModules(dirtyModules);
    }
  }

  /// Save all registered modules
  Future<void> saveAllModules() async {
    await _saveModules(_modules.keys.toList());
  }

  /// Load all modules from save file
  Future<void> loadAllModules() async {
    if (_isLoading) return;
    _isLoading = true;
    
    try {
      final saveFile = await _getSaveFile();
      if (!await saveFile.exists()) {
        print('No save file found, starting fresh');
        return;
      }
      
      final saveData = await saveFile.readAsBytes();
      final jsonString = utf8.decode(saveData);
      final Map<String, dynamic> saveContainer = jsonDecode(jsonString);
      
      // Sort modules by load priority and resolve dependencies
      final sortedModules = _resolveDependencies(_modules.values.toList());
      
      for (final module in sortedModules) {
        try {
          await module.onBeforeSave(); // Called before loading too
          
          if (saveContainer.containsKey(module.saveId)) {
            final moduleData = saveContainer[module.saveId] as Map<String, dynamic>;
            module.fromJson(moduleData);
            module.clearDirty();
          }
          
          await module.onAfterLoad();
          print('Loaded module: ${module.saveId}');
        } catch (e) {
          print('Failed to load module ${module.saveId}: $e');
          await module.onLoadError(e);
        }
      }
    } catch (e) {
      print('Failed to load save data: $e');
      rethrow;
    } finally {
      _isLoading = false;
    }
  }

  /// Internal method to save specific modules
  Future<void> _saveModules(List<String> moduleIds) async {
    if (_isSaving) return;
    _isSaving = true;
    
    try {
      final saveContainer = <String, dynamic>{};
      
      // Load existing save data first
      final saveFile = await _getSaveFile();
      if (await saveFile.exists()) {
        final existingData = await saveFile.readAsBytes();
        final jsonString = utf8.decode(existingData);
        saveContainer.addAll(jsonDecode(jsonString) as Map<String, dynamic>);
      }
      
      // Sort modules by save priority
      final modulesToSave = moduleIds
          .map((id) => _modules[id])
          .where((module) => module != null)
          .cast<SaveModule>()
          .toList();
      
      modulesToSave.sort((a, b) => a.savePriority.compareTo(b.savePriority));
      
      // Save each module
      for (final module in modulesToSave) {
        try {
          await module.onBeforeSave();
          saveContainer[module.saveId] = module.toJson();
          module.clearDirty();
          print('Saved module: ${module.saveId}');
        } catch (e) {
          print('Failed to save module ${module.saveId}: $e');
          await module.onSaveError(e);
        }
      }
      
      // Write to file
      final jsonString = jsonEncode(saveContainer);
      final saveData = utf8.encode(jsonString);
      await saveFile.writeAsBytes(saveData);
      
      print('Save operation completed');
    } catch (e) {
      print('Save operation failed: $e');
      rethrow;
    } finally {
      _isSaving = false;
    }
  }

  /// Resolve module dependencies and return sorted list
  List<SaveModule> _resolveDependencies(List<SaveModule> modules) {
    final resolved = <SaveModule>[];
    final visiting = <String>{};
    final visited = <String>{};
    
    void visit(SaveModule module) {
      if (visited.contains(module.saveId)) return;
      if (visiting.contains(module.saveId)) {
        throw StateError('Circular dependency detected involving ${module.saveId}');
      }
      
      visiting.add(module.saveId);
      
      // Visit dependencies first
      for (final depId in module.dependencies) {
        final dependency = _modules[depId];
        if (dependency != null) {
          visit(dependency);
        }
      }
      
      visiting.remove(module.saveId);
      visited.add(module.saveId);
      resolved.add(module);
    }
    
    // Sort by priority first, then resolve dependencies
    modules.sort((a, b) => a.loadPriority.compareTo(b.loadPriority));
    
    for (final module in modules) {
      visit(module);
    }
    
    return resolved;
  }

  /// Get the save file path
  Future<File> _getSaveFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File(path.join(directory.path, saveFileName));
  }

  /// Setup auto-save timer
  void _setupAutoSave() {
    _autoSaveTimer?.cancel();
    
    if (autoSaveEnabled) {
      _autoSaveTimer = Timer.periodic(autoSaveInterval, (_) {
        final dirtyModules = _modules.values
            .where((module) => module.isDirty && module.autoSave)
            .map((module) => module.saveId)
            .toList();
        
        if (dirtyModules.isNotEmpty) {
          print('Auto-saving ${dirtyModules.length} modules');
          _saveModules(dirtyModules);
        }
      });
    }
  }

  /// Dispose resources
  void dispose() {
    _autoSaveTimer?.cancel();
    _modules.clear();
    _pendingSaves.clear();
    _isInitialized = false;
  }
}
