import 'dart:convert';
import 'package:flutter/foundation.dart';

// 1. ROBUST PARSING HELPERS

/// Safely parses a dynamic value into an integer.
/// Handles int, double, and String representations of numbers without crashing.
int? safeInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is double) return value.round();
  if (value is String) {
    if (value.isEmpty) return null;
    return int.tryParse(value); // Returns null on failure
  }
  return null;
}

/// Safely returns a non-null string from a dynamic value.
/// Also ensures image URLs use HTTPS for security.
String safeString(dynamic value, {String fallback = ''}) {
  if (value == null || value.toString().isEmpty) {
    return fallback;
  }
  final stringValue = value.toString();
  if (stringValue.startsWith('http:')) {
    return stringValue.replaceFirst('http:', 'https:');
  }
  return stringValue;
}

/// A more defensive way to get a map from a dynamic value.
/// Handles cases where `more_info` might be a JSON-encoded string.
Map<String, dynamic> _getMoreInfo(dynamic moreInfo) {
  if (moreInfo is Map<String, dynamic>) {
    return moreInfo;
  }
  if (moreInfo is String && moreInfo.isNotEmpty) {
    try {
      return jsonDecode(moreInfo) as Map<String, dynamic>;
    } catch (e) {
      debugPrint("Could not decode 'more_info' string: $e");
    }
  }
  return {};
}

// 2. THE SINGLE, UNIFIED MODEL FOR ALL FETCHED ITEMS

class JioSaavnItem {
  final String id;
  final String title;
  final String subtitle;
  final String imageUrl;
  final String type;
  final String? mediaUrl; // Decrypted URL, only available for songs
  final int? year;
  final int? playCount;
  final int? duration; // Duration in seconds
  final String? albumId; // NEW: To fetch related songs
  final String? artistId; // NEW: To fetch artist radio
  final String? permaUrl; // NEW: For web scraping fallback if needed

  JioSaavnItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.type,
    this.mediaUrl,
    this.year,
    this.playCount,
    this.duration,
    this.albumId,
    this.artistId,
    this.permaUrl,
  });

  JioSaavnItem copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? imageUrl,
    String? type,
    String? mediaUrl,
    int? year,
    int? playCount,
    int? duration,
    String? albumId,
    String? artistId,
    String? permaUrl,
  }) {
    return JioSaavnItem(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      imageUrl: imageUrl ?? this.imageUrl,
      type: type ?? this.type,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      year: year ?? this.year,
      playCount: playCount ?? this.playCount,
      duration: duration ?? this.duration,
      albumId: albumId ?? this.albumId,
      artistId: artistId ?? this.artistId,
      permaUrl: permaUrl ?? this.permaUrl,
    );
  }

  factory JioSaavnItem.fromJson(Map<String, dynamic> json) {
    final moreInfo = _getMoreInfo(json['more_info']);

    // Defensively find the image URL from multiple possible locations
    String imageUrl = safeString(json['image']);
    if (imageUrl.isEmpty) imageUrl = safeString(moreInfo['image']);
    if (imageUrl.isEmpty)
      imageUrl = safeString(moreInfo['logo']); // For radio stations

    // Upgrade image quality to 500x500 if possible
    if (imageUrl.contains('150x150')) {
      imageUrl = imageUrl.replaceAll('150x150', '500x500');
    } else if (imageUrl.contains('50x50')) {
      imageUrl = imageUrl.replaceAll('50x50', '500x500');
    }

    // Defensively find a subtitle
    String subtitle = safeString(json['subtitle']);
    if (subtitle.isEmpty) subtitle = safeString(json['description']);
    if (subtitle.isEmpty) {
      final artists = moreInfo['artistMap']?['artists'];
      if (artists is List && artists.isNotEmpty) {
        subtitle = safeString(artists[0]?['name'], fallback: 'Various Artists');
      } else if (moreInfo.containsKey('episode_count')) {
        subtitle = '${safeInt(moreInfo['episode_count']) ?? 0} Episodes';
      }
    }

    // Defensively find the ID
    String id = safeString(json['id']);
    if (id.isEmpty ||
        id == json['title'] ||
        !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(id)) {
      id = safeString(
        json['artistid'] ??
            json['listid'] ??
            json['albumid'] ??
            json['show_id'] ??
            json['stationid'] ??
            moreInfo['id'] ??
            moreInfo['artistid'],
      );
    }
    // If still empty, try to get it from perma_url
    if (id.isEmpty) {
      final permaUrl = safeString(json['perma_url']);
      if (permaUrl.isNotEmpty) {
        id = permaUrl.split('/').last;
      }
    }

    // Parse Duration
    int? parsedDuration;
    final durationRaw = json['duration'] ?? moreInfo['duration'];
    if (durationRaw != null) {
      parsedDuration = safeInt(durationRaw);
    }

    // Extract Album ID
    String? extractedAlbumId = safeString(json['albumid']);
    if (extractedAlbumId.isEmpty) {
      extractedAlbumId = safeString(moreInfo['album_id']);
    }
    if (extractedAlbumId.isEmpty) {
      extractedAlbumId = safeString(moreInfo['albumid']);
    }

    // Extract Artist ID
    String? extractedArtistId = safeString(json['artistid']);
    if (extractedArtistId.isEmpty) {
      extractedArtistId = safeString(moreInfo['artist_id']);
    }
    if (extractedArtistId.isEmpty) {
      extractedArtistId = safeString(moreInfo['artistid']);
    }
    // Try deep extraction from artist_map
    if (extractedArtistId.isEmpty && moreInfo.containsKey('artist_map')) {
      final artistMap = moreInfo['artist_map'];
      if (artistMap is Map &&
          artistMap['primary_artists'] is List &&
          (artistMap['primary_artists'] as List).isNotEmpty) {
        extractedArtistId = safeString(artistMap['primary_artists'][0]['id']);
      }
    }
    if (extractedArtistId.isEmpty && moreInfo.containsKey('artistMap')) {
      final artistMap = moreInfo['artistMap'];
      if (artistMap is Map &&
          artistMap['primary_artists'] is List &&
          (artistMap['primary_artists'] as List).isNotEmpty) {
        extractedArtistId = safeString(artistMap['primary_artists'][0]['id']);
      }
    }

    return JioSaavnItem(
      id: (id.isEmpty ? safeString(json['id'], fallback: '0') : id).trim(),
      title: safeString(json['title'], fallback: 'Unknown'),
      subtitle: subtitle,
      imageUrl: imageUrl,
      type: safeString(json['type'], fallback: 'unknown'),
      mediaUrl: safeString(
        json['media_url'],
      ), // The decrypted URL from your backend
      year: safeInt(json['year'] ?? moreInfo['year']),
      playCount: safeInt(json['play_count']),
      duration: parsedDuration,
      albumId: extractedAlbumId,
      artistId: extractedArtistId,
      permaUrl: safeString(json['perma_url']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'image':
          imageUrl, // Using 'image' key to match typical API response or keep simple
      'type': type,
      'media_url': mediaUrl,
      'year': year,
      'play_count': playCount,
      'duration': duration,
      'album_id': albumId,
      'artist_id': artistId,
      'perma_url': permaUrl,
    };
  }
}

// 3. HOME SECTION MODEL
class HomeSection {
  final String title;
  final List<JioSaavnItem> items;
  final String type;

  HomeSection({required this.title, required this.items, this.type = 'mixed'});
}

class CustomPlaylist {
  final String id;
  final String name;
  final List<JioSaavnItem> items;
  final DateTime? createdAt;

  CustomPlaylist({
    required this.id,
    required this.name,
    this.items = const [],
    this.createdAt,
  });

  CustomPlaylist copyWith({
    String? id,
    String? name,
    List<JioSaavnItem>? items,
    DateTime? createdAt,
  }) {
    return CustomPlaylist(
      id: id ?? this.id,
      name: name ?? this.name,
      items: items ?? this.items,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'items': items.map((i) => i.toJson()).toList(),
      'created_at': createdAt?.toIso8601String(),
    };
  }

  factory CustomPlaylist.fromJson(Map<String, dynamic> json) {
    return CustomPlaylist(
      id: safeString(json['id']),
      name: safeString(json['name']),
      items:
          (json['items'] as List?)
              ?.map((i) => JioSaavnItem.fromJson(i))
              .toList() ??
          [],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
    );
  }
}

// 4. STRING EXTENSIONS
extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return "";
    return this[0].toUpperCase() + substring(1).toLowerCase();
  }
}
