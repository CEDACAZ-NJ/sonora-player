class UserPlaylist {
  const UserPlaylist({
    required this.id,
    required this.name,
    required this.trackIds,
  });

  final String id;
  final String name;
  final List<int> trackIds;

  UserPlaylist copyWith({
    String? name,
    List<int>? trackIds,
  }) {
    return UserPlaylist(
      id: id,
      name: name ?? this.name,
      trackIds: trackIds ?? this.trackIds,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'trackIds': trackIds,
      };

  factory UserPlaylist.fromJson(Map<String, dynamic> json) {
    final rawIds = (json['trackIds'] as List<dynamic>? ?? const []);
    return UserPlaylist(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Lista sin nombre',
      trackIds: rawIds.whereType<num>().map((e) => e.toInt()).toList(),
    );
  }
}
