import 'package:{{package_name}}/common/core/utils/errors/exceptions.dart';
import 'package:{{package_name}}/common/core/utils/logger/app_logger.dart';
import 'package:{{package_name}}/common/resources/network_resources/api_endpoints.dart';
import 'package:{{package_name}}/common/resources/network_resources/rest_client/rest_client.dart';
import 'package:{{package_name}}/features/home/data/models/home_model.dart';
import 'package:{{package_name}}/features/home/data/models/home_request_model.dart';
import 'package:{{package_name}}/features/home/domain/entities/home_request_entity.dart';

abstract class HomeRemoteDataSource {
  Future<HomeModel> fetchHomeData(HomeRequestEntity request);
}

class HomeRemoteDataSourceImpl implements HomeRemoteDataSource {
  final RestClient _restClient;

  HomeRemoteDataSourceImpl(this._restClient);

  @override
  Future<HomeModel> fetchHomeData(HomeRequestEntity request) async {
    try {
      final requestModel = HomeRequestModel.fromEntity(request);
      final response = await _restClient.get(
        APIEndpoints.homeDataByIdEndPoint(requestModel.id),
      );
      return HomeModel.fromJson(response as Map<String, dynamic>);
    } on NoInternetException {
      rethrow;
    } on APIException {
      rethrow;
    } catch (e, stackTrace) {
      Log.warning('Unexpected error while fetching home data', e, stackTrace);
      throw APIException(message: e.toString(), statusCode: -1);
    }
  }
}