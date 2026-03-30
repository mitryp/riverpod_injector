import 'package:analyzer/dart/element/type.dart';

class ServiceInfo {
  final String className;

  /// The type this service should be exposed as (asType > implements > concrete).
  final DartType exposedType;
  final String exposedTypeName;

  /// Constructor parameters that need to be injected.
  final List<DependencyInfo> dependencies;

  /// The package: URI for importing this class.
  final String sourceUri;

  /// The package: URI for importing the exposed type, if different from [sourceUri].
  final String? exposedTypeUri;

  const ServiceInfo({
    required this.className,
    required this.exposedType,
    required this.exposedTypeName,
    required this.dependencies,
    required this.sourceUri,
    this.exposedTypeUri,
  });
}

class DependencyInfo {
  final String paramName;
  final DartType type;
  final String typeName;
  final bool isNamed;

  const DependencyInfo({
    required this.paramName,
    required this.type,
    required this.typeName,
    required this.isNamed,
  });
}

class ProviderInfo {
  /// The variable name of the provider (e.g. "someProvider").
  final String providerName;

  /// The type `T` in `Provider<T>`.
  final DartType providedType;

  /// The package: URI for importing this provider.
  final String sourceUri;

  const ProviderInfo({
    required this.providerName,
    required this.providedType,
    required this.sourceUri,
  });
}

class ResolvedService {
  final ServiceInfo service;
  final Map<DependencyInfo, ProviderInfo> resolvedDeps;

  const ResolvedService({
    required this.service,
    required this.resolvedDeps,
  });
}
