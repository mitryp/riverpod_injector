import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

/// Walks the supertypes of [type] to find the type argument `T` of [targetName].
///
/// For example, given `MyProvider extends Provider<MyService>` and
/// `targetName = 'ProviderBase'`, returns the `DartType` for `MyService`.
DartType? extractTypeArgument(InterfaceType type, String targetName) {
  for (final supertype in type.allSupertypes) {
    if (supertype.element.name == targetName) {
      final args = supertype.typeArguments;
      if (args.isNotEmpty) return args.first;
    }
  }
  return null;
}

/// Returns the package: URI string for the library that defines [element].
String libraryUriOf(Element element) {
  return element.library!.uri.toString();
}

/// Converts a PascalCase name to camelCase.
String toCamelCase(String name) {
  if (name.isEmpty) return name;
  return name[0].toLowerCase() + name.substring(1);
}

/// Generates a provider variable name from a type name.
///
/// e.g. `Service` → `serviceProvider`
String providerNameFromType(String typeName) {
  return '${toCamelCase(typeName)}Provider';
}
