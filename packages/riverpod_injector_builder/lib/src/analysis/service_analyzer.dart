import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

import '../models.dart';
import '../utils/type_utils.dart';

/// Extracts [ServiceInfo] from classes annotated with `@InjectService`
/// in a [LibraryElement].
class ServiceAnalyzer {
  /// The annotation library URI to match. Defaults to the real annotation
  /// package URI; can be overridden for testing.
  final String annotationUri;

  const ServiceAnalyzer({
    this.annotationUri =
        'package:riverpod_injector_annotation/riverpod_injector_annotation.dart',
  });

  List<ServiceInfo> analyze(LibraryElement library) {
    final services = <ServiceInfo>[];

    for (final classElement in library.classes) {
      final annotation = _findInjectServiceAnnotation(classElement);
      if (annotation == null) continue;

      _validateClass(classElement);

      final (exposedType, exposedTypeUri) =
          _resolveExposedType(classElement, annotation);

      final constructor = classElement.unnamedConstructor!;
      final dependencies = constructor.formalParameters
          .map(
            (param) => DependencyInfo(
              paramName: param.name!,
              type: param.type,
              typeName: param.type.getDisplayString(),
              isNamed: param.isNamed,
            ),
          )
          .toList();

      services.add(
        ServiceInfo(
          className: classElement.name!,
          exposedType: exposedType,
          exposedTypeName: exposedType.getDisplayString(),
          dependencies: dependencies,
          sourceUri: library.uri.toString(),
          exposedTypeUri: exposedTypeUri,
        ),
      );
    }

    return services;
  }

  ElementAnnotation? _findInjectServiceAnnotation(ClassElement element) {
    for (final annotation in element.metadata.annotations) {
      final annotationElement = annotation.element;
      if (annotationElement == null) continue;

      final libraryUri = annotationElement.library?.uri.toString();
      if (libraryUri != annotationUri) continue;

      // Match both `@InjectService()` constructor and `@injectService` const.
      if (annotationElement is ConstructorElement &&
          annotationElement.enclosingElement.name == 'InjectService') {
        return annotation;
      }
      if (annotationElement is GetterElement ||
          annotationElement is PropertyAccessorElement) {
        if (annotationElement.name == 'injectService') {
          return annotation;
        }
      }
    }
    return null;
  }

  void _validateClass(ClassElement element) {
    if (element.isAbstract) {
      throw BuildError(
        'Class ${element.name} is abstract and cannot be annotated with '
        '@InjectService. Only concrete classes can be injected.',
      );
    }

    final constructor = element.unnamedConstructor;
    if (constructor == null) {
      throw BuildError(
        'Class ${element.name} has no unnamed constructor. '
        '@InjectService requires an unnamed constructor for instantiation.',
      );
    }
  }

  /// Returns the exposed type and its import URI (if different from source).
  ///
  /// Priority: asType annotation param > single implements > concrete class.
  (DartType, String?) _resolveExposedType(
    ClassElement element,
    ElementAnnotation annotation,
  ) {
    // Try asType from annotation.
    final constantValue = annotation.computeConstantValue();
    if (constantValue != null) {
      final asTypeValue = constantValue.getField('asType')?.toTypeValue();
      if (asTypeValue != null) {
        final typeElement = asTypeValue is InterfaceType
            ? asTypeValue.element
            : null;
        final typeUri =
            typeElement != null ? libraryUriOf(typeElement) : null;
        final sourceUri = element.library.uri.toString();
        return (asTypeValue, typeUri != sourceUri ? typeUri : null);
      }
    }

    // Try implements clause.
    final interfaces = element.interfaces;
    if (interfaces.length == 1) {
      final iface = interfaces.first;
      final typeUri = libraryUriOf(iface.element);
      final sourceUri = element.library.uri.toString();
      return (iface as DartType, typeUri != sourceUri ? typeUri : null);
    }

    if (interfaces.length > 1) {
      throw BuildError(
        'Class ${element.name} implements multiple interfaces '
        '(${interfaces.map((i) => i.element.name).join(', ')}). '
        'Use @InjectService(asType: YourType) to specify which type to expose.',
      );
    }

    // Fall back to concrete class type.
    final concreteType = element.thisType;
    return (concreteType as DartType, null);
  }
}

class BuildError implements Exception {
  final String message;
  const BuildError(this.message);

  @override
  String toString() => message;
}
