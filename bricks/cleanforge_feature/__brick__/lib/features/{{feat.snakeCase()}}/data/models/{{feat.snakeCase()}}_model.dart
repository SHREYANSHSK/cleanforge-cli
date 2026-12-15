{{#is_dart3_serialization}}
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/entities/{{feat.snakeCase()}}_entity.dart';

// TODO(ai): Mirror domain fields, implement JSON serialization, and map fields in toEntity().
class {{feat.pascalCase()}}Model extends {{feat.pascalCase()}}Entity {
  {{feat.pascalCase()}}Model({
    required super.id,
    required super.name,
  });

  factory {{feat.pascalCase()}}Model.fromJson(Map<String, dynamic> json) {
    return {{feat.pascalCase()}}Model(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
      };

  {{feat.pascalCase()}}Entity toEntity() =>
      {{feat.pascalCase()}}Entity(id: id, name: name);

  factory {{feat.pascalCase()}}Model.fromEntity(
    {{feat.pascalCase()}}Entity entity,
  ) {
    return {{feat.pascalCase()}}Model(id: entity.id, name: entity.name);
  }
}
{{/is_dart3_serialization}}
{{#is_freezed}}
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/entities/{{feat.snakeCase()}}_entity.dart';

part '{{feat.snakeCase()}}_model.freezed.dart';
part '{{feat.snakeCase()}}_model.g.dart';

// TODO(ai): Mirror domain fields, implement JSON serialization, and map fields in toEntity().
@freezed
abstract class {{feat.pascalCase()}}Model with _${{feat.pascalCase()}}Model {
  const {{feat.pascalCase()}}Model._();

  const factory {{feat.pascalCase()}}Model({
    @Default('') String id,
    @Default('') String name,
  }) = _{{feat.pascalCase()}}Model;

  factory {{feat.pascalCase()}}Model.fromJson(Map<String, dynamic> json) =>
      _${{feat.pascalCase()}}ModelFromJson(json);

  {{feat.pascalCase()}}Entity toEntity() =>
      {{feat.pascalCase()}}Entity(id: id, name: name);

  factory {{feat.pascalCase()}}Model.fromEntity(
    {{feat.pascalCase()}}Entity entity,
  ) =>
      {{feat.pascalCase()}}Model(id: entity.id, name: entity.name);
}
{{/is_freezed}}
{{#is_json_serializable}}
import 'package:json_annotation/json_annotation.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/entities/{{feat.snakeCase()}}_entity.dart';

part '{{feat.snakeCase()}}_model.g.dart';

@JsonSerializable()
// TODO(ai): Mirror domain fields, implement JSON serialization, and map fields in toEntity().
class {{feat.pascalCase()}}Model extends {{feat.pascalCase()}}Entity {
  {{feat.pascalCase()}}Model({
    required super.id,
    required super.name,
  });

  factory {{feat.pascalCase()}}Model.fromJson(Map<String, dynamic> json) =>
      _${{feat.pascalCase()}}ModelFromJson(json);

  Map<String, dynamic> toJson() => _${{feat.pascalCase()}}ModelToJson(this);

  {{feat.pascalCase()}}Entity toEntity() =>
      {{feat.pascalCase()}}Entity(id: id, name: name);

  factory {{feat.pascalCase()}}Model.fromEntity(
    {{feat.pascalCase()}}Entity entity,
  ) {
    return {{feat.pascalCase()}}Model(id: entity.id, name: entity.name);
  }
}
{{/is_json_serializable}}