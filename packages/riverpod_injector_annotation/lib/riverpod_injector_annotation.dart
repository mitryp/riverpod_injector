import 'package:meta/meta_meta.dart';

const injectService = InjectService();

@Target({.classType})
class InjectService {
  final Type? asType;

  const InjectService({this.asType});
}
