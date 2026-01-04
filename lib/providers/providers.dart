import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youmusics/models/media_items.dart';
import 'package:youmusics/repositories/music_repository.dart';
import 'package:youmusics/services/audio_handler.dart';

export 'recent_search_provider.dart'; // Export access to recent searches
export 'library_provider.dart';

// --- CORE SERVICES ---

final musicRepositoryProvider = Provider<MusicRepository>((ref) {
  // Pass the ref to the repository so it can read other providers if needed.
  return MusicRepository(ref);
});

// This provider is a placeholder and should be initialized in main.dart
final audioHandlerProvider = Provider<StreamFlowAudioHandler>((ref) {
  throw UnimplementedError('Audio handler must be initialized in main()');
});

// --- UNIFIED DATA PROVIDERS ---

final podcastsProvider = FutureProvider.autoDispose<List<JioSaavnItem>>((
  ref,
) async {
  final repository = ref.watch(musicRepositoryProvider);
  return await repository.fetchPodcasts();
});

final radioStationsProvider = FutureProvider.autoDispose<List<JioSaavnItem>>((
  ref,
) async {
  final repository = ref.watch(musicRepositoryProvider);
  return await repository.fetchRadioStations();
});

final artistsProvider = FutureProvider.autoDispose<List<JioSaavnItem>>((
  ref,
) async {
  final repository = ref.watch(musicRepositoryProvider);
  return await repository.fetchArtists();
});

final teluguPopProvider = FutureProvider.autoDispose<List<JioSaavnItem>>((
  ref,
) async {
  final repository = ref.watch(musicRepositoryProvider);
  return await repository.fetchTeluguPop();
});

// --- HOME DATA PROVIDER ---

final homeDataProvider = FutureProvider.autoDispose<List<HomeSection>>((
  ref,
) async {
  final repository = ref.watch(musicRepositoryProvider);
  return await repository.fetchHomeData();
});

// --- SEARCH PROVIDERS ---

final searchQueryProvider = StateProvider<String>((ref) => '');

final searchResultsProvider = FutureProvider.autoDispose
    .family<List<JioSaavnItem>, String>((ref, query) async {
      if (query.isEmpty) return [];
      final repository = ref.watch(musicRepositoryProvider);
      return await repository.search(query);
    });

// --- PLAYBACK STATE PROVIDERS ---

/// The currently active song item in the UI.
final currentSongProvider = StateProvider<JioSaavnItem?>((ref) => null);

/// The state of the audio player (playing, paused, etc.).
final playbackStateProvider = StreamProvider.autoDispose<PlaybackState>((ref) {
  final audioHandler = ref.watch(audioHandlerProvider);
  return audioHandler.playbackState;
});

/// A simple boolean provider to know if the player is currently playing.
final isPlayingProvider = Provider.autoDispose<bool>((ref) {
  final playbackState = ref.watch(playbackStateProvider);
  return playbackState.maybeWhen(
    data: (state) => state.playing,
    orElse: () => false,
  );
});

/// The currently playing MediaItem from the audio service.
final mediaItemProvider = StreamProvider.autoDispose<MediaItem?>((ref) {
  final audioHandler = ref.watch(audioHandlerProvider);
  return audioHandler.mediaItem;
});

/// The current playback queue.
final queueProvider = StreamProvider.autoDispose<List<MediaItem>>((ref) {
  final audioHandler = ref.watch(audioHandlerProvider);
  return audioHandler.queue;
});

// --- LIBRARY PROVIDER ---

/// Provider for user's library (playlists, albums, artists, etc.)
final libraryProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((
  ref,
) async {
  // For now, return an empty list. This should be replaced with actual library data
  // from local storage or a backend service in the future.
  return [];
});
