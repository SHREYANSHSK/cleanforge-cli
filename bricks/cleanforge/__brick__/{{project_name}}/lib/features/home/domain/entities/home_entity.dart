/// Immutable domain entity for the starter `home` feature with value equality.
class HomeEntity {
  final String id;
  final String name;

  const HomeEntity({
    required this.id,
    required this.name,
  });

  HomeEntity copyWith({
    String? id,
    String? name,
  }) {
    return HomeEntity(
      id: id ?? this.id,
      name: name ?? this.name,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HomeEntity && other.id == id && other.name == name);

  @override
  int get hashCode => Object.hash(id, name);

  @override
  String toString() => 'HomeEntity(id: $id, name: $name)';
}
