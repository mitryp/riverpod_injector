enum FileRole { service, provider }

abstract interface class Classifier {
  Set<FileRole> classify(String content);
}

class ClassifierImpl implements Classifier {
  static final _defs = RegExp(
    r'([Pp]rovider|[Nn]otifier|@?[Rr]iverpod)|(@[Ii]njectService)',
  );

  const ClassifierImpl();

  @override
  Set<FileRole> classify(String content) {
    final defsMatches = _defs.allMatches(content);

    var isProvider = false;
    var isService = false;

    for (final match in defsMatches) {
      isProvider |= match.group(1) != null;
      isService |= match.group(2) != null;

      if (isProvider && isService) break;
    }

    return {if (isProvider) .provider, if (isService) .service};
  }
}
