import 'package:analyzer/dart/element/type_system.dart';

import '../analysis/service_analyzer.dart';
import '../models.dart';
import '../utils/type_utils.dart';

/// Resolves constructor dependencies of services to existing providers.
///
/// Also topologically sorts services so that services depending on
/// other injected services appear after their dependencies.
class DependencyResolver {
  const DependencyResolver();

  /// Resolves all [services] against [providers] using [typeSystem] for
  /// subtype checks. Returns resolved services in topological order.
  List<ResolvedService> resolve({
    required List<ServiceInfo> services,
    required List<ProviderInfo> providers,
    required TypeSystem typeSystem,
  }) {
    // Build a map of generated provider names from services, so we can
    // include them when resolving inter-service dependencies.
    final allProviders = List<ProviderInfo>.of(providers);

    // Add synthetic providers for the services themselves (they'll be
    // generated). This allows service A to depend on service B's provider.
    final serviceProviderNames = <String, ServiceInfo>{};
    for (final service in services) {
      final name = providerNameFromType(service.exposedTypeName);
      _checkProviderNameCollision(name, allProviders, service);
      serviceProviderNames[name] = service;
      allProviders.add(
        ProviderInfo(
          providerName: name,
          providedType: service.exposedType,
          sourceUri: '', // synthetic, won't be imported
        ),
      );
    }

    // Resolve each service's dependencies.
    final resolvedMap = <String, ResolvedService>{};
    for (final service in services) {
      final deps = <DependencyInfo, ProviderInfo>{};

      for (final dep in service.dependencies) {
        final matching = allProviders
            .where((p) => typeSystem.isSubtypeOf(p.providedType, dep.type))
            .toList();

        if (matching.isEmpty) {
          throw BuildError(
            'No provider found for dependency "${dep.paramName}" '
            'of type ${dep.typeName} in class ${service.className}. '
            'Ensure a Provider<${dep.typeName}> exists in your codebase.',
          );
        }

        if (matching.length > 1) {
          throw BuildError(
            'Ambiguous dependency "${dep.paramName}" of type ${dep.typeName} '
            'in class ${service.className}. '
            'Multiple providers match: '
            '${matching.map((p) => p.providerName).join(', ')}.',
          );
        }

        deps[dep] = matching.first;
      }

      resolvedMap[service.className] = ResolvedService(
        service: service,
        resolvedDeps: deps,
      );
    }

    return _topologicalSort(resolvedMap, serviceProviderNames);
  }

  void _checkProviderNameCollision(
    String name,
    List<ProviderInfo> existing,
    ServiceInfo service,
  ) {
    for (final p in existing) {
      if (p.providerName == name) {
        throw BuildError(
          'Provider name collision: generated provider "$name" for '
          '${service.className} conflicts with existing provider '
          '"${p.providerName}" from ${p.sourceUri}.',
        );
      }
    }
  }

  /// Topologically sort services based on their inter-service dependencies.
  List<ResolvedService> _topologicalSort(
    Map<String, ResolvedService> resolvedMap,
    Map<String, ServiceInfo> serviceProviderNames,
  ) {
    // Build adjacency: service class name → set of service class names it depends on.
    final providerToService = <String, String>{};
    for (final entry in serviceProviderNames.entries) {
      providerToService[entry.key] = entry.value.className;
    }

    final result = <ResolvedService>[];
    final visited = <String>{};
    final visiting = <String>{};

    void visit(String className) {
      if (visited.contains(className)) return;
      if (visiting.contains(className)) {
        throw BuildError(
          'Circular dependency detected involving class $className.',
        );
      }

      visiting.add(className);
      final resolved = resolvedMap[className]!;
      for (final provider in resolved.resolvedDeps.values) {
        final depServiceName = providerToService[provider.providerName];
        if (depServiceName != null && resolvedMap.containsKey(depServiceName)) {
          visit(depServiceName);
        }
      }
      visiting.remove(className);
      visited.add(className);
      result.add(resolved);
    }

    for (final className in resolvedMap.keys) {
      visit(className);
    }

    return result;
  }
}
