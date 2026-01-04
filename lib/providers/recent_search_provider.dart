import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:youmusics/models/media_items.dart';

// Provider to access SharedPreferences instance
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences not initialized');
});

// StateNotifier to manage the list of recent searches
class RecentSearchNotifier extends StateNotifier<List<JioSaavnItem>> {
  final SharedPreferences prefs;
  static const _key = 'recent_searches';

  RecentSearchNotifier(this.prefs) : super([]) {
    _loadRecents();
  }

  void _loadRecents() {
    final jsonString = prefs.getString(_key);
    if (jsonString != null) {
      try {
        final List<dynamic> decoded = jsonDecode(jsonString);
        state = decoded
            .map((e) => JioSaavnItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (e) {
        state = [];
      }
    }
  }

  Future<void> addRecent(JioSaavnItem item) async {
    final newItemId = item.id.trim();

    // Remove if already exists to avoid duplicates
    // Using explicit loop/where for clarity and safety
    final currentList = state.where((e) => e.id.trim() != newItemId).toList();

    // Add to beginning
    currentList.insert(0, item);

    // Limit to 10 items
    if (currentList.length > 10) {
      currentList.removeLast();
    }

    // Force a new reference to update UI
    state = [...currentList];
    await _saveRecents();
  }

  Future<void> removeRecent(String id) async {
    state = state.where((item) => item.id != id).toList();
    await _saveRecents();
  }

  Future<void> clearAll() async {
    state = [];
    await prefs.remove(_key);
  }

  Future<void> _saveRecents() async {
    final jsonString = jsonEncode(state.map((e) => e.toJson()).toList());
    await prefs.setString(_key, jsonString);
  }
}

final recentSearchProvider =
    StateNotifierProvider<RecentSearchNotifier, List<JioSaavnItem>>((ref) {
      final prefs = ref.watch(sharedPreferencesProvider);
      return RecentSearchNotifier(prefs);
    });
