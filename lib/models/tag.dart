class Tag {
  final int? id;
  final String name;
  final int color;

  Tag({
    this.id,
    required this.name,
    this.color = 0xFF007AFF, // Default iOS blue color
  });

  // Convert Tag to Map
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'color': color,
      };

  // Create Tag from Map
  factory Tag.fromJson(Map<String, dynamic> json) => Tag(
        id: json['id'],
        name: json['name'],
        color: json['color'] ?? 0xFF007AFF,
      );

  // Create a copy of the Tag with updated values
  Tag copy({
    int? id,
    String? name,
    int? color,
  }) =>
      Tag(
        id: id ?? this.id,
        name: name ?? this.name,
        color: color ?? this.color,
      );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Tag && other.name == name;
  }

  @override
  int get hashCode => name.hashCode;
}