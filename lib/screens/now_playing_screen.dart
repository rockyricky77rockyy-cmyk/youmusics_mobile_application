import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youmusics/providers/providers.dart';
import 'package:youmusics/models/media_items.dart';
import 'package:audio_service/audio_service.dart';
import 'dart:ui';
import 'package:youmusics/screens/lyrics_screen.dart';
import 'package:youmusics/screens/queue_screen.dart';
import 'package:youmusics/widgets/wave_slider_track_shape.dart';
import 'package:youmusics/widgets/fluid_headphone_loader.dart';
import 'package:youmusics/widgets/falling_heart_overlay.dart';

class NowPlayingScreen extends ConsumerWidget {
  const NowPlayingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mediaItem = ref.watch(mediaItemProvider);
    final isPlaying = ref.watch(isPlayingProvider);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEBB328), Color(0xFFD69919)],
          ),
        ),
        child: SafeArea(
          child: mediaItem.when(
            data: (item) {
              if (item == null) {
                return const Center(child: Text("Nothing is playing."));
              }
              return _buildPlayerBody(context, ref, item, isPlaying);
            },
            loading: () => const Center(child: FluidHeadphoneLoader()),
            error: (err, stack) => Center(child: Text("Error: $err")),
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerBody(
    BuildContext context,
    WidgetRef ref,
    MediaItem item,
    bool isPlaying,
  ) {
    return Column(
      children: [
        _buildTopBar(context, item),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
            ), // Decreased from 40.0 to give more space
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildAlbumArt(context, item.artUri),
                _buildTrackInfo(
                  context,
                  item.title,
                  item.artist ?? 'Unknown Artist',
                ),
                _buildProgressBar(ref),
                _buildPlaybackControls(ref, isPlaying),
              ],
            ),
          ),
        ),
        _buildBottomActions(context, ref, item),
      ],
    );
  }

  Widget _buildTopBar(BuildContext context, MediaItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _CircleButton(
            icon: Icons.keyboard_arrow_down,
            size: 46,
            iconSize: 32,
            onTap: () => Navigator.pop(context),
          ),
          Text(
            (item.album ?? 'NOW PLAYING').toUpperCase(),
            style: const TextStyle(
              color: Color(0xFF6D5D3E),
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              fontSize: 14,
            ),
          ),
          _CircleButton(icon: Icons.more_horiz, size: 46, onTap: () {}),
        ],
      ),
    );
  }

  // Helper widget for circle buttons (matches PlaylistDetailScreen style)
  Widget _CircleButton({
    required IconData icon,
    VoidCallback? onTap,
    double size = 46,
    double iconSize = 24,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            height: size,
            width: size,
            decoration: BoxDecoration(
              color: const Color(0xFF241C10).withOpacity(0.1), // Glass feel
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: const Color(0xFF241C10), size: iconSize),
          ),
        ),
      ),
    );
  }

  Widget _buildAlbumArt(BuildContext context, Uri? artUri) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 8.0,
      ), // Decreased padding even more to increase thumbnail size
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF241C10).withOpacity(0.3),
              blurRadius: 30,
              offset: const Offset(0, 15),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: AspectRatio(
            aspectRatio: 1,
            child: artUri != null
                ? Image.network(
                    artUri.toString(),
                    fit: BoxFit.cover,
                    errorBuilder: (c, o, s) => _buildPlaceholder(),
                  )
                : _buildPlaceholder(),
          ),
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: const Color(0xFF241C10).withOpacity(0.1),
      child: const Icon(Icons.music_note, color: Color(0xFF6D5D3E), size: 80),
    );
  }

  Widget _buildTrackInfo(BuildContext context, String title, String artist) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF241C10),
                  height: 1.1,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                artist,
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF6D5D3E),
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF241C10).withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'FLAC',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF241C10),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF241C10).withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'AGC',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF6D5D3E),
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(Icons.bolt, size: 12, color: Colors.deepPurpleAccent),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProgressBar(WidgetRef ref) {
    final audioHandler = ref.read(audioHandlerProvider);
    return StreamBuilder<Duration>(
      stream: audioHandler.positionStream,
      builder: (context, snapshot) {
        final position = snapshot.data ?? Duration.zero;
        final duration =
            ref.watch(mediaItemProvider).value?.duration ?? Duration.zero;

        // Ensure position doesn't exceed duration
        final currentPos = position.inMilliseconds.toDouble().clamp(
          0.0,
          duration.inMilliseconds.toDouble(),
        );
        final maxPos = duration.inMilliseconds.toDouble();

        return Column(
          children: [
            // Custom Gradient Slider
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 6.0,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 6.0,
                  elevation: 4,
                  pressedElevation: 8,
                ),
                overlayShape: const RoundSliderOverlayShape(
                  overlayRadius: 14.0,
                ),
                thumbColor: Colors.white,
                overlayColor: Colors.white.withOpacity(0.2),
                activeTrackColor: const Color(0xFF6D5D3E),
                inactiveTrackColor: const Color(0xFF241C10).withOpacity(0.4),
                trackShape: WaveSliderTrackShape(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF241C10), Color(0xFF6D5D3E)],
                  ),
                  darkenInactive: true,
                  waveHeight: 12.0,
                ),
              ),
              child: Slider(
                value: maxPos > 0 ? currentPos : 0.0,
                min: 0.0,
                max: maxPos > 0 ? maxPos : 1.0,
                onChanged: (value) {
                  audioHandler.seek(Duration(milliseconds: value.round()));
                },
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatDuration(position),
                    style: const TextStyle(
                      color: Color(0xFF6D5D3E),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    _formatDuration(duration),
                    style: const TextStyle(
                      color: Color(0xFF6D5D3E),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  String _formatDuration(Duration duration) {
    String minutes = duration.inMinutes.toString();
    String seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Widget _buildPlaybackControls(WidgetRef ref, bool isPlaying) {
    final audioHandler = ref.watch(audioHandlerProvider);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          icon: const Icon(Icons.shuffle, color: Color(0xFF241C10)),
          onPressed: () =>
              audioHandler.setShuffleMode(AudioServiceShuffleMode.all),
        ),
        IconButton(
          icon: const Icon(
            Icons.skip_previous_rounded,
            size: 44, // Decreased from 48
            color: Color(0xFF241C10),
          ),
          onPressed: audioHandler.skipToPrevious,
        ),
        GestureDetector(
          onTap: () => isPlaying ? audioHandler.pause() : audioHandler.play(),
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: const Color(
                0xFF241C10,
              ).withOpacity(0.7), // MiniPlayer Dark Brown
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withOpacity(0.1),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Icon(
              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 42,
              color: Colors.white,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(
            Icons.skip_next_rounded,
            size: 44, // Decreased from 48
            color: Color(0xFF241C10),
          ),
          onPressed: audioHandler.skipToNext,
        ),
        IconButton(
          icon: const Icon(Icons.repeat, color: Color(0xFF241C10)),
          onPressed: () =>
              audioHandler.setRepeatMode(AudioServiceRepeatMode.one),
        ),
      ],
    );
  }

  Widget _buildBottomActions(
    BuildContext context,
    WidgetRef ref,
    MediaItem mediaItem,
  ) {
    final likedSongs = ref.watch(likedSongsProvider);
    final isLiked = likedSongs.any((s) => s.id == mediaItem.id);

    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0, top: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildActionItem(
            context,
            Icons.mic_none_rounded,
            'Lyrics',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LyricsScreen()),
              );
            },
          ),
          _buildActionItem(
            context,
            isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            isLiked ? 'Liked' : 'Like',
            iconColor: isLiked ? Colors.pink : null,
            onTap: () {
              // Create JioSaavnItem from MediaItem
              final song = JioSaavnItem(
                id: mediaItem.id,
                title: mediaItem.title,
                subtitle: mediaItem.artist ?? 'Unknown',
                imageUrl: mediaItem.artUri?.toString() ?? '',
                type: 'song',
              );
              ref.read(likedSongsProvider.notifier).toggleLike(song);
            },
            onTapUp: (details) {
              if (isLiked) {
                showFallingHeart(
                  context,
                  details.globalPosition,
                  isReverse: true,
                );
              } else {
                showFallingHeart(context, details.globalPosition);
              }
            },
          ),
          _buildActionItem(
            context,
            Icons.queue_music_rounded,
            'Queue',
            onTap: () {
              // Show queue as a modal bottom sheet for better UX context
              showModalBottomSheet(
                context: context,
                backgroundColor: Colors.transparent,
                isScrollControlled: true,
                builder: (context) => DraggableScrollableSheet(
                  initialChildSize: 0.6,
                  minChildSize: 0.4,
                  maxChildSize: 0.9,
                  builder: (_, controller) => ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    child: const QueueScreen(),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionItem(
    BuildContext context,
    IconData icon,
    String label, {
    VoidCallback? onTap,
    Function(TapUpDetails)? onTapUp,
    Color? iconColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      onTapUp: onTapUp,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor ?? const Color(0xFF241C10), size: 28),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF241C10),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
