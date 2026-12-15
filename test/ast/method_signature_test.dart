import 'package:cleanforge_cli/cleanforge_cli.dart';
import 'package:test/test.dart';

void main() {
  group('MethodSignature', () {
    test('infers HTTP verbs from camelCase method names', () {
      expect(MethodSignature.inferHttpVerb('getOrders'), equals('get'));
      expect(MethodSignature.inferHttpVerb('fetchProfile'), equals('get'));
      expect(MethodSignature.inferHttpVerb('loadItems'), equals('get'));
      expect(MethodSignature.inferHttpVerb('findUser'), equals('get'));
      expect(MethodSignature.inferHttpVerb('searchProducts'), equals('get'));
      expect(MethodSignature.inferHttpVerb('listInvoices'), equals('get'));

      expect(MethodSignature.inferHttpVerb('createPayment'), equals('post'));
      expect(MethodSignature.inferHttpVerb('addCartItem'), equals('post'));
      expect(MethodSignature.inferHttpVerb('postComment'), equals('post'));
      expect(MethodSignature.inferHttpVerb('submitOrder'), equals('post'));
      expect(MethodSignature.inferHttpVerb('registerUser'), equals('post'));
      expect(MethodSignature.inferHttpVerb('sendOtp'), equals('post'));

      expect(MethodSignature.inferHttpVerb('updateProfile'), equals('put'));
      expect(MethodSignature.inferHttpVerb('editPost'), equals('put'));
      expect(MethodSignature.inferHttpVerb('saveSettings'), equals('put'));

      expect(MethodSignature.inferHttpVerb('patchOrder'), equals('patch'));

      expect(MethodSignature.inferHttpVerb('deleteAccount'), equals('delete'));
      expect(MethodSignature.inferHttpVerb('removeItem'), equals('delete'));
      expect(MethodSignature.inferHttpVerb('cancelBooking'), equals('delete'));

      expect(MethodSignature.inferHttpVerb('syncData'), equals('get'));
    });

    test('parses simple and generic parameters cleanly', () {
      final sig = MethodSignature(
        featureName: 'orders',
        methodName: 'createOrder',
        rawReturnType: 'Order',
        rawParams: 'String userId, int page, Map<String, dynamic> payload',
      );

      expect(
        sig.params,
        equals([
          const ParamSpec(type: 'String', name: 'userId'),
          const ParamSpec(type: 'int', name: 'page'),
          const ParamSpec(type: 'Map<String, dynamic>', name: 'payload'),
        ]),
      );
      expect(
        sig.namedParamDeclarations,
        equals(
          '{required String userId, required int page, required Map<String, dynamic> payload}',
        ),
      );
      expect(
        sig.namedParamPassThrough,
        equals('userId: userId, page: page, payload: payload'),
      );
    });

    test('maps Model and Entity return types accurately', () {
      final listSig = MethodSignature(
        featureName: 'orders',
        methodName: 'getOrders',
        rawReturnType: 'List<Order>',
      );
      expect(listSig.dataSourceType, equals('List<OrderModel>'));
      expect(listSig.domainType, equals('List<OrderEntity>'));
      expect(listSig.dataSourceReturnType, equals('Future<List<OrderModel>>'));
      expect(listSig.isEntityList, isTrue);

      final singleSig = MethodSignature(
        featureName: 'orders',
        methodName: 'getOrder',
        rawReturnType: 'OrderEntity',
      );
      expect(singleSig.dataSourceType, equals('OrderModel'));
      expect(singleSig.domainType, equals('OrderEntity'));
      expect(singleSig.returnsEntity, isTrue);

      final primitiveSig = MethodSignature(
        featureName: 'orders',
        methodName: 'deleteOrder',
        rawReturnType: 'bool',
      );
      expect(primitiveSig.dataSourceType, equals('bool'));
      expect(primitiveSig.domainType, equals('bool'));
      expect(primitiveSig.returnsEntity, isFalse);

      final voidSig = MethodSignature(
        featureName: 'orders',
        methodName: 'clearCache',
        rawReturnType: 'void',
      );
      expect(voidSig.isVoid, isTrue);
      expect(voidSig.dataSourceType, equals('void'));
      expect(voidSig.domainType, equals('void'));
    });

    test('computes kebab, snake, and pascal names', () {
      final sig = MethodSignature(
        featureName: 'order_items',
        methodName: 'getOrderItems',
      );
      expect(sig.kebabMethodName, equals('get-order-items'));
      expect(sig.snakeMethodName, equals('get_order_items'));
      expect(sig.pascalMethodName, equals('GetOrderItems'));
      expect(sig.featurePascalName, equals('OrderItems'));
      expect(sig.featureCamelName, equals('orderItems'));
    });
  });
}
