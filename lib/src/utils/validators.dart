import 'dart:io';

import 'package:path/path.dart' as p;

final _snakeCaseRegex = RegExp(r'^[a-z][a-z0-9_]*$');

/// Returns `true` if [name] is a valid Dart package / snake_case identifier.
///
/// Must start with a lowercase letter and contain only lowercase letters,
/// digits, and underscores.
bool isValidSnakeCase(String name) => _snakeCaseRegex.hasMatch(name);

/// Alias for [isValidSnakeCase] for Dart/Flutter package names.
bool isValidPackageName(String name) => isValidSnakeCase(name);

/// Returns `true` if [directory] appears to be a Dart/Flutter project root
/// (contains a `pubspec.yaml` file).
bool isProjectRoot(Directory directory) {
  final pubspec = File(p.join(directory.path, 'pubspec.yaml'));
  return pubspec.existsSync();
}
