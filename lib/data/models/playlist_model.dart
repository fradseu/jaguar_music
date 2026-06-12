class PlaylistModel {
  final String id;
  final String name;
  final String? description;
  final DateTime createdAt;
  final List<int> songIds;

  PlaylistModel({
    required this.id,
    required this.name,
    this.description,
    DateTime? createdAt,
    this.songIds = const [],
  }) : createdAt = createdAt ?? DateTime.now();

  int get songCount => songIds.length;

  PlaylistModel copyWith({
    String? id,
    String? name,
    String? description,
    DateTime? createdAt,
    List<int>? songIds,
  }) {
    return PlaylistModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      songIds: songIds ?? this.songIds,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'createdAt': createdAt.toIso8601String(),
        'songIds': songIds,
      };

  factory PlaylistModel.fromJson(Map<String, dynamic> json) => PlaylistModel(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        songIds: (json['songIds'] as List).cast<int>(),
      );
}
