import 'package:flutter/foundation.dart';
import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
// import 'package:audio_session/audio_session.dart';
import 'package:youmusics/models/media_items.dart';
import 'package:youmusics/repositories/music_repository.dart';

// 1. UPDATED AUDIO HANDLER

class StreamFlowAudioHandler extends BaseAudioHandler {
  late final AudioPlayer _audioPlayer;
  final _playlist = ConcatenatingAudioSource(children: []);
  final MusicRepository _musicRepository = MusicRepository();

  AudioPlayer get player => _audioPlayer;

  StreamFlowAudioHandler() {
    _audioPlayer = AudioPlayer();
    _init();
  }

  Future<void> _init() async {
    // Legacy: AudioSession was not explicitly configured.
    // final session = await AudioSession.instance;
    // await session.configure(const AudioSessionConfiguration.music());

    await _audioPlayer.setAudioSource(_playlist);
    _notifyAudioHandlerAboutPlaybackEvents();
    _listenForDurationChanges();
    _listenForCurrentSongIndexChanges();
    _listenForSequenceStateChanges();
  }

  // Track which indices are currently being resolved to prevent duplicates
  final Set<int> _resolvingIndices = {};

  // Helper to resolve URLs lazily to prevent API flooding
  Future<void> _resolveSongAt(int index) async {
    if (index < 0 || index >= _playlist.length) return;

    // Prevent duplicate resolutions for the same index
    if (_resolvingIndices.contains(index)) return;

    final source = _playlist.children[index];
    if (source is UriAudioSource) {
      final mediaItem = source.tag as MediaItem;
      // If URL is just a placeholder or missing
      if (source.uri.toString().startsWith('https://placeholder.com') ||
          source.uri.toString().isEmpty) {
        _resolvingIndices.add(index); // LOCK

        try {
          if (kDebugMode) {
            print(
              '[AudioHandler] Lazy Resolving: ${mediaItem.title} (Index: $index)',
            );
          }

          final url = await _musicRepository.getAudioUrl(mediaItem.id);

          if (url != null && url.isNotEmpty) {
            final newSource = AudioSource.uri(Uri.parse(url), tag: mediaItem);

            // Double check index validity before modification
            if (index < _playlist.length) {
              await _playlist.removeAt(index);
              await _playlist.insert(index, newSource);
            }
          } else {
            if (kDebugMode) {
              print(
                '[AudioHandler] Failed to resolve URL for: ${mediaItem.title}. Leaving placeholder.',
              );
            }
            // Optionally: We could remove the item if it's unplayable, but that might shift indices.
            // For now, next/skip will handle errors if the player tries to play it.
          }
        } catch (e) {
          debugPrint('[AudioHandler] Error resolving song at $index: $e');
        } finally {
          _resolvingIndices.remove(index); // UNLOCK
        }
      }
    }
  }

  // --- Event Subscription Methods ---

  void _notifyAudioHandlerAboutPlaybackEvents() {
    _audioPlayer.playbackEventStream.listen((PlaybackEvent event) {
      final playing = _audioPlayer.playing;
      playbackState.add(
        playbackState.value.copyWith(
          controls: [
            MediaControl.skipToPrevious,
            if (playing) MediaControl.pause else MediaControl.play,
            MediaControl.skipToNext,
          ],
          systemActions: {MediaAction.seek},
          androidCompactActionIndices: const [0, 1, 2],
          processingState: const {
            ProcessingState.idle: AudioProcessingState.idle,
            ProcessingState.loading: AudioProcessingState.loading,
            ProcessingState.buffering: AudioProcessingState.buffering,
            ProcessingState.ready: AudioProcessingState.ready,
            ProcessingState.completed: AudioProcessingState.completed,
          }[_audioPlayer.processingState]!,
          repeatMode: const {
            LoopMode.off: AudioServiceRepeatMode.none,
            LoopMode.one: AudioServiceRepeatMode.one,
            LoopMode.all: AudioServiceRepeatMode.all,
          }[_audioPlayer.loopMode]!,
          shuffleMode: (_audioPlayer.shuffleModeEnabled)
              ? AudioServiceShuffleMode.all
              : AudioServiceShuffleMode.none,
          playing: playing,
          updatePosition: _audioPlayer.position,
          bufferedPosition: _audioPlayer.bufferedPosition,
          speed: _audioPlayer.speed,
          queueIndex: event.currentIndex,
        ),
      );
    });
  }

  void _listenForDurationChanges() {
    _audioPlayer.durationStream.listen((duration) {
      final index = _audioPlayer.currentIndex;
      final newQueue = queue.value;
      if (index == null || newQueue.isEmpty || index >= newQueue.length) return;
      final oldMediaItem = newQueue[index];
      final newMediaItem = oldMediaItem.copyWith(duration: duration);
      newQueue[index] = newMediaItem;
      queue.add(newQueue);
      mediaItem.add(newMediaItem);
    });
  }

  void _listenForCurrentSongIndexChanges() {
    _audioPlayer.currentIndexStream.listen((index) async {
      final playlist = queue.value;
      if (index == null || playlist.isEmpty || index >= playlist.length) return;

      mediaItem.add(playlist[index]);

      // --- LAZY RESOLUTION ---
      // Resolve the current song if it's not ready
      await _resolveSongAt(index);

      // Pre-fetch the NEXT 2 songs too for seamless transition and "gapless" feel
      if (index + 1 < playlist.length) {
        _resolveSongAt(index + 1);
      }
      if (index + 2 < playlist.length) {
        _resolveSongAt(index + 2);
      }
    });
  }

