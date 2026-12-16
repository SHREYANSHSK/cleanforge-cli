import 'dart:io';

import 'package:path/path.dart' as p;

final _snakeCaseRegex = RegExp(r'^[a-z][a-z0-9_]*$');
final _camelCaseRegex = RegExp(r'^[a-z][a-zA-Z0-9]*$');
final _orgRegex = RegExp(r'^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$');

/// Returns `true` if [name] is a valid Dart package / snake_case identifier.
///
/// Must start with a lowercase letter and contain only lowercase letters,
/// digits, and underscores.
bool isValidSnakeCase(String name) => _snakeCaseRegex.hasMatch(name);

/// Returns `true` if [name] is a valid camelCase Dart method identifier.
///
/// Must start with a lowercase letter and contain only alphanumeric characters.
bool isValidCamelCase(String name) => _camelCaseRegex.hasMatch(name);

/// Alias for [isValidSnakeCase] for Dart/Flutter package names.
bool isValidPackageName(String name) => isValidSnakeCase(name);

/// Returns `true` if [org] is a valid reverse-domain organization identifier
/// (e.g. `com.example` or `com.my_company.app`).
bool isValidOrg(String org) => _orgRegex.hasMatch(org);

/// Returns `true` if [directory] appears to be a Dart/Flutter project root
/// (contains a `pubspec.yaml` file).
bool isProjectRoot(Directory directory) {
  final pubspec = File(p.join(directory.path, 'pubspec.yaml'));
  return pubspec.existsSync();
}
