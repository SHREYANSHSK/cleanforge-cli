import 'package:cleanforge_cli/cleanforge_cli.dart';
import 'package:test/test.dart';

void main() {
  group('AstCodeInjector', () {
    test('injectMethodIntoClass inserts method before class closing brace', () {
      const source = '''
class OrdersRemoteDataSource {
  Future<void> existingMethod();
}
''';

      final updated = AstCodeInjector.injectMethodIntoClass(
        source: source,
        className: 'OrdersRemoteDataSource',
        methodName: 'getOrders',
        codeSnippet: '  Future<List<OrderModel>> getOrders();',
      );

      expect(updated, contains('Future<List<OrderModel>> getOrders();'));
      expect(AstCodeInjector.hasSyntaxErrors(updated), isFalse);
    });

    test('injectMethodIntoClass throws DuplicateMethodException on duplicate',
        () {
      const source = '''
class OrdersCubit {
  Future<void> getOrders() async {}
}
''';

      expect(
        () => AstCodeInjector.injectMethodIntoClass(
          source: source,
          className: 'OrdersCubit',
          methodName: 'getOrders',
          codeSnippet: '  Future<void> getOrders() async {}',
        ),
        throwsA(isA<DuplicateMethodException>()),
      );
    });

    test('injectStatementIntoConstructor injects on<Event> inside BLoC ctor',
        () {
      const source = '''
class OrdersBloc extends Bloc<OrdersEvent, OrdersState> {
  OrdersBloc() : super(const OrdersInitial()) {
    on<FetchOrdersDataEvent>(_onFetchData);
  }
}
''';

      final updated = AstCodeInjector.injectStatementIntoConstructor(
        source: source,
        className: 'OrdersBloc',
        statementSnippet: 'on<GetOrdersEvent>(_onGetOrders);',
      );

      expect(updated, contains('on<GetOrdersEvent>(_onGetOrders);'));
      expect(AstCodeInjector.hasSyntaxErrors(updated), isFalse);
    });

    test(
        'appendTopLevelDeclaration appends new sealed class and skips existing',
        () {
      const source = '''
sealed class OrdersEvent {
  const OrdersEvent();
}
''';

      final updated = AstCodeInjector.appendTopLevelDeclaration(
        source: source,
        declarationName: 'GetOrdersEvent',
        codeSnippet: '''
final class GetOrdersEvent extends OrdersEvent {
  const GetOrdersEvent();
}''',
      );

      expect(
          updated, contains('final class GetOrdersEvent extends OrdersEvent'));
      expect(AstCodeInjector.hasSyntaxErrors(updated), isFalse);

      // Calling again should be idempotent.
      final second = AstCodeInjector.appendTopLevelDeclaration(
        source: updated,
        declarationName: 'GetOrdersEvent',
        codeSnippet: 'final class GetOrdersEvent extends OrdersEvent {}',
      );
      expect(second, equals(updated));
    });

    test(
        'appendTestGroupToMain appends group inside main() and skips duplicate',
        () {
      const source = '''
void main() {
  group('fetchOrdersData', () {
    test('ok', () {});
  });
}
''';

      final updated = AstCodeInjector.appendTestGroupToMain(
        source: source,
        groupName: 'getOrders',
        testGroupSnippet: '''
  group('getOrders', () {
    test('succeeds', () {});
  });''',
      );

      expect(updated, contains("group('getOrders'"));
      expect(AstCodeInjector.hasSyntaxErrors(updated), isFalse);

      final second = AstCodeInjector.appendTestGroupToMain(
        source: updated,
        groupName: 'getOrders',
        testGroupSnippet: "  group('getOrders', () {});",
      );
      expect(second, equals(updated));
    });
  });
}
