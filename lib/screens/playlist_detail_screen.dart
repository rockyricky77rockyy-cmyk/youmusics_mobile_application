import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:ui';
import 'package:youmusics/models/media_items.dart';
import 'package:youmusics/providers/providers.dart';
import 'package:youmusics/widgets/fluid_headphone_loader.dart';
import 'package:youmusics/widgets/song_options_menu.dart';
import 'package:youmusics/widgets/falling_heart_overlay.dart';
import 'package:youmusics/providers/library_provider.dart';

// 1. DEDICATED PROVIDER FOR THIS SCREEN

final playlistDetailsProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, (String, String)>((ref, arg) async {
      final id = arg.$1;
      final type = arg.$2;
      final musicRepository = ref.watch(musicRepositoryProvider);
      return await musicRepository.getDetails(id, type);
    });

// 2. REWRITTEN SCREEN - CLEAN AND CORRECTED

class PlaylistDetailScreen extends ConsumerWidget {
  final String id;
  final String type;
  final List<JioSaavnItem>? initialSongs;
  final String? initialTitle;
  final String? initialSubtitle;
  final String? initialImageUrl;

  const PlaylistDetailScreen({
    super.key,
    required this.id,
    required this.type,
    this.initialSongs,
    this.initialTitle,
    this.initialSubtitle,
    this.initialImageUrl,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // If we already have songs, we don't need to watch the provider.
    if (initialSongs != null) {
      return _buildContent(
        context,
        ref,
        initialTitle ?? 'Radio Station',
        initialImageUrl ?? '',
        initialSubtitle ?? '',
        initialSongs!,
      );
    }

    final detailsAsync = ref.watch(playlistDetailsProvider((id, type)));

    return detailsAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: FluidHeadphoneLoader())),
      error: (err, stack) => Scaffold(body: Center(child: Text('Error: $err'))),
      data: (details) {
        // The repository now ensures 'list' is a List<JioSaavnItem>
        final songs = details['list'] as List<JioSaavnItem>? ?? [];

        // --- HEADER FIX START ---
        // 1. Get raw values
        String title = safeString(
          details['title'] ?? details['name'],
          fallback: 'Unknown',
        );
        String imageUrl = safeString(
          details['image'] ?? details['logo'],
        ).replaceAll('150x150', '500x500');
        String subtitle = safeString(
          details['subtitle'] ?? details['description'],
        );

        // 2. Fallback to first song data if missing
        if (songs.isNotEmpty) {
          final firstSong = songs.first;

          // Image fallback
          if (imageUrl.isEmpty || imageUrl.toLowerCase().contains('unknown')) {
            imageUrl = firstSong.imageUrl.replaceAll('150x150', '500x500');
          }

          // Title fallback (e.g. for dynamic channels)
          if (title == 'Unknown') {
            title = firstSong.title; // Or album name if appropriate
          }

          // Subtitle fallback
          if (subtitle.isEmpty) {
            subtitle = 'Featured Mix • ${songs.length} Songs';
          }
        }
        // --- HEADER FIX END ---

        return _buildContent(context, ref, title, imageUrl, subtitle, songs);
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    String title,
    String imageUrl,
    String subtitle,
    List<JioSaavnItem> songs,
  ) {
    final playlistItem = JioSaavnItem(
      id: id,
      title: title,
      subtitle: subtitle,
      imageUrl: imageUrl,
      type: type,
    );

    final isLiked = ref.watch(likedSongsProvider).any((item) => item.id == id);

    return Scaffold(
      backgroundColor: const Color(0xFFEAB32A), // Mustard Background
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                // 1. Custom App Bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _CircleButton(
                        icon: Icons.arrow_back,
                        onTap: () => Navigator.pop(context),
                      ),
                      Theme(
                        data: Theme.of(context).copyWith(
                          popupMenuTheme: PopupMenuThemeData(
                            color: const Color(
                              0xFF241C10,
                            ).withOpacity(0.2), // Light Glass (Matches Button)
                            textStyle: const TextStyle(
                              color: Color(0xFF241C10),
                            ),
                            elevation: 0, // Flat glass feel
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                        child: PopupMenuButton<String>(
                          offset: const Offset(0, 50),
                          icon: ClipOval(
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                              child: Container(
                                height: 46,
                                width: 46,
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF241C10,
                                  ).withOpacity(0.2), // Light Dark Brown Glass
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.more_horiz,
                                  color: Color(0xFF241C10),
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                          onSelected: (value) {
                            if (value == 'share') {
                              debugPrint('Share clicked for Playlist');
                            } else if (value == 'play_next') {
                              debugPrint('Play Next clicked for Playlist');
                            }
                          },
                          itemBuilder: (BuildContext context) =>
                              <PopupMenuEntry<String>>[
                                const PopupMenuItem<String>(
                                  value: 'share',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.share,
                                        color: Color(0xFF241C10),
                                        size: 20,
                                      ),
                                      SizedBox(width: 12),
                                      Text(
                                        'Share',
                                        style: TextStyle(
                                          color: Color(0xFF241C10),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem<String>(
                                  value: 'play_next',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.playlist_play,
                                        color: Color(0xFF241C10),
                                        size: 20,
                                      ),
                                      SizedBox(width: 12),
                                      Text(
                                        'Play Next',
                                        style: TextStyle(
                                          color: Color(0xFF241C10),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 150),
                    child: Column(
                      children: [
                        const SizedBox(height: 20),
                        // 2. Album Art
                        Container(
                          height: 280,
                          width: 280,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                            image: imageUrl.isNotEmpty
                                ? DecorationImage(
                                    image: NetworkImage(imageUrl),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                            color: const Color(
                              0xFF241C10,
                            ).withOpacity(0.1), // Fallback color
                          ),
                        ),
                        const SizedBox(height: 30),

                        // 3. Title & Subtitle
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF241C10), // Dark Brown
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        // Parsing subtle info like "Upbeat Pop • Made for You • 2h 15m"
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF6D5D3E), // Light Brown Text
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 30),

                        // 4. Controls Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _CircleButton(
                              icon: isLiked
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              iconColor: isLiked
                                  ? Colors.pink
                                  : const Color(0xFF241C10),
                              size: 50,
                              iconSize: 26,
                              onTap: () {
                                ref
                                    .read(likedSongsProvider.notifier)
                                    .toggleLike(playlistItem);
                              },
                              onTapUp: (details) {
                                if (isLiked) {
                                  showFallingHeart(
                                    context,
                                    details.globalPosition,
                                    isReverse: true,
                                  );
                                } else {
                                  showFallingHeart(
                                    context,
                                    details.globalPosition,
                                  );
                                }
                              },
                            ),
                            const SizedBox(width: 20),
                            // Play Button
                            GestureDetector(
                              onTap: () {
                                if (songs.isNotEmpty) {
                                  ref
                                      .read(audioHandlerProvider)
                                      .playSongQueue(songs, 0, sourceId: id);
                                }
                              },
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(25),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: 10,
                                    sigmaY: 10,
                                  ),
                                  child: Container(
                                    height: 50,
                                    width: 140,
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFF241C10,
                                      ).withOpacity(0.8), // Dark Brown Glass
                                      borderRadius: BorderRadius.circular(25),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.1),
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.play_arrow_rounded,
                                          color: Colors.white,
                                          size: 32,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          "Play",
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 20),
                            const _CircleButton(
                              icon: Icons.download_outlined,
                              size: 50,
                              iconSize: 26,
                            ),
                          ],
                        ),
                        const SizedBox(height: 40),

                        // 5. Song List
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: songs.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8), // Reduced spacing
                          itemBuilder: (context, index) {
                            final song = songs[index];
                            return _SongListItem(
                              index: index,
                              song: song,
                              onTap: () => ref
                                  .read(audioHandlerProvider)
                                  .playSongQueue(songs, index, sourceId: id),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Function(TapUpDetails)? onTapUp;
  final double size;
  final double iconSize;
  final Color? iconColor;

  const _CircleButton({
    required this.icon,
    this.onTap,
    this.onTapUp,
    this.size = 46,
    this.iconSize = 24,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onTapUp: onTapUp,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            height: size,
            width: size,
            decoration: BoxDecoration(
              color: const Color(
                0xFF241C10,
              ).withOpacity(0.2), // Light Dark Brown Glass
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: iconColor ?? const Color(0xFF241C10),
              size: iconSize,
            ),
          ),
        ),
      ),
    );
  }
}

class _SongListItem extends StatelessWidget {
  final int index;
  final JioSaavnItem song;
  final VoidCallback onTap;

  const _SongListItem({
    required this.index,
    required this.song,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12), // Compact radius
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ), // Reduced padding
            decoration: BoxDecoration(
              color: const Color(
                0xFF241C10,
              ).withOpacity(0.1), // Subtle Dark Glass
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                // Index
                SizedBox(
                  width: 25, // Compact index width
                  child: Text(
                    "${index + 1}",
                    style: TextStyle(
                      color: const Color(0xFF241C10).withOpacity(0.8),
                      fontSize: 13, // Smaller font
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(width: 8),
                // Art
                ClipRRect(
                  borderRadius: BorderRadius.circular(6), // Compact radius
                  child: song.imageUrl.isNotEmpty
                      ? Image.network(
                          song.imageUrl,
                          height: 42,
                          width: 42,
                          fit: BoxFit.cover,
                          errorBuilder: (c, o, s) => Container(
                            height: 42,
                            width: 42,
                            color: Colors.black12,
                          ),
                        )
                      : Container(height: 42, width: 42, color: Colors.black12),
                ),
                const SizedBox(width: 12),
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15, // Smaller font
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF241C10),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        song.subtitle.isNotEmpty ? song.subtitle : song.type,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12, // Smaller font
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF241C10), // Changed to Dark Brown
                        ),
                      ),
                    ],
                  ),
                ),
                SongOptionsMenu(
                  item: song,
                  color: const Color(0xFF241C10).withOpacity(0.8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
