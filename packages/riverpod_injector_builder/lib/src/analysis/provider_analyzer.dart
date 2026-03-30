import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

import '../models.dart';
import '../utils/type_utils.dart';

/// Extracts [ProviderInfo] from top-level variables in a [LibraryElement]
/// whose types are subtypes of Riverpod's `ProviderBase`.
class ProviderAnalyzer {
  const ProviderAnalyzer();

  List<ProviderInfo> analyze(LibraryElement library) {
    final providers = <ProviderInfo>[];

    for (final variable in library.topLevelVariables) {
      final type = variable.type;
      if (type is! InterfaceType) continue;

      final providedType = _extractProvidedType(type);
      if (providedType == null) continue;

      providers.add(
        ProviderInfo(
          providerName: variable.name!,
          providedType: providedType,
          sourceUri: library.uri.toString(),
        ),
      );
    }

    return providers;
  }

  /// Walks the supertypes of [type] looking for `ProviderBase<StateT>`
  /// and returns `StateT`.
  DartType? _extractProvidedType(InterfaceType type) {
    // Check if the type itself is ProviderBase
    if (type.element.name == 'ProviderBase') {
      return type.typeArguments.isNotEmpty ? type.typeArguments.first : null;
    }

    return extractTypeArgument(type, 'ProviderBase');
  }
}
