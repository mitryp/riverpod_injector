import 'package:build/build.dart';
import 'package:build_test/build_test.dart';
import 'package:riverpod_injector_builder/src/analysis/provider_analyzer.dart';
import 'package:riverpod_injector_builder/src/analysis/service_analyzer.dart';
import 'package:riverpod_injector_builder/src/codegen/code_generator.dart';
import 'package:riverpod_injector_builder/src/resolver/dependency_resolver.dart';
import 'package:test/test.dart';

const _annotationSrc = '''
const injectService = InjectService();

class InjectService {
  final Type? asType;
  const InjectService({this.asType});
}
''';

const _riverpodSrc = '''
abstract class ProviderBase<StateT> {}

class Provider<ValueT> extends ProviderBase<ValueT> {
  final ValueT Function(Object ref) _create;
  Provider(this._create);
}
''';

const _testAnnotationUri = 'package:a/annotation.dart';

const _serviceAnalyzer = ServiceAnalyzer(annotationUri: _testAnnotationUri);

/// Resolves [sources] and calls [action] with the resolver for [resolverFor].
Future<T> _resolve<T>(
  Map<String, String> sources,
  Future<T> Function(Resolver resolver) action, {
  String? resolverFor,
}) {
  return resolveSources(
    {
      'a|lib/annotation.dart': _annotationSrc,
      'a|lib/riverpod.dart': _riverpodSrc,
      ...sources,
    },
    action,
    resolverFor: resolverFor,
  );
}