  void _listenForSequenceStateChanges() {
    _audioPlayer.sequenceStateStream.listen((sequenceState) {
      final sequence = sequenceState?.effectiveSequence;
      if (sequence == null || sequence.isEmpty) return;
      final newQueue = sequence.map((source) => source.tag as MediaItem);
      queue.add(newQueue.toList());
    });
  }

  // --- PUBLIC METHODS (Audio Playback Control) ---

  /// Plays a list of songs, starting at a specific index.
  Future<void> playSongQueue(
    List<JioSaavnItem> songs,
    int initialIndex, {
    String? sourceId,
  }) async {
    final List<AudioSource> audioSources = [];

    // --- LAZY LOADING START ---
    // Instead of fetching all at once, we add them with placeholders
    // and let the currentIndexStream listener resolve them one-by-one.
    for (int i = 0; i < songs.length; i++) {
      final song = songs[i];
      final mItem = _mapJioSaavnItemToMediaItem(song, sourceId: sourceId);

      String? url = song.mediaUrl;

      // Only fetch the URL synchronously for the INITIAL song
      // to ensure playback starts immediately.
      if (i == initialIndex && (url == null || url.isEmpty)) {
        url = await _musicRepository.getAudioUrl(song.id);
      }

      // Use a placeholder URL if we don't have one yet.
      // The listener will replace this when reached.
      audioSources.add(
        AudioSource.uri(
          Uri.parse(url ?? 'https://placeholder.com/${song.id}'),
          tag: mItem,
        ),
      );
    }
    // --- LAZY LOADING END ---

    if (audioSources.isEmpty) {
      print("No playable songs in the queue.");
      return;
    }

    await _playlist.clear();
    await _playlist.addAll(audioSources);

    await _audioPlayer.setAudioSource(
      _playlist,
      initialIndex: initialIndex,
      initialPosition: Duration.zero,
    );
    await _audioPlayer.play();
  }

  /// Plays a single song and auto-populates the queue with related items.
  Future<void> playSong(JioSaavnItem song) async {
    // 1. Play the selected song immediately
    await playSongQueue([song], 0);

    // 2. Asynchronously fetch related songs (e.g. from the same album)
    // We do this AFTER playback starts to keep the UI snappy.
    _musicRepository.fetchRelatedSongs(song).then((relatedSongs) {
      if (relatedSongs.isNotEmpty) {
        // Filter out the song we just started playing to avoid duplicates
        final songsToAdd = relatedSongs.where((s) => s.id != song.id).toList();

        if (songsToAdd.isNotEmpty) {
          if (kDebugMode) {
            print(
              '[AudioHandler] Auto-populating queue with ${songsToAdd.length} related songs.',
            );
          }
          addSongsToQueue(songsToAdd);
        }
      }
    });
  }

  /// Adds a list of songs to the end of the current queue.
  Future<void> addSongsToQueue(List<JioSaavnItem> songs) async {
    final List<AudioSource> audioSources = [];

    for (var song in songs) {
      final mItem = _mapJioSaavnItemToMediaItem(song);
      // Add as lazy source (placeholder)
      audioSources.add(
        AudioSource.uri(
          Uri.parse('https://placeholder.com/${song.id}'),
          tag: mItem,
        ),
      );
    }

    if (audioSources.isNotEmpty) {
      await _playlist.addAll(audioSources);
      // Notify listeners (AudioHandler internals handle this via sequenceStateStream, but explicit is good)
    }
  }

  Stream<Duration> get positionStream => _audioPlayer.positionStream;

  @override
  Future<void> play() => _audioPlayer.play();
  @override
  Future<void> pause() => _audioPlayer.pause();
  @override
  Future<void> seek(Duration position) => _audioPlayer.seek(position);
  @override
  Future<void> skipToNext() => _audioPlayer.seekToNext();
  @override
  Future<void> skipToPrevious() => _audioPlayer.seekToPrevious();

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index >= 0 && index < queue.value.length) {
      await _audioPlayer.seek(Duration.zero, index: index);
      // Ensure we start playing if paused
      if (!_audioPlayer.playing) {
        await _audioPlayer.play();
      }
    }
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    await _audioPlayer.setLoopMode(
      repeatMode == AudioServiceRepeatMode.one ? LoopMode.one : LoopMode.all,
    );
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    await _audioPlayer.setShuffleModeEnabled(
      shuffleMode == AudioServiceShuffleMode.all,
    );
    if (shuffleMode == AudioServiceShuffleMode.all) {
      await _audioPlayer.shuffle();
    }
  }

  @override
  Future<void> stop() async {
    await _audioPlayer.stop();
    await super.stop();
  }

  Future<void> dispose() async {
    await _audioPlayer.dispose();
    await super.stop();
  }

  /// Helper to convert our custom model to the one required by the audio service.
  MediaItem _mapJioSaavnItemToMediaItem(JioSaavnItem item, {String? sourceId}) {
    return MediaItem(
      id: item.id,
      title: item.title,
      artist: item.subtitle, // Using subtitle for artist field
      artUri: Uri.parse(item.imageUrl),
      duration: Duration(
        seconds: item.duration ?? 0,
      ), // Using PlayCount as fallback if needed, but safeInt(item.duration) is better. Using 0 to avoid errors.
      extras: {
        'source_id': sourceId,
        'year': item.year,
        'type': item.type,
        'album_id': item.albumId, // Persist album ID for potential usage
        'artist_id': item.artistId, // Persist artist ID for radio generation
      },
    );
  }
}
