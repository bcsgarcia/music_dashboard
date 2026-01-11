import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'services/media_service.dart';
import 'services/macos_media_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Media Dashboard',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const MediaPage(),
    );
  }
}

class MediaPage extends StatefulWidget {
  const MediaPage({super.key});

  @override
  State<MediaPage> createState() => _MediaPageState();
}

class _MediaPageState extends State<MediaPage> {
  late final MediaService _mediaService;
  MediaInfo? _currentInfo;

  @override
  void initState() {
    super.initState();
    if (Platform.isMacOS) {
      _mediaService = MacOSMediaService();
    } else {
      // Placeholder for other platforms
      // For now, just a dummy service or throw unimplemented
      print('Platform not supported yet');
      _mediaService = MacOSMediaService(); // Fallback/Fail
    }

    _mediaService.mediaStream.listen((info) {
      setState(() {
        _currentInfo = info;
      });
    });
  }

  @override
  void dispose() {
    _mediaService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.deepPurple.shade900, Colors.black],
          ),
        ),
        child: Center(
          child:
              () {
                if (_currentInfo != null) {
                  print(
                    'DEBUG: UI building with title: "${_currentInfo!.title}"',
                  );
                } else {
                  print('DEBUG: UI building with null info');
                }
                return _currentInfo == null;
              }()
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Waiting for media...\n\nPlease PLAY/PAUSE or CHANGE TRACK\nto see data.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () {
                        _mediaService.refresh();
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Force Refresh'),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_currentInfo!.artwork != null ||
                        _currentInfo!.artworkUrl != null)
                      Container(
                        width: 300,
                        height: 300,
                        margin: const EdgeInsets.only(bottom: 32),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.5),
                              blurRadius: 20,
                              spreadRadius: 5,
                            ),
                          ],
                          image: DecorationImage(
                            image: _currentInfo!.artwork != null
                                ? MemoryImage(
                                    Uint8List.fromList(_currentInfo!.artwork!),
                                  )
                                : NetworkImage(_currentInfo!.artworkUrl!)
                                      as ImageProvider,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    Text(
                      _currentInfo!.title,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _currentInfo!.artist,
                      style: TextStyle(
                        fontSize: 24,
                        color: Colors.white.withOpacity(0.7),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (_currentInfo!.album != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _currentInfo!.album!,
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.white.withOpacity(0.5),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    if (_currentInfo!.rawData != null &&
                        _currentInfo!.rawData!['raw_response'] != null) ...[
                      const SizedBox(height: 20),
                      Text(
                        'RAW: ${_currentInfo!.rawData!['raw_response']}',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.white.withOpacity(0.3),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
