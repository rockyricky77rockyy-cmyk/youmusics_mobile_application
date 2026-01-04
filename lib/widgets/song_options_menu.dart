import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youmusics/models/media_items.dart';
import 'package:youmusics/providers/library_provider.dart';
import 'package:youmusics/widgets/falling_heart_overlay.dart';

class SongOptionsMenu extends ConsumerWidget {
  final JioSaavnItem item;
  final Color? color;

  const SongOptionsMenu({super.key, required this.item, this.color});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLiked = ref.watch(
      likedSongsProvider.select((items) => items.any((i) => i.id == item.id)),
    );

    return PopupMenuButton<String>(
      icon: Icon(
        Icons.more_vert,
        color: color ?? Theme.of(context).iconTheme.color,
      ),
      color: const Color(0xFF241C10).withOpacity(0.95), // Dark Theme
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: (value) {
        if (value == 'like') {
          // Trigger animation from the button's position
          final renderBox = context.findRenderObject() as RenderBox?;
          if (renderBox != null) {
            final position = renderBox.localToGlobal(Offset.zero);
            // Add some offset to center it relative to the icon
            showFallingHeart(
              context,
              position + const Offset(10, 10),
              isReverse: isLiked, // Pass true if ALREADY liked (unliking)
            );
          }
          ref.read(likedSongsProvider.notifier).toggleLike(item);

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isLiked ? 'Removed from Liked Songs' : 'Added to Liked Songs',
                style: const TextStyle(color: Colors.white),
              ),
              backgroundColor: const Color(0xFF241C10),
              duration: const Duration(seconds: 1),
            ),
          );
        } else if (value == 'add_to_playlist') {
          _showAddToPlaylistDialog(context, ref, item);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'like',
          child: Row(
            children: [
              Icon(
                isLiked ? Icons.favorite : Icons.favorite_border,
                color: isLiked ? Colors.pink : Colors.white70,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                isLiked ? 'Liked' : 'Like',
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'add_to_playlist',
          child: Row(
            children: [
              Icon(Icons.playlist_add, color: Colors.white70, size: 20),
              SizedBox(width: 12),
              Text('Add to Playlist', style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
      ],
    );
  }

  void _showAddToPlaylistDialog(
    BuildContext context,
    WidgetRef ref,
    JioSaavnItem song,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        final playlists = ref.watch(userPlaylistsProvider);
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF241C10).withOpacity(0.7),
                  borderRadius: BorderRadius.circular(32),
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Add to Playlist',
                      style: TextStyle(
                        color: Color(0xFFEAB32A),
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.maxFinite,
                      child: playlists.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16.0),
                                child: Text(
                                  'No playlists yet. Create one!',
                                  style: TextStyle(color: Colors.white70),
                                ),
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: playlists.length,
                              itemBuilder: (context, index) {
                                final playlist = playlists[index];
                                return ListTile(
                                  leading: const Icon(
                                    Icons.music_note,
                                    color: Colors.white70,
                                  ),
                                  title: Text(
                                    playlist.name,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                  onTap: () {
                                    ref
                                        .read(userPlaylistsProvider.notifier)
                                        .addSongToPlaylist(playlist.id, song);
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Added to ${playlist.name}',
                                        ),
                                        backgroundColor: const Color(
                                          0xFF241C10,
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _showCreatePlaylistDialog(context, ref, song);
                          },
                          child: const Text(
                            'New Playlist',
                            style: TextStyle(color: Color(0xFFEAB32A)),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            'Cancel',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showCreatePlaylistDialog(
    BuildContext context,
    WidgetRef ref,
    JioSaavnItem? songToAdd,
  ) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF241C10).withOpacity(0.7),
                  borderRadius: BorderRadius.circular(32),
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'New Playlist',
                      style: TextStyle(
                        color: Color(0xFFEAB32A),
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: controller,
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'Enter playlist name',
                        hintStyle: TextStyle(color: Colors.white54),
                        enabledBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: Colors.white70),
                        ),
                        focusedBorder: UnderlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0xFFEAB32A),
                            width: 2,
                          ),
                        ),
                      ),
                      style: const TextStyle(color: Colors.white),
                      cursorColor: const Color(0xFFEAB32A),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            'Cancel',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            final name = controller.text.trim();
                            if (name.isNotEmpty) {
                              ref
                                  .read(userPlaylistsProvider.notifier)
                                  .createPlaylist(name);
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Playlist "$name" created'),
                                  backgroundColor: const Color(0xFF241C10),
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEAB32A),
                            foregroundColor: const Color(0xFF241C10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Create'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
