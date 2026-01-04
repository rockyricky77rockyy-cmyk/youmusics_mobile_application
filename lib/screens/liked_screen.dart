import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:ui';
import 'package:youmusics/models/media_items.dart';
import 'package:youmusics/providers/library_provider.dart';
import 'package:youmusics/widgets/song_options_menu.dart';
import 'package:youmusics/screens/playlist_detail_screen.dart';
import 'package:youmusics/providers/providers.dart';

// Filter Provider for this screen
final likedFilterProvider = StateProvider.autoDispose<String>((ref) => 'Songs');

class LikedScreen extends ConsumerWidget {
  const LikedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final likedItems = ref.watch(likedSongsProvider);
    final currentFilter = ref.watch(likedFilterProvider);

    // Filter items based on selection
    List<JioSaavnItem> filteredItems = [];
    if (currentFilter == 'Songs') {
      filteredItems = likedItems.where((i) => i.type == 'song').toList();
    } else if (currentFilter == 'Albums') {
      filteredItems = likedItems.where((i) => i.type == 'album').toList();
    } else if (currentFilter == 'Artists') {
      filteredItems = likedItems.where((i) => i.type == 'artist').toList();
    } else if (currentFilter == 'Playlists') {
      filteredItems = likedItems.where((i) => i.type == 'playlist').toList();
    }

    return Scaffold(
      backgroundColor: const Color(0xFFEAB32A),
      appBar: AppBar(
        title: const Text(
          'Liked Songs',
          style: TextStyle(
            color: Color(0xFF241C10),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF241C10)),
          onPressed: () => Navigator.pop(context),
        ),
        elevation: 0,
      ),
      body: Column(
        children: [
          // --- FILTERS ---
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: ['Songs', 'Albums', 'Artists', 'Playlists'].map((
                filter,
              ) {
                final isSelected = currentFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: GestureDetector(
                    onTap: () {
                      ref.read(likedFilterProvider.notifier).state = filter;
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF241C10).withOpacity(0.8)
                                : const Color(0xFF241C10).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected
                                  ? Colors.white.withOpacity(0.1)
                                  : Colors.transparent,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            filter,
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : const Color(0xFF241C10),
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // --- LIST ---
          Expanded(
            child: filteredItems.isEmpty
                ? Center(
                    child: Text(
                      'No liked $currentFilter yet',
                      style: TextStyle(
                        color: const Color(0xFF241C10).withOpacity(0.6),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredItems.length,
                    itemBuilder: (context, index) {
                      final item = filteredItems[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: GestureDetector(
                          onTap: () {
                            if (item.type == 'song') {
                              ref
                                  .read(audioHandlerProvider)
                                  .playSongQueue(filteredItems, index);
                            } else {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PlaylistDetailScreen(
                                    id: item.id,
                                    type: item.type,
                                  ),
                                ),
                              );
                            }
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF241C10,
                                  ).withOpacity(0.1), // Subtle Dark Glass
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: Image.network(
                                        item.imageUrl,
                                        width: 42,
                                        height: 42,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => Container(
                                          color: Colors.grey,
                                          width: 42,
                                          height: 42,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF241C10),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            item.subtitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: Color(0xFF241C10),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    SongOptionsMenu(
                                      item: item,
                                      color: const Color(
                                        0xFF241C10,
                                      ).withOpacity(0.8),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
