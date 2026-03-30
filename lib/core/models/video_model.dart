class VideoModel {
  final String path;
  final String title;
  final String groupName;
  final int? season;
  final int? episode;
  final int duration; 
  final int progress; 
  final int sizeBytes;
  final DateTime? lastWatched;

  VideoModel({
    required this.path,
    required this.title,
    required this.groupName,
    this.season,
    this.episode,
    this.duration = 0,
    this.progress = 0,
    required this.sizeBytes,
    this.lastWatched,
  });

  VideoModel copyWith({
    String? path,
    String? title,
    String? groupName,
    int? season,
    int? episode,
    int? duration,
    int? progress,
    int? sizeBytes,
    DateTime? lastWatched,
  }) {
    return VideoModel(
      path: path ?? this.path,
      title: title ?? this.title,
      groupName: groupName ?? this.groupName,
      season: season ?? this.season,
      episode: episode ?? this.episode,
      duration: duration ?? this.duration,
      progress: progress ?? this.progress,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      lastWatched: lastWatched ?? this.lastWatched,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'title': title,
      'groupName': groupName,
      'season': season,
      'episode': episode,
      'duration': duration,
      'progress': progress,
      'sizeBytes': sizeBytes,
      'lastWatched': lastWatched?.millisecondsSinceEpoch,
    };
  }

  factory VideoModel.fromJson(Map<dynamic, dynamic> json) {
    return VideoModel(
      path: json['path'] as String,
      title: json['title'] as String,
      groupName: json['groupName'] as String,
      season: json['season'] as int?,
      episode: json['episode'] as int?,
      duration: json['duration'] as int? ?? 0,
      progress: json['progress'] as int? ?? 0,
      sizeBytes: json['sizeBytes'] as int? ?? 0,
      lastWatched: json['lastWatched'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(json['lastWatched'] as int)
          : null,
    );
  }
}

