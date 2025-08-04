import 'dart:convert';
import 'dart:typed_data';
import 'package:protobuf/protobuf.dart';
import 'save_serializer.dart';

/// Protobuf implementation of SaveSerializer
class ProtobufSerializer implements SaveSerializer {
  @override
  String get name => 'protobuf';

  @override
  List<int> serialize<T>(T data) {
    if (data is GeneratedMessage) {
      return data.writeToBuffer();
    }
    
    // For non-protobuf objects, convert to JSON first then to bytes
    // This is a fallback for simple data types
    if (data is Map || data is List || data is String || data is num || data is bool) {
      final jsonString = jsonEncode(data);
      return utf8.encode(jsonString);
    }
    
    throw ArgumentError('Cannot serialize object of type ${T.toString()} with ProtobufSerializer. '
        'Object must be a GeneratedMessage or a JSON-serializable type.');
  }

  @override
  T deserialize<T>(List<int> serializedData, T Function() constructor) {
    final instance = constructor();
    
    if (instance is GeneratedMessage) {
      instance.mergeFromBuffer(serializedData);
      return instance;
    }
    
    // Fallback for JSON-serializable types
    final jsonString = utf8.decode(serializedData);
    final decoded = jsonDecode(jsonString);
    
    if (decoded is T) {
      return decoded;
    }
    
    throw ArgumentError('Cannot deserialize data to type ${T.toString()}');
  }

  @override
  dynamic deserializeType(List<int> serializedData, Type type) {
    // This method would need type-specific handling
    // For now, we'll use JSON fallback
    final jsonString = utf8.decode(serializedData);
    return jsonDecode(jsonString);
  }
}