void main() {
  group('ServiceAnalyzer', () {
    test('extracts service with no deps', () async {
      final services = await _resolve(
        {
          'a|lib/service.dart': '''
import 'package:a/annotation.dart';

@injectService
class ServiceImpl {
  const ServiceImpl();
}
''',
        },
        (resolver) async {
          final lib = await resolver.libraryFor(
            AssetId.parse('a|lib/service.dart'),
          );
          return _serviceAnalyzer.analyze(lib);
        },
        resolverFor: 'a|lib/service.dart',
      );

      expect(services, hasLength(1));
      expect(services.first.className, 'ServiceImpl');
      expect(services.first.exposedTypeName, 'ServiceImpl');
      expect(services.first.dependencies, isEmpty);
    });

    test('infers interface type from single implements', () async {
      final services = await _resolve(
        {
          'a|lib/service.dart': '''
import 'package:a/annotation.dart';

abstract interface class Service {}

@injectService
class ServiceImpl implements Service {
  const ServiceImpl();
}
''',
        },
        (resolver) async {
          final lib = await resolver.libraryFor(
            AssetId.parse('a|lib/service.dart'),
          );
          return _serviceAnalyzer.analyze(lib);
        },
        resolverFor: 'a|lib/service.dart',
      );

      expect(services, hasLength(1));
      expect(services.first.className, 'ServiceImpl');
      expect(services.first.exposedTypeName, 'Service');
    });

    test('uses asType when specified', () async {
      final services = await _resolve(
        {
          'a|lib/service.dart': '''
import 'package:a/annotation.dart';

abstract interface class MyApi {}

@InjectService(asType: MyApi)
class MyApiImpl implements MyApi {
  const MyApiImpl();
}
''',
        },
        (resolver) async {
          final lib = await resolver.libraryFor(
            AssetId.parse('a|lib/service.dart'),
          );
          return _serviceAnalyzer.analyze(lib);
        },
        resolverFor: 'a|lib/service.dart',
      );

      expect(services, hasLength(1));
      expect(services.first.exposedTypeName, 'MyApi');
    });

    test('extracts constructor dependencies', () async {
      final services = await _resolve(
        {
          'a|lib/service.dart': '''
import 'package:a/annotation.dart';

class Database {}

@injectService
class Repository {
  final Database db;
  const Repository(this.db);
}
''',
        },
        (resolver) async {
          final lib = await resolver.libraryFor(
            AssetId.parse('a|lib/service.dart'),
          );
          return _serviceAnalyzer.analyze(lib);
        },
        resolverFor: 'a|lib/service.dart',
      );

      expect(services, hasLength(1));
      expect(services.first.dependencies, hasLength(1));
      expect(services.first.dependencies.first.paramName, 'db');
      expect(services.first.dependencies.first.typeName, 'Database');
      expect(services.first.dependencies.first.isNamed, isFalse);
    });

    test('handles named parameters', () async {
      final services = await _resolve(
        {
          'a|lib/service.dart': '''
import 'package:a/annotation.dart';

class Config {}

@injectService
class AppService {
  final Config config;
  const AppService({required this.config});
}
''',
        },
        (resolver) async {
          final lib = await resolver.libraryFor(
            AssetId.parse('a|lib/service.dart'),
          );
          return _serviceAnalyzer.analyze(lib);
        },
        resolverFor: 'a|lib/service.dart',
      );

      expect(services.first.dependencies.first.isNamed, isTrue);
    });

    test('throws on abstract class', () async {
      await expectLater(
        _resolve(
          {
            'a|lib/service.dart': '''
import 'package:a/annotation.dart';

@injectService
abstract class AbstractService {}
''',
          },
          (resolver) async {
            final lib = await resolver.libraryFor(
              AssetId.parse('a|lib/service.dart'),
            );
            return _serviceAnalyzer.analyze(lib);
          },
          resolverFor: 'a|lib/service.dart',
        ),
        throwsA(
          isA<BuildError>().having(
            (e) => e.message,
            'message',
            contains('abstract'),
          ),
        ),
      );
    });

    test('throws when no unnamed constructor', () async {
      await expectLater(
        _resolve(
          {
            'a|lib/service.dart': '''
import 'package:a/annotation.dart';

@injectService
class NoConstructor {
  NoConstructor.named();
}
''',
          },
          (resolver) async {
            final lib = await resolver.libraryFor(
              AssetId.parse('a|lib/service.dart'),
            );
            return _serviceAnalyzer.analyze(lib);
          },
          resolverFor: 'a|lib/service.dart',
        ),
        throwsA(
          isA<BuildError>().having(
            (e) => e.message,
            'message',
            contains('unnamed constructor'),
          ),
        ),
      );
    });

    test('throws on multiple implements without asType', () async {
      await expectLater(
        _resolve(
          {
            'a|lib/service.dart': '''
import 'package:a/annotation.dart';

abstract interface class A {}
abstract interface class B {}

@injectService
class Multi implements A, B {
  const Multi();
}
''',
          },
          (resolver) async {
            final lib = await resolver.libraryFor(
              AssetId.parse('a|lib/service.dart'),
            );
            return _serviceAnalyzer.analyze(lib);
          },
          resolverFor: 'a|lib/service.dart',
        ),
        throwsA(
          isA<BuildError>().having(
            (e) => e.message,
            'message',
            contains('multiple interfaces'),
          ),
        ),
      );
    });
  });

  group('ProviderAnalyzer', () {
    const analyzer = ProviderAnalyzer();

    test('extracts provider from top-level variable', () async {
      final providers = await _resolve(
        {
          'a|lib/providers.dart': '''
import 'package:a/riverpod.dart';

class Database {}

final databaseProvider = Provider<Database>((ref) => Database());
''',
        },
        (resolver) async {
          final lib = await resolver.libraryFor(
            AssetId.parse('a|lib/providers.dart'),
          );
          return analyzer.analyze(lib);
        },
        resolverFor: 'a|lib/providers.dart',
      );

      expect(providers, hasLength(1));
      expect(providers.first.providerName, 'databaseProvider');
      expect(providers.first.providedType.getDisplayString(), 'Database');
    });

    test('ignores non-provider variables', () async {
      final providers = await _resolve(
        {
          'a|lib/other.dart': '''
final notAProvider = 42;
class Foo {}
''',
        },
        (resolver) async {
          final lib = await resolver.libraryFor(
            AssetId.parse('a|lib/other.dart'),
          );
          return analyzer.analyze(lib);
        },
        resolverFor: 'a|lib/other.dart',
      );

      expect(providers, isEmpty);
    });
  });

  group('DependencyResolver', () {
    const resolver = DependencyResolver();

    test('resolves deps from providers', () async {
      await _resolve(
        {
          'a|lib/all.dart': '''
import 'package:a/riverpod.dart';
import 'package:a/annotation.dart';

class Database {}

final databaseProvider = Provider<Database>((ref) => Database());

@injectService
class Repository {
  final Database db;
  const Repository(this.db);
}
''',
        },
        (r) async {
          final lib = await r.libraryFor(AssetId.parse('a|lib/all.dart'));

          final providerAnalyzer = const ProviderAnalyzer();

          final providers = providerAnalyzer.analyze(lib);
          final services = _serviceAnalyzer.analyze(lib);

          expect(providers, hasLength(1));
          expect(services, hasLength(1));

          final resolved = resolver.resolve(
            services: services,
            providers: providers,
            typeSystem: lib.typeSystem,
          );

          expect(resolved, hasLength(1));
          expect(resolved.first.resolvedDeps, hasLength(1));
          expect(
            resolved.first.resolvedDeps.values.first.providerName,
            'databaseProvider',
          );
        },
        resolverFor: 'a|lib/all.dart',
      );
    });

    test('throws on missing provider', () async {
      await _resolve(
        {
          'a|lib/all.dart': '''
import 'package:a/annotation.dart';

class Missing {}

@injectService
class NeedsDep {
  final Missing dep;
  const NeedsDep(this.dep);
}
''',
        },
        (r) async {
          final lib = await r.libraryFor(AssetId.parse('a|lib/all.dart'));

          final services = _serviceAnalyzer.analyze(lib);

          expect(
            () => resolver.resolve(
              services: services,
              providers: [],
              typeSystem: lib.typeSystem,
            ),
            throwsA(
              isA<BuildError>().having(
                (e) => e.message,
                'message',
                contains('No provider found'),
              ),
            ),
          );
        },
        resolverFor: 'a|lib/all.dart',
      );
    });
  });

  group('CodeGenerator', () {
    const generator = CodeGenerator();

    test('generates correct output for resolved service', () async {
      await _resolve(
        {
          'a|lib/all.dart': '''
import 'package:a/riverpod.dart';
import 'package:a/annotation.dart';

class Database {}

final databaseProvider = Provider<Database>((ref) => Database());

@injectService
class Repository {
  final Database db;
  const Repository(this.db);
}
''',
        },
        (r) async {
          final lib = await r.libraryFor(AssetId.parse('a|lib/all.dart'));

          final providers = const ProviderAnalyzer().analyze(lib);
          final services = _serviceAnalyzer.analyze(lib);

          final resolved = const DependencyResolver().resolve(
            services: services,
            providers: providers,
            typeSystem: lib.typeSystem,
          );

          final output = generator.generate(resolved);

          expect(output, contains('Provider<Repository>'));
          expect(output, contains('ref.watch(databaseProvider)'));
          expect(output, contains('Repository('));
          expect(output, contains("import 'package:riverpod/riverpod.dart'"));
        },
        resolverFor: 'a|lib/all.dart',
      );
    });

    test('generates named params correctly', () async {
      await _resolve(
        {
          'a|lib/all.dart': '''
import 'package:a/riverpod.dart';
import 'package:a/annotation.dart';

class Config {}

final configProvider = Provider<Config>((ref) => Config());

@injectService
class AppService {
  final Config config;
  const AppService({required this.config});
}
''',
        },
        (r) async {
          final lib = await r.libraryFor(AssetId.parse('a|lib/all.dart'));

          final providers = const ProviderAnalyzer().analyze(lib);
          final services = _serviceAnalyzer.analyze(lib);

          final resolved = const DependencyResolver().resolve(
            services: services,
            providers: providers,
            typeSystem: lib.typeSystem,
          );

          final output = generator.generate(resolved);

          expect(output, contains('config: ref.watch(configProvider)'));
        },
        resolverFor: 'a|lib/all.dart',
      );
    });

    test('generates no-arg constructor call for service without deps',
        () async {
      await _resolve(
        {
          'a|lib/all.dart': '''
import 'package:a/annotation.dart';

@injectService
class SimpleService {
  const SimpleService();
}
''',
        },
        (r) async {
          final lib = await r.libraryFor(AssetId.parse('a|lib/all.dart'));

          final services = _serviceAnalyzer.analyze(lib);

          final resolved = const DependencyResolver().resolve(
            services: services,
            providers: [],
            typeSystem: lib.typeSystem,
          );

          final output = generator.generate(resolved);

          expect(output, contains('Provider<SimpleService>'));
          expect(output, contains('SimpleService()'));
        },
        resolverFor: 'a|lib/all.dart',
      );
    });
  });
}
