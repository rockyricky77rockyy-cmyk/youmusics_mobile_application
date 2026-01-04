import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youmusics/providers/providers.dart';
import 'package:youmusics/widgets/glass_background.dart';
import 'package:youmusics/widgets/fluid_headphone_loader.dart';

// Model for a single line of synced lyrics
class LyricLine {
  final Duration timestamp;
  final String content;

  LyricLine({required this.timestamp, required this.content});
}

// Helper to parse LRC (synced lyrics)
List<LyricLine> parseLyrics(String lyrics) {
  final List<LyricLine> parsedLines = [];
  final RegExp regex = RegExp(r'\[(\d{2}):(\d{2})\.(\d{2,3})\](.*)');

  for (final line in lyrics.split('\n')) {
    final match = regex.firstMatch(line);
    if (match != null) {
      final minutes = int.parse(match.group(1)!);
      final seconds = int.parse(match.group(2)!);
      final milliseconds = int.parse(match.group(3)!);
      final content = match.group(4)!.trim();

      parsedLines.add(
        LyricLine(
          timestamp: Duration(
            minutes: minutes,
            seconds: seconds,
            milliseconds: milliseconds * 10, // Adjust for 2 vs 3 digits
          ),
          content: content,
        ),
      );
    } else {
      // Support for simpler [mm:ss] format without ms
      final simpleRegex = RegExp(r'\[(\d{2}):(\d{2})\](.*)');
      final simpleMatch = simpleRegex.firstMatch(line);
      if (simpleMatch != null) {
        final minutes = int.parse(simpleMatch.group(1)!);
        final seconds = int.parse(simpleMatch.group(2)!);
        final content = simpleMatch.group(3)!.trim();
        parsedLines.add(
          LyricLine(
            timestamp: Duration(minutes: minutes, seconds: seconds),
            content: content,
          ),
        );
      }
    }
  }

  // If no timestamps found, return empty to indicate "not synced"
  return parsedLines;
}

final lyricsProvider = FutureProvider.autoDispose.family<String, String>((
  ref,
  songId,
) async {
  if (songId.isEmpty) {
    return 'No song selected.';
  }
  final musicRepository = ref.watch(musicRepositoryProvider);
  final lyrics = await musicRepository.getLyrics(songId);
  return lyrics ?? 'Lyrics not available for this song.';
});

class LyricsScreen extends ConsumerStatefulWidget {
  const LyricsScreen({super.key});

  @override
  ConsumerState<LyricsScreen> createState() => _LyricsScreenState();
}

class _LyricsScreenState extends ConsumerState<LyricsScreen> {
  final ScrollController _scrollController = ScrollController();

  // Auto-scroll logic
  void _scrollToCurrentLine(int index) {
    if (_scrollController.hasClients) {
      // Scroll to keep the active line near the center (approx 50px per line)
      double offset =
          (index * 40.0) - (MediaQuery.of(context).size.height / 2.5);
      if (offset < 0) offset = 0;

      _scrollController.animateTo(
        offset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentMediaItem = ref.watch(mediaItemProvider).value;
    final songId = currentMediaItem?.id ?? '';
    final bgImage = currentMediaItem?.artUri?.toString();

    // Playback position for sync
    final positionStream = ref.watch(audioHandlerProvider).positionStream;

    final lyricsAsync = ref.watch(lyricsProvider(songId));

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'Lyrics',
          style: TextStyle(
            color: Color(0xFFEBB328),
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFFEBB328),
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: GlassBackground(
        imageUrl: bgImage,
        child: Center(
          child: lyricsAsync.when(
            loading: () => const FluidHeadphoneLoader(),
            error: (err, stack) => Text(
              'Error: $err',
              style: const TextStyle(color: Colors.white),
            ),
            data: (lyrics) {
              final cleanLyrics = lyrics.replaceAll('<br>', '\n');
              final syncedLines = parseLyrics(cleanLyrics);
              final isSynced = syncedLines.isNotEmpty;

              if (isSynced) {
                // --- SYNCED LYRICS UI ---
                return StreamBuilder<Duration>(
                  stream: positionStream,
                  builder: (context, snapshot) {
                    final position = snapshot.data ?? Duration.zero;

                    // Find active line
                    int activeIndex = 0;
                    for (int i = 0; i < syncedLines.length; i++) {
                      if (position >= syncedLines[i].timestamp) {
                        activeIndex = i;
                      } else {
                        break;
                      }
                    }

                    // Trigger scroll if needed (debounce ideally, but simple here)
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _scrollToCurrentLine(activeIndex);
                    });

                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24.0,
                        vertical: kToolbarHeight + 40,
                      ),
                      itemCount: syncedLines.length,
                      itemBuilder: (context, index) {
                        final isActive = index == activeIndex;
                        final line = syncedLines[index];

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: TextStyle(
                              fontSize: isActive ? 24 : 18,
                              color: isActive
                                  ? const Color(0xFFEBB328)
                                  : Colors.white60,
                              fontWeight: isActive
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              height: 1.5,
                              shadows: isActive
                                  ? [
                                      BoxShadow(
                                        color: const Color(
                                          0xFFEBB328,
                                        ).withOpacity(0.5),
                                        blurRadius: 15,
                                        spreadRadius: 2,
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Text(
                              line.content,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              }

              // --- FALLBACK: PLAIN TEXT UI ---
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: kToolbarHeight + 20,
                ),
                child: Text(
                  cleanLyrics,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    height: 1.8,
                    color: Colors.white.withOpacity(0.9),
                    fontWeight: FontWeight.w600,
                    shadows: [
                      const Shadow(
                        color: Colors.black,
                        blurRadius: 10,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
