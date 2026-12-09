import 'dart:convert';

class MediaItem {
  final String path;
  final String name;
  final String parentFolder;
  final int sizeBytes;
  final int durationMs;
  final int lastPositionMs;
  final bool isFavorite;
  final DateTime lastPlayed;

  const MediaItem({
    required this.path,
    required this.name,
    required this.parentFolder,
    this.sizeBytes = 0,
    this.durationMs = 0,
    this.lastPositionMs = 0,
    this.isFavorite = false,
    required this.lastPlayed,
  });

  MediaItem copyWith({
    String? path,
    String? name,
    String? parentFolder,
    int? sizeBytes,
    int? durationMs,
    int? lastPositionMs,
    bool? isFavorite,
    DateTime? lastPlayed,
  }) {
    return MediaItem(
      path: path ?? this.path,
      name: name ?? this.name,
      parentFolder: parentFolder ?? this.parentFolder,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      durationMs: durationMs ?? this.durationMs,
      lastPositionMs: lastPositionMs ?? this.lastPositionMs,
      isFavorite: isFavorite ?? this.isFavorite,
      lastPlayed: lastPlayed ?? this.lastPlayed,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'path': path,
      'name': name,
      'parentFolder': parentFolder,
      'sizeBytes': sizeBytes,
      'durationMs': durationMs,
      'lastPositionMs': lastPositionMs,
      'isFavorite': isFavorite,
      'lastPlayed': lastPlayed.millisecondsSinceEpoch,
    };
  }

  factory MediaItem.fromMap(Map<String, dynamic> map) {
    int parseInt(Object? raw) {
      if (raw is num) return raw.toInt();
      if (raw is String) return int.tryParse(raw) ?? 0;
      return 0;
    }

    final rawFav = map['isFavorite'];
    return MediaItem(
      path: map['path']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      parentFolder: map['parentFolder']?.toString() ?? '',
      sizeBytes: parseInt(map['sizeBytes']),
      durationMs: parseInt(map['durationMs']),
      lastPositionMs: parseInt(map['lastPositionMs']),
      isFavorite: rawFav == true || rawFav == 1,
      lastPlayed: DateTime.fromMillisecondsSinceEpoch(
        parseInt(map['lastPlayed']),
      ),
    );
  }

  String toJson() => json.encode(toMap());

  factory MediaItem.fromJson(String source) {
    final decoded = json.decode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid MediaItem JSON object');
    }
    return MediaItem.fromMap(decoded);
  }
}
