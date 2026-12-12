import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/entities/{{feat.snakeCase()}}_entity.dart';

sealed class {{feat.pascalCase()}}State {
  const {{feat.pascalCase()}}State();
}

final class {{feat.pascalCase()}}Initial extends {{feat.pascalCase()}}State {
  const {{feat.pascalCase()}}Initial();
}

final class {{feat.pascalCase()}}Loading extends {{feat.pascalCase()}}State {
  const {{feat.pascalCase()}}Loading();
}

final class {{feat.pascalCase()}}Loaded extends {{feat.pascalCase()}}State {
  const {{feat.pascalCase()}}Loaded(this.data);

  final {{feat.pascalCase()}}Entity data;
}

final class {{feat.pascalCase()}}Error extends {{feat.pascalCase()}}State {
  const {{feat.pascalCase()}}Error(this.message);

  final String message;
}
