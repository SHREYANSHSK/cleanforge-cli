sealed class {{feat.pascalCase()}}Event {
  const {{feat.pascalCase()}}Event();
}

final class Fetch{{feat.pascalCase()}}DataEvent extends {{feat.pascalCase()}}Event {
  const Fetch{{feat.pascalCase()}}DataEvent({this.id = '1'});

  final String id;
}
