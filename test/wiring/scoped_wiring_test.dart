import 'dart:io';

import 'package:cleanforge_cli/cleanforge_cli.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  group('ScopedWiring', () {
    test('injectBeforeLastBrace is idempotent on repeated calls', () {
      const initial = '''
class AppRoutes {
  static const home = '/home';
}
''';

      final first = ScopedWiring.injectBeforeLastBrace(
        initial,
        featureName: 'orders',
        code: "  static const orders = '/orders';",
      );

      expect(first, contains('// [CLEANFORGE:orders:START]'));
      expect(first, contains("static const orders = '/orders';"));
      expect(first, contains('// [CLEANFORGE:orders:END]'));

      // Second injection updates in-place instead of duplicating.
      final second = ScopedWiring.injectBeforeLastBrace(
        first,
        featureName: 'orders',
        code: "  static const orders = '/orders_v2';",
      );

      expect(
        '// [CLEANFORGE:orders:START]'.allMatches(second).length,
        equals(1),
      );
      expect(second, contains("static const orders = '/orders_v2';"));
      expect(second, isNot(contains("static const orders = '/orders';")));
    });

    test('injectBlock with blockMatcher updates multiple slots in same file',
        () {
      const initial = '''
import 'package:get/get.dart';

class AppPages {
  static final pages = [
    GetPage(name: '/home'),
  ];
}
''';

      var updated = ScopedWiring.injectBlock(
        initial,
        featureName: 'orders',
        code: "import 'package:app/features/orders/orders_page.dart';",
        insertOffset: (_) => 0,
        blockMatcher: (block) => block.contains('import '),
      );

      updated = ScopedWiring.injectBlock(
        updated,
        featureName: 'orders',
        code: "    GetPage(name: '/orders'),",
        indent: '    ',
        insertOffset: (src) => src.indexOf('  ];'),
        blockMatcher: (block) => block.contains('GetPage('),
      );

      expect(
        '// [CLEANFORGE:orders:START]'.allMatches(updated).length,
        equals(2),
      );

      // Re-injecting imports replaces import slot without touching route slot.
      final reinjected = ScopedWiring.injectBlock(
        updated,
        featureName: 'orders',
        code: "import 'package:app/features/orders/orders_v2_page.dart';",
        insertOffset: (_) => 0,
        blockMatcher: (block) => block.contains('import '),
      );

      expect(
        '// [CLEANFORGE:orders:START]'.allMatches(reinjected).length,
        equals(2),
      );
      expect(
        reinjected,
        contains("import 'package:app/features/orders/orders_v2_page.dart';"),
      );
      expect(reinjected, contains("GetPage(name: '/orders'),"));
    });

    test(
        'stripFeatureBlocks removes all feature blocks cleanly without '
        'affecting neighboring features', () {
      const source = '''
// [CLEANFORGE:auth:START]
import 'package:app/features/auth/auth_page.dart';
// [CLEANFORGE:auth:END]
// [CLEANFORGE:orders:START]
import 'package:app/features/orders/orders_page.dart';
// [CLEANFORGE:orders:END]
// [CLEANFORGE:orders_history:START]
import 'package:app/features/orders_history/orders_history_page.dart';
// [CLEANFORGE:orders_history:END]
import 'package:get/get.dart';

class AppPages {
  static final pages = [
    // [CLEANFORGE:auth:START]
    GetPage(name: '/auth'),
    // [CLEANFORGE:auth:END]
    // [CLEANFORGE:orders:START]
    GetPage(name: '/orders'),
    // [CLEANFORGE:orders:END]
    // [CLEANFORGE:orders_history:START]
    GetPage(name: '/orders_history'),
    // [CLEANFORGE:orders_history:END]
  ];
}
''';

      final stripped = ScopedWiring.stripFeatureBlocks(source, 'orders');

      expect(stripped, isNot(contains('[CLEANFORGE:orders:START]')));
      expect(stripped, isNot(contains('[CLEANFORGE:orders:END]')));
      expect(stripped, isNot(contains('/orders\'')));
      expect(stripped, isNot(contains('orders_page.dart')));

      // Neighboring features (including prefix-similar `orders_history`) stay intact.
      expect(stripped, contains('[CLEANFORGE:auth:START]'));
      expect(stripped, contains("GetPage(name: '/auth'),"));
      expect(stripped, contains('[CLEANFORGE:orders_history:START]'));
      expect(stripped, contains("GetPage(name: '/orders_history'),"));
    });

    test('stripFeatureBlocks preserves the closing brace after removing home',
        () {
      const source = '''
Future<void> setupServiceLocator() async {
  // [CLEANFORGE:home:START]
  sl.registerFactory<HomeCubit>(() => HomeCubit());
  // [CLEANFORGE:home:END]


}
''';

      final stripped = ScopedWiring.stripFeatureBlocks(source, 'home');

      expect(stripped, contains('Future<void> setupServiceLocator() async {'));
      expect(stripped, endsWith('}\n'));
      expect(stripped, isNot(contains(r'$2')));
    });

    test('stripFeatureFromDirectory strips blocks across nested Dart files',
        () async {
      final tempDir =
          Directory.systemTemp.createTempSync('cleanforge_wiring_dir_');
      try {
        final routesFile =
            File(p.join(tempDir.path, 'routes', 'app_routes.dart'))
              ..createSync(recursive: true)
              ..writeAsStringSync('''
class AppRoutes {
  static const home = '/home';
  // [CLEANFORGE:orders:START]
  static const orders = '/orders';
  // [CLEANFORGE:orders:END]
}
''');

        final untouchedFile = File(p.join(tempDir.path, 'main.dart'))
          ..writeAsStringSync('void main() {}\n');

        final modified =
            await ScopedWiring.stripFeatureFromDirectory(tempDir, 'orders');

        expect(modified.map((f) => f.path), equals([routesFile.path]));
        final updatedRoutes = routesFile.readAsStringSync();
        expect(updatedRoutes, isNot(contains('orders')));
        expect(updatedRoutes, contains("static const home = '/home';"));
        expect(untouchedFile.readAsStringSync(), equals('void main() {}\n'));
      } finally {
        tempDir.deleteSync(recursive: true);
      }
    });
  });
}
