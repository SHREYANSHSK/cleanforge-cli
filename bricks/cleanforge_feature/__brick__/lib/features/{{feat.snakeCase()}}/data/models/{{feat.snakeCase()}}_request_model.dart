{{#is_dart3_serialization}}
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/entities/{{feat.snakeCase()}}_request_entity.dart';

class {{feat.pascalCase()}}RequestModel extends {{feat.pascalCase()}}RequestEntity {
  {{feat.pascalCase()}}RequestModel({required super.id});

  factory {{feat.pascalCase()}}RequestModel.fromEntity(
    {{feat.pascalCase()}}RequestEntity entity,
  ) {
    return {{feat.pascalCase()}}RequestModel(id: entity.id);
  }

  Map<String, dynamic> toJson() => {'id': id};

  {{feat.pascalCase()}}RequestEntity toEntity() =>
      {{feat.pascalCase()}}RequestEntity(id: id);
}
{{/is_dart3_serialization}}
{{#is_freezed}}
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/entities/{{feat.snakeCase()}}_request_entity.dart';

part '{{feat.snakeCase()}}_request_model.freezed.dart';
part '{{feat.snakeCase()}}_request_model.g.dart';

@freezed
abstract class {{feat.pascalCase()}}RequestModel
    with _${{feat.pascalCase()}}RequestModel {
  const {{feat.pascalCase()}}RequestModel._();

  const factory {{feat.pascalCase()}}RequestModel({
    required String id,
  }) = _{{feat.pascalCase()}}RequestModel;

  factory {{feat.pascalCase()}}RequestModel.fromJson(
    Map<String, dynamic> json,
  ) =>
      _${{feat.pascalCase()}}RequestModelFromJson(json);

  factory {{feat.pascalCase()}}RequestModel.fromEntity(
    {{feat.pascalCase()}}RequestEntity entity,
  ) =>
      {{feat.pascalCase()}}RequestModel(id: entity.id);

  {{feat.pascalCase()}}RequestEntity toEntity() =>
      {{feat.pascalCase()}}RequestEntity(id: id);
}
{{/is_freezed}}
{{#is_json_serializable}}
import 'package:json_annotation/json_annotation.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/entities/{{feat.snakeCase()}}_request_entity.dart';

part '{{feat.snakeCase()}}_request_model.g.dart';

@JsonSerializable()
class {{feat.pascalCase()}}RequestModel extends {{feat.pascalCase()}}RequestEntity {
  {{feat.pascalCase()}}RequestModel({required super.id});

  factory {{feat.pascalCase()}}RequestModel.fromJson(
    Map<String, dynamic> json,
  ) =>
      _${{feat.pascalCase()}}RequestModelFromJson(json);

  Map<String, dynamic> toJson() =>
      _${{feat.pascalCase()}}RequestModelToJson(this);

  factory {{feat.pascalCase()}}RequestModel.fromEntity(
    {{feat.pascalCase()}}RequestEntity entity,
  ) {
    return {{feat.pascalCase()}}RequestModel(id: entity.id);
  }

  {{feat.pascalCase()}}RequestEntity toEntity() =>
      {{feat.pascalCase()}}RequestEntity(id: id);
}
{{/is_json_serializable}}
