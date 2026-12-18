import 'dart:io';

import 'package:cleanforge_cli/cleanforge_cli.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  group('AiRulesGenerator', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('cleanforge_ai_rules_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('creates all 4 AI rule files with valid YAML frontmatter', () async {
      final config = CleanforgeConfig.fromPreset('production');
      const generator = AiRulesGenerator();

      final written = await generator.generate(tempDir, config);

      expect(
        written,
        unorderedEquals(AiRulesGenerator.ruleFileRelativePaths),
      );

      for (final relPath in AiRulesGenerator.ruleFileRelativePaths) {
        final file = File(p.join(tempDir.path, relPath));
        expect(file.existsSync(), isTrue, reason: '$relPath should exist');
      }

      // Verify Cursor MDC frontmatter
      final cursorContent = File(
        p.join(tempDir.path, '.cursor/rules/cleanforge.mdc'),
      ).readAsStringSync();
      expect(cursorContent.startsWith('---\n'), isTrue);
      final cursorParts = cursorContent.split('---\n');
      expect(cursorParts.length, greaterThanOrEqualTo(3));
      final cursorYaml = loadYaml(cursorParts[1]) as YamlMap;
      expect(cursorYaml['description'], isA<String>());
      expect(cursorYaml['globs'],
          containsAll(['lib/**/*.dart', 'test/**/*.dart']));
      expect(cursorYaml['alwaysApply'], isTrue);

      // Verify Agent Skill frontmatter
      final skillContent = File(
        p.join(tempDir.path, '.agents/skills/cleanforge/SKILL.md'),
      ).readAsStringSync();
      expect(skillContent.startsWith('---\n'), isTrue);
      final skillParts = skillContent.split('---\n');
      expect(skillParts.length, greaterThanOrEqualTo(3));
      final skillYaml = loadYaml(skillParts[1]) as YamlMap;
      expect(skillYaml['name'], equals('cleanforge'));
      expect(skillYaml['description'], isA<String>());
    });

    test('adapts rules accurately for cubit + result + strict domain',
        () async {
      final config = CleanforgeConfig(
        state: 'cubit',
        router: 'go_router',
        http: 'dio',
        serialization: 'dart3',
        localStorage: 'none',
        errorHandling: 'result',
        leanDomain: false,
      );

      await const AiRulesGenerator().generate(tempDir, config);

      final claude = File(p.join(tempDir.path, 'CLAUDE.md')).readAsStringSync();
      final gemini = File(p.join(tempDir.path, 'GEMINI.md')).readAsStringSync();

      for (final content in [claude, gemini]) {
        expect(content, contains('`cubit`'));
        expect(content, contains('`go_router`'));
        expect(content, contains('`dart3`'));
        expect(content, contains('Strict 3-layer with UseCases'));
        expect(content, contains('switch (result)'));
        expect(content, contains('Success(:final data)'));
        expect(content, contains('Err(:final failure)'));
        expect(content, contains('cleanforge feature <snake_case_name>'));
        expect(
            content, contains('cleanforge method <feature_name> <methodName>'));
        expect(content, contains('cleanforge remove <feature_name>'));
        expect(content, contains('Required Project Structure'));
        expect(content, contains('Complete CLI Command Reference'));
        expect(content, contains('cleanforge sync-rules'));
        expect(content, contains('cleanforge mcp'));
        expect(content, contains('inspect_architecture'));
        expect(content, contains('generate_feature'));
        expect(content, contains('add_method'));
        expect(content, contains('remove_feature'));
        expect(content, contains('dart analyze --fatal-infos'));
        expect(content, contains('lib/features/'));
        expect(content, contains('presentation/'));
        expect(content, contains('cubit/'));
        expect(content, contains('usecases/'));
        expect(content, isNot(contains('build_runner')));
        expect(content, isNot(contains('`fpdart`')));
      }
    });

    test('adapts rules accurately for riverpod + fpdart + lean domain',
        () async {
      final config = CleanforgeConfig(
        state: 'riverpod',
        router: 'auto_route',
        http: 'http',
        serialization: 'freezed',
        localStorage: 'hive_ce',
        errorHandling: 'fpdart',
        leanDomain: true,
      );

      await const AiRulesGenerator().generate(tempDir, config);

      final cursor = File(
        p.join(tempDir.path, '.cursor/rules/cleanforge.mdc'),
      ).readAsStringSync();
      final skill = File(
        p.join(tempDir.path, '.agents/skills/cleanforge/SKILL.md'),
      ).readAsStringSync();

      for (final content in [cursor, skill]) {
        expect(content, contains('`riverpod`'));
        expect(content, contains('`auto_route`'));
        expect(content, contains('`freezed`'));
        expect(content, contains('`hive_ce`'));
        expect(content, contains('Lean 2-layer without UseCases'));
        expect(
            content, contains('result.fold((failure) => ..., (data) => ...)'));
        expect(
          content,
          contains('dart run build_runner build --delete-conflicting-outputs'),
        );
        expect(content, isNot(contains('Strict 3-layer')));
      }
    });

    test(
        'enforces UI resource, theme, routing, validator, widget, and storage guardrails across all rule files',
        () async {
      final config = CleanforgeConfig.fromPreset('production');
      await const AiRulesGenerator().generate(tempDir, config);

      for (final relPath in AiRulesGenerator.ruleFileRelativePaths) {
        final content = File(p.join(tempDir.path, relPath)).readAsStringSync();
        expect(content, contains('AppTextStyles'));
        expect(content, contains('common/core/theme/'));
        expect(content, contains('common/resources/'));
        expect(content, contains('AppSizes'));
        expect(content, contains('AppGaps'));
        expect(content, contains('AppColors'));
        expect(content, contains('AppStrings'));
        expect(content, contains('AppRouter'));
        expect(content, contains('common/core/utils/'));
        expect(content, contains('Validators'));
        expect(content, contains('presentation/widgets/'));
        expect(content, contains('common/widgets/'));
        expect(content, contains('storage_resources/'));
        expect(content, contains('LocalKeys'));
        expect(content, contains('APIEndpoints'));
        expect(content, contains('--endpoint'));
        expect(content, contains('context.go(AppRoutes.products)'));
        expect(content, contains("context.go('/products')"));
        expect(content, contains('CLEANFORGE:<feature>:START/END'));
        expect(content,
            contains('Documentation Maintenance & Production Standards'));
        expect(content, contains('CHANGELOG.md'));
        expect(content, contains('## [Unreleased]'));
        expect(content, contains('README.md'));
        expect(content, contains('docs/adr/'));
        expect(content, contains('Theme.of(context).textTheme.titleMedium'));
        expect(content, contains('AppGradients.cyanPurpleGradient'));
        expect(content, contains('AppGaps.h16'));
        expect(content, contains('AppSizes.lg'));
        expect(content, contains('AppIcons.home'));
        expect(content, contains('AppImages.homeBackground'));
        expect(content, contains('Validators.validateEmail'));
        expect(content, contains('Log.error('));
        expect(content, contains('LocalKeys.userId'));
        expect(content, contains('LocalKeys.accessToken'));
        expect(content, contains('AppColors.surfaceDark'));
        expect(content, contains('AppGradients.blackGradient'));
        expect(content, contains('Theme.of(context).colorScheme.primary'));
        expect(content, contains('NoInternetException'));
        expect(content, contains('e.isUnauthorized'));
        expect(content, contains('kDebugMode'));
        expect(content, contains("name: 'home'"));
      }
    });
  });
}
