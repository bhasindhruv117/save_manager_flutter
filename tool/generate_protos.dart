#!/usr/bin/env dart

import 'dart:io';
import 'dart:convert';

/// Script to generate Dart protobuf classes from .proto files
/// Run with: dart run tool/generate_protos.dart
void main() async {
  print('Generating protobuf classes...');
  
  final protoDir = Directory('proto');
  final libDir = Directory('lib/src/proto');
  
  // Create output directory if it doesn't exist
  if (!await libDir.exists()) {
    await libDir.create(recursive: true);
  }
  
  // Find all .proto files
  final protoFiles = await protoDir
      .list()
      .where((entity) => entity is File && entity.path.endsWith('.proto'))
      .cast<File>()
      .toList();
  
  if (protoFiles.isEmpty) {
    print('No .proto files found in proto/ directory');
    return;
  }
  
  // Generate Dart classes for each proto file
  for (final protoFile in protoFiles) {
    print('Processing ${protoFile.path}...');
    
    final result = await Process.run('protoc', [
      '--dart_out=lib/src/proto',
      '--proto_path=proto',
      protoFile.path.split(Platform.pathSeparator).last,
    ]);
    
    if (result.exitCode == 0) {
      print('✓ Generated classes for ${protoFile.path}');
    } else {
      print('✗ Failed to generate classes for ${protoFile.path}');
      print('Error: ${result.stderr}');
    }
  }
  
  print('Protobuf generation complete!');
}
