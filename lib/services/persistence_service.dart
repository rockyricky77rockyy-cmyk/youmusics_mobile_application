import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/song_model.dart';

class PersistenceService {
  static const String _recentSearchesKey = 'recent_searches';
  static const String _settingsKey = 'app_settings';
  static const String _recentlyPlayedKey = 'recently_played';

  Future<SharedPreferences> _prefs = SharedPreferences.getInstance();

  // --- Recent Searches ---

  Future<List<String>> getRecentSearches() async {
    final prefs = await _prefs;
    return prefs.getStringList(_recentSearchesKey) ?? [];
  }

  Future<void> addRecentSearch(String query) async {
    final prefs = await _prefs;
    List<String> searches = await getRecentSearches();
    searches.remove(query);
    searches.insert(0, query);
    if (searches.length > 10) {
      searches = searches.sublist(0, 10);
    }
    await prefs.setStringList(_recentSearchesKey, searches);
  }

  Future<void> removeRecentSearch(String query) async {
    final prefs = await _prefs;
    List<String> searches = await getRecentSearches();
    searches.remove(query);
    await prefs.setStringList(_recentSearchesKey, searches);
  }

  Future<void> clearRecentSearches() async {
    final prefs = await _prefs;
    await prefs.remove(_recentSearchesKey);
  }

  // --- Recently Played ---

  Future<List<SongModel>> getRecentlyPlayed() async {
    final prefs = await _prefs;
    final jsonStringList = prefs.getStringList(_recentlyPlayedKey) ?? [];
    return jsonStringList
        .map((s) => SongModel.fromJson(jsonDecode(s) as Map<String, dynamic>))
        .toList();
  }

  Future<void> addRecentlyPlayed(SongModel song) async {
    final prefs = await _prefs;
    List<SongModel> songs = await getRecentlyPlayed();
    songs.removeWhere((s) => s.id == song.id);
    songs.insert(0, song);
    if (songs.length > 20) {
      songs = songs.sublist(0, 20);
    }
    final jsonStringList = songs.map((s) => jsonEncode(s.toJson())).toList();
    await prefs.setStringList(_recentlyPlayedKey, jsonStringList);
  }

  Future<void> clearRecentlyPlayed() async {
    final prefs = await _prefs;
    await prefs.remove(_recentlyPlayedKey);
  }

  // --- App Settings ---

  Future<Map<String, dynamic>> getSettings() async {
    final prefs = await _prefs;
    final settingsString = prefs.getString(_settingsKey);
    if (settingsString != null) {
      return jsonDecode(settingsString) as Map<String, dynamic>;
    }
    return {
      'audioQuality': '320kbps',
      'downloadOverMobile': false,
      'theme': 'dark',
    };
  }

  Future<void> saveSettings(Map<String, dynamic> settings) async {
    final prefs = await _prefs;
    await prefs.setString(_settingsKey, jsonEncode(settings));
  }

  // --- Design Preferences ---

  Future<String> getLockScreenDesign() async {
    final prefs = await _prefs;
    return prefs.getString('lock_screen_design') ?? 'Classic';
  }

  Future<void> setLockScreenDesign(String design) async {
    final prefs = await _prefs;
    await prefs.setString('lock_screen_design', design);
  }

  Future<String> getNotificationBarDesign() async {
    final prefs = await _prefs;
    return prefs.getString('notification_bar_design') ?? 'Default';
  }

  Future<void> setNotificationBarDesign(String design) async {
    final prefs = await _prefs;
    await prefs.setString('notification_bar_design', design);
  }
}
