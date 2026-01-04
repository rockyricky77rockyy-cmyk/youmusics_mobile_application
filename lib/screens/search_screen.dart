// 1. UPDATED SEARCH SCREEN
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youmusics/models/media_items.dart';
import 'package:youmusics/providers/providers.dart';
import 'package:youmusics/screens/playlist_detail_screen.dart';
import 'package:youmusics/widgets/fluid_headphone_loader.dart';

// --- COLOR PALETTE (From Home/Album Screens) ---
const kColorBackground = Color(0xFFEAB32A);
const kColorDarkBrown = Color(0xFF241C10);

// Local provider for search filter
final searchFilterProvider = StateProvider.autoDispose<String>((ref) => 'All');

class SearchScreen extends ConsumerWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // print('Building SearchScreen'); // Debug print - removed for production
    final textTheme = Theme.of(context).textTheme;
    final searchQuery = ref.watch(searchQueryProvider);
    final searchResults = ref.watch(searchResultsProvider(searchQuery));

    return Scaffold(
      backgroundColor: kColorBackground, // Mustard Background
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Search',
                    style: textTheme.displayMedium?.copyWith(
                      color: kColorDarkBrown,
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildSearchBar(ref, textTheme, searchQuery),
                  const SizedBox(height: 16),
                  _buildFilterChips(ref),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                children: [
                  if (searchQuery.isEmpty) ...[
                    // _buildGenreGrid(context, textTheme),
                    const SizedBox(height: 24),
                    _buildRecentSearches(context, textTheme, ref),
                  ] else ...[
                    searchResults.when(
                      loading: () =>
                          const Center(child: FluidHeadphoneLoader()),
                      error: (err, stack) => Center(child: Text('Error: $err')),
                      data: (results) {
                        final selectedFilter = ref.watch(searchFilterProvider);
                        final filteredResults = _filterResults(
                          results,
                          selectedFilter,
                        );
                        return _buildSearchResults(filteredResults, ref);
                      },
                    ),
                  ],
                  const SizedBox(height: 100), // Bottom padding for miniplayer
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(WidgetRef ref, TextTheme textTheme, String query) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32), // MiniPlayer Radius
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: kColorDarkBrown.withOpacity(
              0.2,
            ), // Album Screen Back Button Style (Light Glass)
            borderRadius: BorderRadius.circular(32),
          ),
          child: TextField(
            controller: TextEditingController(text: query)
              ..selection = TextSelection.fromPosition(
                TextPosition(offset: query.length),
              ),
            style: textTheme.bodyLarge?.copyWith(
              color: kColorDarkBrown,
              fontWeight: FontWeight.w600,
            ),
            cursorColor: kColorDarkBrown,
            onChanged: (value) =>
                ref.read(searchQueryProvider.notifier).state = value,
            decoration: InputDecoration(
              hintText: 'Artists, songs, or podcasts',
              hintStyle: textTheme.bodyMedium?.copyWith(
                color: kColorDarkBrown.withOpacity(0.6),
                fontWeight: FontWeight.bold, // Requested Bold
              ),
              prefixIcon: Icon(
                Icons.search,
                color: kColorDarkBrown.withOpacity(0.8),
              ),
              suffixIcon: query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close),
                      color: kColorDarkBrown,
                      onPressed: () {
                        ref.read(searchQueryProvider.notifier).state = '';
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips(WidgetRef ref) {
    final filters = [
      'All',
      'Songs',
      'Artists',
      'Albums',
      'Playlists',
      'Podcasts',
    ];
    final selectedFilter = ref.watch(searchFilterProvider);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final isSelected = filter == selectedFilter;
          return Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: GestureDetector(
              onTap: () {
                ref.read(searchFilterProvider.notifier).state = filter;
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
                          ? const Color(0xFF241C10).withOpacity(
                              0.8,
                            ) // High Opacity
                          : const Color(
                              0xFF241C10,
                            ).withOpacity(0.1), // Low Opacity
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
                            ? Colors
                                  .white // White text for Active
                            : const Color(
                                0xFF241C10,
                              ), // Dark Brown for Inactive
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
    );
  }

  Widget _buildRecentSearches(
    BuildContext context,
    TextTheme textTheme,
    WidgetRef ref,
  ) {
    final allRecentItems = ref.watch(recentSearchProvider);
    final selectedFilter = ref.watch(searchFilterProvider);
    final recentItems = _filterResults(allRecentItems, selectedFilter);

    if (recentItems.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Searches',
              style: textTheme.titleLarge?.copyWith(
                color: kColorDarkBrown,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (recentItems.isNotEmpty)
              TextButton(
                onPressed: () {
                  ref.read(recentSearchProvider.notifier).clearAll();
                },
                child: Text(
                  'Clear All',
                  style: TextStyle(
                    color: kColorDarkBrown.withOpacity(0.6),
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: recentItems.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final item = recentItems[index];
            return _SearchListItem(
              item: item,
              isRecent: true,
              onTap: () {
                if (item.type == 'song') {
                  ref.read(audioHandlerProvider).playSong(item);
                } else if (item.type == 'album' ||
                    item.type == 'playlist' ||
                    item.type == 'artist') {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          PlaylistDetailScreen(id: item.id, type: item.type),
                    ),
                  );
                }
                // Update timestamp/move to top
                ref.read(recentSearchProvider.notifier).addRecent(item);
              },
              onRemove: () {
                ref.read(recentSearchProvider.notifier).removeRecent(item.id);
              },
            );
          },
        ),
      ],
    );
  }

  // Widget _buildGenreGrid(BuildContext context, TextTheme textTheme) {
  //   final genres = ['Pop', 'Rock', 'Electronic', 'House']; // Static list
  //   return Column(
  //     crossAxisAlignment: CrossAxisAlignment.start,
  //     children: [
  //       Text(
  //         'Top Genres',
  //         style: textTheme.titleLarge?.copyWith(
  //           color: kColorDarkBrown,
  //           fontWeight: FontWeight.bold,
  //         ),
  //       ),
  //       const SizedBox(height: 12),
  //       GridView.builder(
  //         shrinkWrap: true,
  //         physics: const NeverScrollableScrollPhysics(),
  //         itemCount: genres.length,
  //         gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
  //           crossAxisCount: 2,
  //           crossAxisSpacing: 16,
  //           mainAxisSpacing: 16,
  //           childAspectRatio: 1.6, // Adjusted aspect ratio
  //         ),
  //         itemBuilder: (context, index) {
  //           final genre = genres[index];
  //           return Container(
  //             decoration: BoxDecoration(
  //               borderRadius: BorderRadius.circular(16),
  //               boxShadow: [
  //                 BoxShadow(
  //                   color: Colors.black.withOpacity(0.1),
  //                   blurRadius: 8,
  //                   offset: const Offset(0, 4),
  //                 ),
  //               ],
  //             ),
  //             child: ClipRRect(
  //               borderRadius: BorderRadius.circular(16),
  //               child: Stack(
  //                 alignment: Alignment.bottomLeft,
  //                 children: [
  //                   Positioned.fill(
  //                     child: Image.network(
  //                       'https://picsum.photos/seed/$genre/400/200',
  //                       fit: BoxFit.cover,
  //                     ),
  //                   ),
  //                   Container(
  //                     decoration: BoxDecoration(
  //                       gradient: LinearGradient(
  //                         begin: Alignment.topCenter,
  //                         end: Alignment.bottomCenter,
  //                         colors: [
  //                           Colors.transparent,
  //                           Colors.black.withOpacity(0.7),
  //                         ],
  //                       ),
  //                     ),
  //                   ),
  //                   Padding(
  //                     padding: const EdgeInsets.all(12.0),
  //                     child: Text(
  //                       genre,
  //                       style: textTheme.titleLarge?.copyWith(
  //                         color: Colors.white,
  //                         fontWeight: FontWeight.bold,
  //                       ),
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //             ),
  //           );
  //         },
  //       ),
  //     ],
  //   );
  // }

  List<JioSaavnItem> _filterResults(List<JioSaavnItem> items, String filter) {
    if (filter == 'All') return items;
    if (filter == 'Songs') return items.where((i) => i.type == 'song').toList();
    if (filter == 'Albums')
      return items.where((i) => i.type == 'album').toList();
    if (filter == 'Artists') {
      return items.where((i) => i.type == 'artist').toList();
    }
    if (filter == 'Playlists') {
      return items.where((i) => i.type == 'playlist').toList();
    }
    if (filter == 'Podcasts') {
      return items
          .where((i) => i.type == 'show' || i.type == 'episode')
          .toList();
    }
    return items;
  }

  Widget _buildSearchResults(List<JioSaavnItem> results, WidgetRef ref) {
    if (results.isEmpty) {
      return Center(
        child: Text(
          'No results found.',
          style: TextStyle(color: kColorDarkBrown.withOpacity(0.5)),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: results.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = results[index];
        return _SearchListItem(
          item: item,
          onTap: () {
            ref.read(recentSearchProvider.notifier).addRecent(item);
            if (item.type == 'song') {
              ref.read(audioHandlerProvider).playSong(item);
            } else {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      PlaylistDetailScreen(id: item.id, type: item.type),
                ),
              );
            }
          },
        );
      },
    );
  }
}

class _SearchListItem extends StatelessWidget {
  final JioSaavnItem item;
  final VoidCallback onTap;
  final bool isRecent;
  final VoidCallback? onRemove;

  const _SearchListItem({
    required this.item,
    required this.onTap,
    this.isRecent = false,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: kColorDarkBrown.withOpacity(0.1), // Subtle Dark Glass
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: item.imageUrl.isNotEmpty
                      ? Image.network(
                          item.imageUrl,
                          width: 42,
                          height: 42,
                          fit: BoxFit.cover,
                          errorBuilder: (c, o, s) => Container(
                            width: 42,
                            height: 42,
                            color: Colors.white12,
                            child: const Icon(
                              Icons.music_note,
                              color: kColorDarkBrown,
                            ),
                          ),
                        )
                      : Container(
                          width: 42,
                          height: 42,
                          color: Colors.white12,
                          child: const Icon(
                            Icons.music_note,
                            color: kColorDarkBrown,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: kColorDarkBrown,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.type == 'song'
                            ? item.subtitle
                            : item.type.toUpperCase(), // Show Type if not song
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: kColorDarkBrown,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isRecent)
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: kColorDarkBrown.withOpacity(0.6),
                      size: 20,
                    ),
                    onPressed: onRemove,
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    color: kColorDarkBrown.withOpacity(0.6),
                    size: 24,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
