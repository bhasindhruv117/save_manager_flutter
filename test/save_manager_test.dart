import 'package:flutter_test/flutter_test.dart';
import 'package:save_manager/save_manager.dart';

// Test SaveModule implementation
class TestSaveModule extends SaveModule {
  @override
  String get saveId => 'TestModule';
  
  String testData = 'initial';
  int testNumber = 0;
  
  @override
  Map<String, dynamic> toJson() {
    return {
      'testData': testData,
      'testNumber': testNumber,
    };
  }
  
  @override
  void fromJson(Map<String, dynamic> json) {
    testData = json['testData'] ?? 'initial';
    testNumber = json['testNumber'] ?? 0;
  }
}

class DependentModule extends SaveModule {
  @override
  String get saveId => 'DependentModule';
  
  @override
  List<String> get dependencies => ['TestModule'];
  
  @override
  int get loadPriority => 20;
  
  String dependentData = 'dependent';
  
  @override
  Map<String, dynamic> toJson() {
    return {'dependentData': dependentData};
  }
  
  @override
  void fromJson(Map<String, dynamic> json) {
    dependentData = json['dependentData'] ?? 'dependent';
  }
}

void main() {
  group('SaveManager Tests', () {
    late SaveManager saveManager;
    late TestSaveModule testModule;
    late DependentModule dependentModule;
    
    setUp(() {
      saveManager = SaveManager.instance;
      testModule = TestSaveModule();
      dependentModule = DependentModule();
    });
    
    tearDown(() {
      saveManager.dispose();
    });
    
    test('SaveManager singleton works', () {
      final instance1 = SaveManager.instance;
      final instance2 = SaveManager.instance;
      expect(instance1, equals(instance2));
    });
    
    test('Module registration works', () {
      saveManager.registerModule(testModule);
      final retrieved = saveManager.getModule<TestSaveModule>('TestModule');
      expect(retrieved, equals(testModule));
    });
    
    test('Module unregistration works', () {
      saveManager.registerModule(testModule);
      saveManager.unregisterModule('TestModule');
      final retrieved = saveManager.getModule<TestSaveModule>('TestModule');
      expect(retrieved, isNull);
    });
    
    test('SaveModule dirty state tracking works', () {
      expect(testModule.isDirty, isFalse);
      
      testModule.testData = 'modified';
      testModule.markDirty();
      
      expect(testModule.isDirty, isTrue);
      
      testModule.clearDirty();
      expect(testModule.isDirty, isFalse);
    });
    
    test('SaveModule serialization works', () {
      testModule.testData = 'serialized';
      testModule.testNumber = 42;
      
      final json = testModule.toJson();
      expect(json['testData'], equals('serialized'));
      expect(json['testNumber'], equals(42));
      
      final newModule = TestSaveModule();
      newModule.fromJson(json);
      
      expect(newModule.testData, equals('serialized'));
      expect(newModule.testNumber, equals(42));
    });
    
    test('Dependency resolution works', () {
      saveManager.registerModule(dependentModule);
      saveManager.registerModule(testModule);
      
      // This should not throw despite dependent being registered first
      expect(() => saveManager.registerModule(testModule), returnsNormally);
    });
    
    test('ProtobufSerializer handles JSON fallback', () {
      final serializer = ProtobufSerializer();
      
      final testData = {'key': 'value', 'number': 123};
      final serialized = serializer.serialize(testData);
      
      expect(serialized, isA<List<int>>());
      expect(serialized.isNotEmpty, isTrue);
      
      final deserialized = serializer.deserializeType(serialized, Map);
      expect(deserialized['key'], equals('value'));
      expect(deserialized['number'], equals(123));
    });
  });
}
