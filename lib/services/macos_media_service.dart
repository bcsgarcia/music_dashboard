import 'dart:async';
import 'package:flutter/services.dart';
import 'media_service.dart';

class MacOSMediaService implements MediaService {
  static const EventChannel _eventChannel = EventChannel(
    'com.example.media_dashboard/media_events',
  );
  static const MethodChannel _methodChannel = MethodChannel(
    'com.example.media_dashboard/media_methods',
  );
  final StreamController<MediaInfo> _controller =
      StreamController<MediaInfo>.broadcast();

  MacOSMediaService() {
    _eventChannel.receiveBroadcastStream().listen(
      (event) {
        print('DART DEBUG: Received event: $event');
        if (event is Map) {
          try {
            final info = MediaInfo.fromJson(Map<String, dynamic>.from(event));
            _controller.add(info);
          } catch (e) {
            print('Error parsing media info: $e');
          }
        }
      },
      onError: (error) {
        print('Media stream error: $error');
      },
    );
  }

  @override
  Stream<MediaInfo> get mediaStream => _controller.stream;

  @override
  Future<void> refresh() async {
    try {
      await _methodChannel.invokeMethod('refresh');
    } catch (e) {
      print('Error refreshing media: $e');
    }
  }

  @override
  void dispose() {
    _controller.close();
  }
}
