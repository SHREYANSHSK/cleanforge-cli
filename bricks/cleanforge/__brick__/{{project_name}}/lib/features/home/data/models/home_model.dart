{{#is_dart3_serialization}}
import 'package:{{package_name}}/features/home/domain/entities/home_entity.dart';

class HomeModel {
  final String id;
  final String name;

  const HomeModel({
    required this.id,
    required this.name,
  });

  factory HomeModel.fromJson(Map<String, dynamic> json) {
    return HomeModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
    };
  }

  HomeEntity toEntity() => HomeEntity(id: id, name: name);

  factory HomeModel.fromEntity(HomeEntity entity) {
    return HomeModel(id: entity.id, name: entity.name);
  }
}
{{/is_dart3_serialization}}
{{#is_freezed}}
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:{{package_name}}/features/home/domain/entities/home_entity.dart';

part 'home_model.freezed.dart';
part 'home_model.g.dart';

@freezed
abstract class HomeModel with _$HomeModel {
  const HomeModel._();

  const factory HomeModel({
    @Default('') String id,
    @Default('') String name,
  }) = _HomeModel;

  factory HomeModel.fromJson(Map<String, dynamic> json) =>
      _$HomeModelFromJson(json);

  HomeEntity toEntity() => HomeEntity(id: id, name: name);

  factory HomeModel.fromEntity(HomeEntity entity) =>
      HomeModel(id: entity.id, name: entity.name);
}
{{/is_freezed}}
{{#is_json_serializable}}
import 'package:json_annotation/json_annotation.dart';
import 'package:{{package_name}}/features/home/domain/entities/home_entity.dart';

part 'home_model.g.dart';

@JsonSerializable()
class HomeModel {
  final String id;
  final String name;

  const HomeModel({
    required this.id,
    required this.name,
  });

  factory HomeModel.fromJson(Map<String, dynamic> json) =>
      _$HomeModelFromJson(json);

  Map<String, dynamic> toJson() => _$HomeModelToJson(this);

  HomeEntity toEntity() => HomeEntity(id: id, name: name);

  factory HomeModel.fromEntity(HomeEntity entity) {
    return HomeModel(id: entity.id, name: entity.name);
  }
}
{{/is_json_serializable}}