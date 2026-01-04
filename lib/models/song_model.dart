import 'dart:convert';
import 'package:audio_service/audio_service.dart';

class SongModel {
  final String id;
  final String title;
  final String? artist;
  final String? image;
  final Duration? duration;
  final String? mediaUrl;

  SongModel({
    required this.id,
    required this.title,
    this.artist,
    this.image,
    this.duration,
    this.mediaUrl,
  });

  factory SongModel.fromJson(Map<String, dynamic> json) {
    if (json['id'] == null || json['title'] == null) {
      throw ArgumentError("Essential fields ('id', 'title') are missing.");
    }

    Duration? parsedDuration;
    if (json['duration'] is String) {
      final parts = (json['duration'] as String)
          .split(':')
          .map(int.tryParse)
          .toList();
      if (parts.length >= 2 && parts[0] != null && parts[1] != null) {
        parsedDuration = Duration(
          hours: parts.length == 3 ? parts[0]! : 0,
          minutes: parts.length == 3 ? parts[1]! : parts[0]!,
          seconds: parts.length == 3 ? parts[2]! : parts[1]!,
        );
      }
    } else if (json['duration'] is int) {
      parsedDuration = Duration(seconds: json['duration']);
    }

    return SongModel(
      id: json['id'] as String,
      title: json['title'] as String,
      artist: json['subtitle'] as String?,
      image: json['image'] as String?,
      duration: parsedDuration,
      mediaUrl: json['media_url'] as String?,
    );
  }

  factory SongModel.fromMediaItem(MediaItem mediaItem) {
    return SongModel(
      id: mediaItem.id,
      title: mediaItem.title,
      artist: mediaItem.artist,
      image: mediaItem.artUri?.toString(),
      duration: mediaItem.duration,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle': artist,
      'image': image,
      'duration': duration?.inSeconds,
      'media_url': mediaUrl,
    };
  }

  String get highResImage {
    final currentImage = image;
    if (currentImage != null && currentImage.contains('150x150')) {
      return currentImage.replaceAll('150x150', '500x500');
    }
    return currentImage ?? '';
  }

  SongModel copyWith({
    String? id,
    String? title,
    String? artist,
    String? image,
    Duration? duration,
    String? mediaUrl,
  }) {
    return SongModel(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      image: image ?? this.image,
      duration: duration ?? this.duration,
      mediaUrl: mediaUrl ?? this.mediaUrl,
    );
  }

  @override
  String toString() {
    return 'SongModel(id: $id, title: $title, artist: $artist)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SongModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
