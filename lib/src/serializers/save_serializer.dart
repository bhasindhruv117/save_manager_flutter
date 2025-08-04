/// Interface for save data serialization
abstract class SaveSerializer {
  /// Serialize data to bytes
  List<int> serialize<T>(T data);
  
  /// Deserialize bytes to data of type T
  T deserialize<T>(List<int> serializedData, T Function() constructor);
  
  /// Deserialize bytes to data of specified type
  dynamic deserializeType(List<int> serializedData, Type type);
  
  /// Get the serializer name/identifier
  String get name;
}
