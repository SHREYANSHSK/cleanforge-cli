import 'dart:io';

import 'package:cleanforge_cli/cleanforge_cli.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  group('CleanforgeConfig', () {
    test('fromPreset builds production preset correctly', () {
      final config = CleanforgeConfig.fromPreset('production');

      expect(config.flutterVersion, equals('3.50.2'));
      expect(config.state, equals('cubit'));
      expect(config.router, equals('go_router'));
      expect(config.http, equals('dio'));
      expect(config.serialization, equals('dart3'));
      expect(config.localStorage, equals('none'));
      expect(config.errorHandling, equals('result'));
      expect(config.leanDomain, isFalse);
      expect(config.generateRules, isTrue);
    });

    test('fromPreset builds riverpod preset correctly', () {
      final config = CleanforgeConfig.fromPreset(
        'riverpod',
        flutterVersion: '3.47.9',
      );

      expect(config.flutterVersion, equals('3.47.9'));
      expect(config.state, equals('riverpod'));
      expect(config.router, equals('go_router'));
      expect(config.http, equals('dio'));
      expect(config.serialization, equals('freezed'));
      expect(config.localStorage, equals('none'));
      expect(config.errorHandling, equals('result'));
      expect(config.leanDomain, isFalse);
    });

    test('fromPreset builds rapid preset correctly', () {
      final config = CleanforgeConfig.fromPreset(
        'rapid',
        flutterVersion: 'system',
      );

      expect(config.flutterVersion, equals('system'));
      expect(config.state, equals('getx'));
      expect(config.router, equals('go_router'));
      expect(config.http, equals('dio'));
      expect(config.serialization, equals('dart3'));
      expect(config.localStorage, equals('none'));
      expect(config.errorHandling, equals('result'));
      expect(config.leanDomain, isTrue);
    });

    test('fromPreset throws descriptive error for unknown preset', () {
      expect(
        () => CleanforgeConfig.fromPreset('unknown_preset'),
        throwsA(
          isA<CleanforgeConfigException>().having(
            (e) => e.message,
            'message',
            allOf(
              contains('unknown_preset'),
              contains('production'),
              contains('riverpod'),
              contains('rapid'),
            ),
          ),
        ),
      );
    });

    test('toYamlString and fromYamlFile round-trip cleanly', () {
      final tempDir = Directory.systemTemp.createTempSync('cleanforge_cfg_');
      try {
        final original = CleanforgeConfig(
          flutterVersion: '3.47.9',
          state: 'bloc',
          router: 'auto_route',
          http: 'http',
          serialization: 'json_serializable',
          localStorage: 'hive_ce',
          errorHandling: 'fpdart',
          leanDomain: true,
          generateRules: false,
        );

        final file = File(p.join(tempDir.path, 'cleanforge.yaml'));
        file.writeAsStringSync(original.toYamlString());

        final parsed = CleanforgeConfig.fromYamlFile(file);
        expect(parsed, equals(original));
      } finally {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('fromYamlFile throws descriptive errors on invalid enum values', () {
      final tempDir = Directory.systemTemp.createTempSync('cleanforge_cfg_');
      try {
        final file = File(p.join(tempDir.path, 'cleanforge.yaml'));

        file.writeAsStringSync('''
flutter_version: "3.50.2"
architecture:
  state: redux
  router: go_router
  http: dio
  serialization: dart3
  local_storage: none
  error_handling: result
  lean_domain: false
''');
        expect(
          () => CleanforgeConfig.fromYamlFile(file),
          throwsA(
            isA<CleanforgeConfigException>().having(
              (e) => e.message,
              'message',
              allOf(contains('architecture.state'), contains('redux')),
            ),
          ),
        );

        file.writeAsStringSync('''
flutter_version: "3.50.2"
architecture:
  state: cubit
  router: get_router
''');
        expect(
          () => CleanforgeConfig.fromYamlFile(file),
          throwsA(
            isA<CleanforgeConfigException>().having(
              (e) => e.message,
              'message',
              allOf(contains('architecture.router'), contains('get_router')),
            ),
          ),
        );

        file.writeAsStringSync('flutter_version: "3.50.2"\n');
        expect(
          () => CleanforgeConfig.fromYamlFile(file),
          throwsA(
            isA<CleanforgeConfigException>().having(
              (e) => e.message,
              'message',
              contains('architecture'),
            ),
          ),
        );
      } finally {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('toMasonVars emits all fields and derived booleans', () {
      final cubitVars = CleanforgeConfig.fromPreset('production').toMasonVars();
      expect(cubitVars['flutter_version'], equals('3.50.2'));
      expect(cubitVars['dart_sdk_constraint'], equals('^3.14.0'));
      expect(cubitVars['state'], equals('cubit'));
      expect(cubitVars['state_management'], equals('cubit'));
      expect(cubitVars['is_cubit'], isTrue);
      expect(cubitVars['is_bloc'], isFalse);
      expect(cubitVars['is_getx'], isFalse);
      expect(cubitVars['is_riverpod'], isFalse);
      expect(cubitVars['is_bloc_family'], isTrue);
      expect(cubitVars['is_go_router'], isTrue);
      expect(cubitVars['is_auto_route'], isFalse);
      expect(cubitVars['is_dio'], isTrue);
      expect(cubitVars['is_http'], isFalse);
      expect(cubitVars['is_result_error'], isTrue);
      expect(cubitVars['is_fpdart'], isFalse);
      expect(cubitVars['has_domain_usecases'], isTrue);

      final rapidVars = CleanforgeConfig.fromPreset('rapid').toMasonVars();
      expect(rapidVars['is_getx'], isTrue);
      expect(rapidVars['is_go_router'], isTrue);
      expect(rapidVars['is_bloc_family'], isFalse);
      expect(rapidVars['lean_domain'], isTrue);
      expect(rapidVars['has_domain_usecases'], isFalse);

      final blocVars = CleanforgeConfig.fromPreset('production')
          .copyWith(state: 'bloc')
          .toMasonVars();
      expect(blocVars['is_bloc'], isTrue);
      expect(blocVars['is_cubit'], isFalse);
      expect(blocVars['is_bloc_family'], isTrue);
    });
  });
}
