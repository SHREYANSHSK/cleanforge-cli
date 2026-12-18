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

    test(
        'parses endpoints without path variables into static const APIEndpoints declaration',
        () {
      final sig = MethodSignature(
        featureName: 'orders',
        methodName: 'getOrders',
        rawReturnType: 'List<Order>',
        rawParams: 'int page',
        rawEndpoint: 'api/v1/orders',
      );
      expect(sig.hasCustomEndpoint, isTrue);
      expect(sig.endpointPath, equals('/api/v1/orders'));
      expect(sig.pathVariables, isEmpty);
      expect(sig.apiEndpointMemberName, equals('getOrdersEndPoint'));
      expect(
        sig.apiEndpointDeclaration,
        equals("  static const String getOrdersEndPoint = '/api/v1/orders';"),
      );
      expect(sig.nonPathParams,
          equals([const ParamSpec(type: 'int', name: 'page')]));
    });

    test(
        r'extracts path variables ({var}, :var, $var, ${var}) and separates query/body params',
        () {
      final braceSig = MethodSignature(
        featureName: 'orders',
        methodName: 'updateOrderItem',
        rawReturnType: 'bool',
        rawParams: 'String orderId, int itemId, String status',
        rawEndpoint: '/orders/{orderId}/items/{itemId}',
      );
      expect(braceSig.pathVariables, equals(['orderId', 'itemId']));
      expect(braceSig.dartEndpointPath,
          equals('/orders/\$orderId/items/\$itemId'));
      expect(
        braceSig.apiEndpointDeclaration,
        equals(
          "  static String updateOrderItemEndPoint(String orderId, int itemId) => '/orders/\$orderId/items/\$itemId';",
        ),
      );
      expect(
        braceSig.nonPathParams,
        equals([const ParamSpec(type: 'String', name: 'status')]),
      );

      final colonSig = MethodSignature(
        featureName: 'products',
        methodName: 'getProductById',
        rawEndpoint: '/products/:productId',
      );
      expect(colonSig.pathVariables, equals(['productId']));
      expect(colonSig.dartEndpointPath, equals('/products/\$productId'));
      expect(
        colonSig.apiEndpointDeclaration,
        equals(
          "  static String getProductByIdEndPoint(Object productId) => '/products/\$productId';",
        ),
      );

      final dollarSig = MethodSignature(
        featureName: 'users',
        methodName: 'getUser',
        rawEndpoint: '/users/\${userId}/profile/\$tab',
      );
      expect(dollarSig.pathVariables, equals(['userId', 'tab']));
      expect(
          dollarSig.dartEndpointPath, equals('/users/\$userId/profile/\$tab'));
    });

    test('defaults endpoint when omitted', () {
      final sig = MethodSignature(
        featureName: 'orders',
        methodName: 'getOrders',
      );
      expect(sig.hasCustomEndpoint, isFalse);
      expect(sig.endpointPath, equals('/orders/get-orders'));
      expect(sig.pathVariables, isEmpty);
      expect(sig.apiEndpointMemberName, equals('getOrdersEndPoint'));
    });
  });
}
