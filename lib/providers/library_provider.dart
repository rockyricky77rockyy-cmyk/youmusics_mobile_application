import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:youmusics/models/media_items.dart';

// --- KEY FOR PERSISTENCE ---
const kLikedSongsKey = 'liked_songs_data';

// --- PROVIDER ---
final likedSongsProvider =
    StateNotifierProvider<LikedSongsNotifier, List<JioSaavnItem>>((ref) {
      return LikedSongsNotifier();
    });

const kUserPlaylistsKey = 'user_playlists_data';

final userPlaylistsProvider =
    StateNotifierProvider<UserPlaylistsNotifier, List<CustomPlaylist>>((ref) {
      return UserPlaylistsNotifier();
    });

class LikedSongsNotifier extends StateNotifier<List<JioSaavnItem>> {
  LikedSongsNotifier() : super([]) {
    _loadLikedSongs();
  }

  Future<void> _loadLikedSongs() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString(kLikedSongsKey);

    if (jsonString != null) {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      final List<JioSaavnItem> loadedSongs = jsonList
          .map((json) => JioSaavnItem.fromJson(json))
          .toList();
      state = loadedSongs;
    }
  }

  Future<void> _saveLikedSongs() async {
    final prefs = await SharedPreferences.getInstance();
    final String jsonString = jsonEncode(state.map((e) => e.toJson()).toList());
    await prefs.setString(kLikedSongsKey, jsonString);
  }

  void toggleLike(JioSaavnItem item) {
    if (isLiked(item)) {
      state = state.where((i) => i.id != item.id).toList();
    } else {
      // Add to beginning of list
      state = [item, ...state];
    }
    _saveLikedSongs();
  }

  bool isLiked(JioSaavnItem item) {
    return state.any((i) => i.id == item.id);
  }
}

class UserPlaylistsNotifier extends StateNotifier<List<CustomPlaylist>> {
  UserPlaylistsNotifier() : super([]) {
    _loadPlaylists();
  }

  Future<void> _loadPlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString(kUserPlaylistsKey);

    if (jsonString != null) {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      final List<CustomPlaylist> loadedPlaylists = jsonList
          .map((json) => CustomPlaylist.fromJson(json))
          .toList();
      state = loadedPlaylists;
    }
  }

  Future<void> _savePlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    final String jsonString = jsonEncode(state.map((e) => e.toJson()).toList());
    await prefs.setString(kUserPlaylistsKey, jsonString);
  }

  void createPlaylist(String name) {
    final newPlaylist = CustomPlaylist(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      createdAt: DateTime.now(),
    );
    state = [newPlaylist, ...state];
    _savePlaylists();
  }

  void deletePlaylist(String id) {
    state = state.where((p) => p.id != id).toList();
    _savePlaylists();
  }

  void renamePlaylist(String id, String newName) {
    state = state.map((p) {
      if (p.id == id) {
        return p.copyWith(name: newName);
      }
      return p;
    }).toList();
    _savePlaylists();
  }

  void addSongToPlaylist(String playlistId, JioSaavnItem song) {
    state = state.map((playlist) {
      if (playlist.id == playlistId) {
        if (!playlist.items.any((i) => i.id == song.id)) {
          return playlist.copyWith(items: [...playlist.items, song]);
        }
      }
      return playlist;
    }).toList();
    _savePlaylists();
  }

  void removeSongFromPlaylist(String playlistId, String songId) {
    state = state.map((playlist) {
      if (playlist.id == playlistId) {
        return playlist.copyWith(
          items: playlist.items.where((i) => i.id != songId).toList(),
        );
      }
      return playlist;
    }).toList();
    _savePlaylists();
  }
}
