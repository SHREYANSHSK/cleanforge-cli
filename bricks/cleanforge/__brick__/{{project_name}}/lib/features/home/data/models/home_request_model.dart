{{#is_dart3_serialization}}
import 'package:{{package_name}}/features/home/domain/entities/home_request_entity.dart';

class HomeRequestModel extends HomeRequestEntity {
  HomeRequestModel({required super.id});

  factory HomeRequestModel.fromEntity(HomeRequestEntity entity) {
    return HomeRequestModel(id: entity.id);
  }

  Map<String, dynamic> toJson() => {'id': id};

  HomeRequestEntity toEntity() => HomeRequestEntity(id: id);
}
{{/is_dart3_serialization}}
{{#is_freezed}}
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:{{package_name}}/features/home/domain/entities/home_request_entity.dart';

part 'home_request_model.freezed.dart';
part 'home_request_model.g.dart';

@freezed
abstract class HomeRequestModel with _$HomeRequestModel {
  const HomeRequestModel._();

  const factory HomeRequestModel({
    required String id,
  }) = _HomeRequestModel;

  factory HomeRequestModel.fromJson(Map<String, dynamic> json) =>
      _$HomeRequestModelFromJson(json);

  factory HomeRequestModel.fromEntity(HomeRequestEntity entity) =>
      HomeRequestModel(id: entity.id);

  HomeRequestEntity toEntity() => HomeRequestEntity(id: id);
}
{{/is_freezed}}
{{#is_json_serializable}}
import 'package:json_annotation/json_annotation.dart';
import 'package:{{package_name}}/features/home/domain/entities/home_request_entity.dart';

part 'home_request_model.g.dart';

@JsonSerializable()
class HomeRequestModel extends HomeRequestEntity {
  HomeRequestModel({required super.id});

  factory HomeRequestModel.fromJson(Map<String, dynamic> json) =>
      _$HomeRequestModelFromJson(json);

  Map<String, dynamic> toJson() => _$HomeRequestModelToJson(this);

  factory HomeRequestModel.fromEntity(HomeRequestEntity entity) {
    return HomeRequestModel(id: entity.id);
  }

  HomeRequestEntity toEntity() => HomeRequestEntity(id: id);
}
{{/is_json_serializable}}
