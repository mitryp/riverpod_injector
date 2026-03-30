import 'package:riverpod_injector_builder/src/classifier.dart';
import 'package:test/test.dart';

void main() {
  const classifier = ClassifierImpl();

  group('ClassifierImpl', () {
    test('classifies file with @injectService as service', () {
      const content = '''
import 'package:riverpod_injector_annotation/riverpod_injector_annotation.dart';

@injectService
class MyService {}
''';
      expect(classifier.classify(content), contains(FileRole.service));
    });

    test('classifies file with @InjectService as service', () {
      const content = '''
@InjectService()
class MyService {}
''';
      expect(classifier.classify(content), contains(FileRole.service));
    });

    test('classifies file with Provider as provider', () {
      const content = '''
final myProvider = Provider<int>((ref) => 42);
''';
      expect(classifier.classify(content), contains(FileRole.provider));
    });

    test('classifies file with @riverpod as provider', () {
      const content = '''
@riverpod
int myValue(Ref ref) => 42;
''';
      expect(classifier.classify(content), contains(FileRole.provider));
    });

    test('classifies file with Notifier as provider', () {
      const content = '''
class MyNotifier extends Notifier<int> {}
''';
      expect(classifier.classify(content), contains(FileRole.provider));
    });

    test('classifies file with both roles', () {
      const content = '''
@injectService
class MyService {}

final myProvider = Provider<int>((ref) => 42);
''';
      final roles = classifier.classify(content);
      expect(roles, containsAll([FileRole.service, FileRole.provider]));
    });

    test('classifies file with no annotations as empty', () {
      const content = '''
class PlainClass {}
''';
      expect(classifier.classify(content), isEmpty);
    });

    test('classifies file with provider in lowercase', () {
      const content = '''
final someProvider = provider<int>((ref) => 42);
''';
      expect(classifier.classify(content), contains(FileRole.provider));
    });
  });
}
