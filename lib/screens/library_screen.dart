import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youmusics/models/media_items.dart';
import 'package:youmusics/providers/providers.dart';
import 'package:youmusics/screens/playlist_detail_screen.dart';
import 'package:youmusics/screens/liked_screen.dart';
import 'package:youmusics/providers/library_provider.dart';

import 'package:youmusics/widgets/fluid_headphone_loader.dart';

// --- THEME COLORS ---
const kColorBackground = Color(0xFFEAB32A);
const kColorDarkBrown = Color(0xFF241C10);
const kColorPurple = Color(0xFF8B00FF); // For "Liked Songs"

// --- LOCAL PROVIDERS ---
final libraryViewProvider = StateProvider<bool>(
  (ref) => false,
); // false=List, true=Grid
final libraryFilterProvider = StateProvider<String>((ref) => 'My Playlists');
final librarySearchVisibleProvider = StateProvider<bool>((ref) => false);
final librarySearchQueryProvider = StateProvider<String>((ref) => '');

// --- AGGREGATED LIBRARY DATA PROVIDER ---
final libraryItemsProvider = FutureProvider<List<JioSaavnItem>>((ref) async {
  // 1. Fetch High-Quality Data from Home Screen (Playlists, Albums, Mixes, Shows)
  final homeSections = await ref.watch(homeDataProvider.future);
  final List<JioSaavnItem> homeItems = [];
  for (var section in homeSections) {
    if (section.items.isNotEmpty) {
      homeItems.addAll(section.items);
    }
  }

  // 2. Fetch specific categories users expect in a library
  final artists = await ref.watch(artistsProvider.future);
  final radios = await ref.watch(radioStationsProvider.future);

  // 3. Combine and Deduplicate
  // Use a map keyed by ID to ensure uniqueness
  final Map<String, JioSaavnItem> uniqueItems = {};

  // Helper to add safely
  void addItems(List<JioSaavnItem> items, {String? forceType}) {
    for (var item in items) {
      // Skip songs (library usually shows containers like Albums/Playlists, not individual songs)
      // UNLESS user specifically wants 'Liked Songs' which we mock separately.
      // But for now, let's include everything but maybe filter 'song' if list is too noisy?
      // Actually, Home Feed contains mostly Albums/Playlists.

      final type = forceType ?? item.type;

      // Fix for "Unknown" types: If it came from a "Mix" section, it's likely a playlist
      var finalItem = item.copyWith(type: type);

      // If valid ID (some scrape results have empty IDs)
      if (finalItem.id.isNotEmpty && finalItem.id != '0') {
        uniqueItems[finalItem.id] = finalItem;
      }
    }
  }

  addItems(homeItems);
  addItems(artists, forceType: 'artist');
  addItems(
    radios,
    forceType: 'playlist',
  ); // Treat Radios as playlists for playback

  // 4. Convert to List and Shuffle
  final List<JioSaavnItem> allItems = uniqueItems.values.toList();
  allItems.shuffle();

  return allItems;
});

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final isGridView = ref.watch(libraryViewProvider);
    final searchVisible = ref.watch(librarySearchVisibleProvider);
    final searchQuery = ref.watch(librarySearchQueryProvider);
    final itemsAsync = ref.watch(libraryItemsProvider);

    // Watch current media item for 'Blinking Dot' logic
    final currentMediaItem = ref.watch(mediaItemProvider).value;
    final currentSourceId = currentMediaItem?.extras?['source_id'];

    return Scaffold(
      backgroundColor: kColorBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- HEADER ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Library',
                        style: textTheme.displayMedium?.copyWith(
                          color: kColorDarkBrown,
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Row(
                        children: [
                          _GlassIconBtn(
                            icon: searchVisible
                                ? Icons.search_off_rounded
                                : Icons.search_rounded,
                            onTap: () {
                              ref
                                      .read(
                                        librarySearchVisibleProvider.notifier,
                                      )
                                      .state =
                                  !searchVisible;
                              if (searchVisible) {
                                ref
                                        .read(
                                          librarySearchQueryProvider.notifier,
                                        )
                                        .state =
                                    '';
                              }
                            },
                          ),
                          const SizedBox(width: 8),
                          _GlassIconBtn(
                            icon: Icons.add_rounded,
                            onTap: () =>
                                _showCreatePlaylistDialog(context, ref),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // --- SEARCH BAR (Collapsible) ---
                  if (searchVisible) ...[
                    _buildSearchBar(ref, textTheme, searchQuery),
                    const SizedBox(height: 16),
                  ],

                  // --- FILTERS ---
                  _buildFilterChips(ref),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                children: [
                  // --- RECENTLY ADDED HEADER ---
                  _buildViewToggle(context, ref),
                  const SizedBox(height: 16),

                  // --- LIKED SONGS TILE (Static) ---
                  if (searchQuery.isEmpty &&
                      (ref.watch(libraryFilterProvider) == 'My Playlists')) ...[
                    _buildLikedSongsTile(context, ref),
                    const SizedBox(height: 16),
                  ],

                  // --- LIBRARY CONTENT ---
                  itemsAsync.when(
                    loading: () => const Center(child: FluidHeadphoneLoader()),
                    error: (err, stack) =>
                        Center(child: Text('Error loading library: $err')),
                    data: (items) {
                      final userPlaylists = ref.watch(userPlaylistsProvider);
                      final customItems = userPlaylists
                          .map(
                            (p) => JioSaavnItem(
                              id: p.id,
                              title: p.name,
                              subtitle: '${p.items.length} Songs • Local',
                              imageUrl: p.items.isNotEmpty
                                  ? p.items.first.imageUrl
                                  : '',
                              type: 'custom_playlist',
                            ),
                          )
                          .toList();

                      final allItems = [...customItems, ...items];
                      final filteredItems = _filterItems(allItems, ref);

                      if (filteredItems.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32.0),
                            child: Text(
                              'No results found',
                              style: textTheme.bodyLarge?.copyWith(
                                color: kColorDarkBrown.withOpacity(0.6),
                              ),
                            ),
                          ),
                        );
                      }

                      return isGridView
                          ? _buildGridView(
                              context,
                              filteredItems,
                              currentSourceId,
                              ref,
                            )
                          : _buildListView(
                              context,
                              filteredItems,
                              currentSourceId,
                              ref,
                            );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- LOGIC HELPER ---
  List<JioSaavnItem> _filterItems(List<JioSaavnItem> items, WidgetRef ref) {
    final filter = ref.watch(libraryFilterProvider);
    final query = ref.watch(librarySearchQueryProvider).toLowerCase();

    // 1. Filter by Type (Chip)
    List<JioSaavnItem> result = [];

    if (filter == 'My Playlists') {
      result = items.where((i) => i.type == 'custom_playlist').toList();
    } else if (filter == 'Trending') {
      result = items.where((i) => i.type == 'playlist').toList();
    } else if (filter == 'Artists') {
      result = items.where((i) => i.type == 'artist').toList();
    } else if (filter == 'Albums') {
      result = items.where((i) => i.type == 'album').toList();
    } else if (filter == 'Podcasts') {
      result = items.where((i) => i.type == 'show').toList();
    } else {
      // Fallback for 'All' if we kept it, but we removed it.
      // If we want to support 'All', we'd merge logical lists.
      result = items;
    }

    // 2. Filter by Search Query (Local)
    if (query.isNotEmpty) {
      result = result.where((i) {
        final title = i.title.toLowerCase();
        final subtitle = i.subtitle.toLowerCase();
        return title.contains(query) || subtitle.contains(query);
      }).toList();
    }

    return result;
  }

  // --- WIDGET BUILDERS ---

  Widget _buildSearchBar(WidgetRef ref, TextTheme textTheme, String query) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: kColorDarkBrown.withOpacity(0.1),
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
                ref.read(librarySearchQueryProvider.notifier).state = value,
            decoration: InputDecoration(
              hintText: 'Find in library',
              hintStyle: textTheme.bodyMedium?.copyWith(
                color: kColorDarkBrown.withOpacity(0.6),
                fontWeight: FontWeight.bold,
              ),
              prefixIcon: Icon(
                Icons.search,
                color: kColorDarkBrown.withOpacity(0.6),
              ),
              suffixIcon: query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, color: kColorDarkBrown),
                      onPressed: () =>
                          ref.read(librarySearchQueryProvider.notifier).state =
                              '',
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
      'My Playlists',
      'Trending',
      'Artists',
      'Albums',
      'Podcasts',
    ];
    final selectedFilter = ref.watch(libraryFilterProvider);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final isSelected = filter == selectedFilter;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: GestureDetector(
              onTap: () =>
                  ref.read(libraryFilterProvider.notifier).state = filter,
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
                          ? kColorDarkBrown.withOpacity(0.8)
                          : kColorDarkBrown.withOpacity(0.1),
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
                        color: isSelected ? Colors.white : kColorDarkBrown,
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

  Widget _buildViewToggle(BuildContext context, WidgetRef ref) {
    final isGridView = ref.watch(libraryViewProvider);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(
              'Recently Added',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: kColorDarkBrown,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down, color: kColorDarkBrown),
          ],
        ),
        Row(
          children: [
            IconButton(
              icon: Icon(
                Icons.list,
                color: !isGridView
                    ? kColorDarkBrown
                    : kColorDarkBrown.withOpacity(0.4),
              ),
              onPressed: () =>
                  ref.read(libraryViewProvider.notifier).state = false,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 16),
            IconButton(
              icon: Icon(
                Icons.grid_view,
                color: isGridView
                    ? kColorDarkBrown
                    : kColorDarkBrown.withOpacity(0.4),
              ),
              onPressed: () =>
                  ref.read(libraryViewProvider.notifier).state = true,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLikedSongsTile(BuildContext context, WidgetRef ref) {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: const Color(
          0xFFD69E26,
        ), // Use a slightly darker shade to distinguish
        borderRadius: BorderRadius.circular(12),
      ),
      child: Material(
        // For ripple
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LikedScreen()),
            );
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFE91E63),
                        Color(0xFFC2185B),
                      ], // Purple Gradient
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.favorite,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Liked Songs',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: kColorDarkBrown,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.push_pin,
                          size: 14,
                          color: kColorDarkBrown.withOpacity(0.7),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${ref.watch(likedSongsProvider).length} tracks',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: kColorDarkBrown.withOpacity(0.7),
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildListView(
    BuildContext context,
    List<JioSaavnItem> items,
    String? currentSourceId,
    WidgetRef ref,
  ) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = items[index];
        final isActivated =
            (currentSourceId != null && currentSourceId == item.id);

        return GestureDetector(
          onTap: () => _navigateToDetail(context, ref, item),
          child: Container(
            color: Colors.transparent, // Hit test for full width
            child: Row(
              children: [
                _buildArtwork(item.imageUrl, 56),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: kColorDarkBrown,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            _getTypeLabel(item.type),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: kColorDarkBrown.withOpacity(0.7),
                                ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              '•',
                              style: TextStyle(
                                color: kColorDarkBrown.withOpacity(0.5),
                              ),
                            ),
                          ),
                          if (item.type != 'artist') ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: kColorDarkBrown.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'HQ', // Mock Badge
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: kColorDarkBrown.withOpacity(0.8),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                if (isActivated)
                  const Padding(
                    padding: EdgeInsets.only(left: 8.0),
                    child: BlinkingDot(),
                  ),
                if (item.type == 'custom_playlist')
                  PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_vert_rounded,
                      color: kColorDarkBrown.withOpacity(0.7),
                    ),
                    color: kColorDarkBrown.withOpacity(0.95),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onSelected: (value) async {
                      if (value == 'rename') {
                        _showRenamePlaylistDialog(context, ref, item);
                      } else if (value == 'delete') {
                        _showDeleteConfirmDialog(context, ref, item);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'rename',
                        child: Row(
                          children: [
                            Icon(
                              Icons.edit_rounded,
                              color: Colors.white70,
                              size: 20,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Rename',
                              style: TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_rounded,
                              color: Color(0xFFFF4D4D), // Red for delete
                              size: 20,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Delete',
                              style: TextStyle(color: Color(0xFFFF4D4D)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGridView(
    BuildContext context,
    List<JioSaavnItem> items,
    String? currentSourceId,
    WidgetRef ref,
  ) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.75, // Adjust for taller cards
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        final isActivated =
            (currentSourceId != null && currentSourceId == item.id);

        return GestureDetector(
          onTap: () => _navigateToDetail(context, ref, item),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  children: [
                    _buildArtwork(
                      item.imageUrl,
                      double.infinity,
                      borderRadius: 12,
                    ),
                    if (isActivated)
                      const Positioned(top: 8, right: 8, child: BlinkingDot()),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: kColorDarkBrown,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                _getTypeLabel(item.type),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: kColorDarkBrown.withOpacity(0.7),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildArtwork(String url, double size, {double borderRadius = 8}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: url.isNotEmpty
          ? Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _placeholder(size),
            )
          : _placeholder(size),
    );
  }

  Widget _placeholder(double size) {
    return Container(
      width: size,
      height: size,
      color: Colors.black12,
      child: const Icon(Icons.music_note, color: Colors.black26),
    );
  }

  String _getTypeLabel(String type) {
    switch (type) {
      case 'playlist':
        return 'Playlist';
      case 'show':
        return 'Podcast';
      case 'artist':
        return 'Artist';
      case 'album':
        return 'Album';
      default:
        return type.capitalize();
    }
  }

  void _navigateToDetail(
    BuildContext context,
    WidgetRef ref,
    JioSaavnItem item,
  ) {
    if (item.type == 'custom_playlist') {
      final userPlaylists = ref.read(userPlaylistsProvider);
      final playlist = userPlaylists.firstWhere(
        (p) => p.id == item.id,
        orElse: () => CustomPlaylist(id: '', name: '', items: []),
      );

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PlaylistDetailScreen(
            id: item.id,
            type: 'playlist',
            initialSongs: playlist.items,
            initialTitle: item.title,
            initialSubtitle: 'Custom Playlist',
            initialImageUrl: playlist.items.isNotEmpty
                ? playlist.items.first.imageUrl
                : '',
          ),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlaylistDetailScreen(id: item.id, type: item.type),
      ),
    );
  }

  void _showCreatePlaylistDialog(BuildContext context, WidgetRef ref) {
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
              filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: kColorDarkBrown.withOpacity(0.7),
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
                                const SnackBar(
                                  content: Text('Playlist created'),
                                  backgroundColor: kColorDarkBrown,
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEAB32A),
                            foregroundColor: kColorDarkBrown,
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

  void _showRenamePlaylistDialog(
    BuildContext context,
    WidgetRef ref,
    JioSaavnItem playlist,
  ) {
    final controller = TextEditingController(text: playlist.title);
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: kColorDarkBrown.withOpacity(0.7),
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
                      'Rename Playlist',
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
                        hintText: 'Enter new name',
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
                                  .renamePlaylist(playlist.id, name);
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Renamed to "$name"'),
                                  backgroundColor: kColorDarkBrown,
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEAB32A),
                            foregroundColor: kColorDarkBrown,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Save'),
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

  void _showDeleteConfirmDialog(
    BuildContext context,
    WidgetRef ref,
    JioSaavnItem playlist,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: kColorDarkBrown.withOpacity(0.7),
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
                      'Delete Playlist?',
                      style: TextStyle(
                        color: Color(0xFFFF4D4D), // Red for danger
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Are you sure you want to delete "${playlist.title}"? This action cannot be undone.',
                      style: const TextStyle(color: Colors.white70),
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
                            ref
                                .read(userPlaylistsProvider.notifier)
                                .deletePlaylist(playlist.id);
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Deleted "${playlist.title}"'),
                                backgroundColor: kColorDarkBrown,
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF4D4D),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Delete'),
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

class BlinkingDot extends StatefulWidget {
  const BlinkingDot({super.key});

  @override
  State<BlinkingDot> createState() => _BlinkingDotState();
}

class _BlinkingDotState extends State<BlinkingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _controller,
      child: Container(
        width: 10,
        height: 10,
        decoration: const BoxDecoration(
          color: kColorDarkBrown, // Brown blinking dot
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _GlassIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _GlassIconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: const Color(0xFF241C10).withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: const Color(0xFF241C10), size: 24),
          ),
        ),
      ),
    );
  }
}
