/// Base class for all save modules
/// Similar to Unity's SaveModule, provides modular save functionality
abstract class SaveModule {
  /// Unique identifier for this save module
  String get saveId;
  
  /// List of module IDs this module depends on
  /// Dependencies will be loaded before this module
  List<String> get dependencies => [];
  
  /// Priority for saving (lower numbers are processed first)
  int get savePriority => 100;
  
  /// Priority for loading (lower numbers are processed first)
  int get loadPriority => 100;
  
  /// Whether this module should be auto-saved
  bool get autoSave => true;
  
  /// Called before saving this module
  Future<void> onBeforeSave() async {}
  
  /// Called after loading this module
  Future<void> onAfterLoad() async {}
  
  /// Called when save operation fails
  Future<void> onSaveError(dynamic error) async {}
  
  /// Called when load operation fails
  Future<void> onLoadError(dynamic error) async {}
  
  /// Convert module data to a serializable format
  /// Override this to provide custom serialization logic
  Map<String, dynamic> toJson();
  
  /// Restore module data from serialized format
  /// Override this to provide custom deserialization logic
  void fromJson(Map<String, dynamic> json);
  
  /// Mark this module as dirty (needs saving)
  void markDirty() {
    _isDirty = true;
    _lastModified = DateTime.now();
  }
  
  /// Check if module needs saving
  bool get isDirty => _isDirty;
  
  /// Get last modification time
  DateTime get lastModified => _lastModified;
  
  /// Clear dirty flag (called after successful save)
  void clearDirty() {
    _isDirty = false;
  }
  
  // Private fields
  bool _isDirty = false;
  DateTime _lastModified = DateTime.now();
}

/// Extension methods for SaveModule convenience
extension SaveModuleExtensions on SaveModule {
  /// Request save for this specific module
  Future<void> requestSave() async {
    // This will be implemented by SaveManager
    throw UnimplementedError('SaveManager must be initialized to use requestSave()');
  }
}
