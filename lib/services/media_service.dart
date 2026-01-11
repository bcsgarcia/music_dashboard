class MediaInfo {
  final String title;
  final String artist;
  final String? album;
  final List<int>? artwork;
  final String? artworkUrl;
  final Map<String, dynamic>? rawData;

  MediaInfo({
    required this.title,
    required this.artist,
    this.album,
    this.artwork,
    this.artworkUrl,
    this.rawData,
  });

  factory MediaInfo.fromJson(Map<String, dynamic> json) {
    // Debug print
    print('DEBUG: MediaInfo.fromJson received keys: ${json.keys.toList()}');
    print('DEBUG: MediaInfo.fromJson title value: "${json['title']}"');

    return MediaInfo(
      title: json['title'] ?? 'Unknown Title',
      artist: json['artist'] ?? 'Unknown Artist',
      album: json['album'],
      artwork: json['artwork'] != null ? List<int>.from(json['artwork']) : null,
      artworkUrl: json['artwork_url'],
      rawData: json,
    );
  }

  @override
  String toString() => '$title by $artist';
}

abstract class MediaService {
  Stream<MediaInfo> get mediaStream;
  Future<void> refresh();
  void dispose();
}
