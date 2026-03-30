import 'package:build/build.dart';
import 'package:glob/glob.dart';

import 'analysis/provider_analyzer.dart';
import 'analysis/service_analyzer.dart';
import 'classifier.dart';
import 'codegen/code_generator.dart';
import 'models.dart';
import 'resolver/dependency_resolver.dart';

Builder riverpodInjectorBuilder(BuilderOptions options) =>
    RiverpodInjectorBuilder(options);

class RiverpodInjectorBuilder extends Builder {
  static const defaultOutputPath = 'services.g.dart';
  static final _dartFiles = Glob('**/*.dart');

  final String outputPath;
  final Classifier classifier;
  final ProviderAnalyzer providerAnalyzer;
  final ServiceAnalyzer serviceAnalyzer;
  final DependencyResolver dependencyResolver;
  final CodeGenerator codeGenerator;

  RiverpodInjectorBuilder(
    BuilderOptions options, {
    this.classifier = const ClassifierImpl(),
    this.providerAnalyzer = const ProviderAnalyzer(),
    this.serviceAnalyzer = const ServiceAnalyzer(),
    this.dependencyResolver = const DependencyResolver(),
    this.codeGenerator = const CodeGenerator(),
  }) : outputPath = options.config['output'] ?? defaultOutputPath;

  @override
  Map<String, List<String>> get buildExtensions => {
    r'$lib$': [outputPath],
  };

  @override
  Future<void> build(BuildStep buildStep) async {
    final allIds = await buildStep.findAssets(_dartFiles).toList();

    // Phase 1: Classify files by content.
    final providerAssetIds = <AssetId>[];
    final serviceAssetIds = <AssetId>[];

    for (final id in allIds) {
      final content = await buildStep.readAsString(id);
      final roles = classifier.classify(content);

      if (roles.contains(FileRole.provider)) providerAssetIds.add(id);
      if (roles.contains(FileRole.service)) serviceAssetIds.add(id);
    }

    if (serviceAssetIds.isEmpty) return;

    // Phase 2: Analyze providers.
    final allProviders = <ProviderInfo>[];
    for (final id in providerAssetIds) {
      if (!await buildStep.resolver.isLibrary(id)) continue;
      final library = await buildStep.resolver.libraryFor(id);
      allProviders.addAll(providerAnalyzer.analyze(library));
    }

    // Phase 3: Analyze services.
    final allServices = <ServiceInfo>[];
    for (final id in serviceAssetIds) {
      if (!await buildStep.resolver.isLibrary(id)) continue;
      final library = await buildStep.resolver.libraryFor(id);
      allServices.addAll(serviceAnalyzer.analyze(library));
    }

    if (allServices.isEmpty) return;

    // Phase 4: Resolve dependencies.
    // Get the type system from any resolved library.
    final firstServiceId = serviceAssetIds.first;
    final firstLibrary = await buildStep.resolver.libraryFor(firstServiceId);
    final typeSystem = firstLibrary.typeSystem;

    final resolvedServices = dependencyResolver.resolve(
      services: allServices,
      providers: allProviders,
      typeSystem: typeSystem,
    );

    // Phase 5: Generate code.
    final output = codeGenerator.generate(resolvedServices);

    if (output.isEmpty) return;

    final outputId = AssetId(
      buildStep.inputId.package,
      'lib/${outputPath.trim()}',
    );
    await buildStep.writeAsString(outputId, output);
  }
}
