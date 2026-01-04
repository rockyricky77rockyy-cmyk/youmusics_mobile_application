import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youmusics/models/media_items.dart';
import 'package:youmusics/providers/providers.dart';
import 'package:youmusics/screens/playlist_detail_screen.dart';
import 'package:youmusics/widgets/fluid_headphone_loader.dart';

// --- COLOR PALETTE ---
const kColorBackground = Color(0xFFEAB32A);
const kColorCard = Color(0xFFD69E26);
const kColorTextDark = Color(0xFF3E3018);
const kColorTextLight = Color(0xFF6D5D3E);
const kColorDarkBrown = Color(0xFF241C10);

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeDataAsync = ref.watch(homeDataProvider);

    return Scaffold(
      backgroundColor: kColorBackground,
      // No Stack needed here, global shell handles floating UI.
      // But we DO need to keep the padding at the bottom so content isn't hidden.
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(
            bottom: 180,
          ), // Keep space for global floating UI
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Header(),
              const SizedBox(height: 24),
              homeDataAsync.when(
                data: (sections) => _buildContent(context, ref, sections),
                error: (_, __) => const Center(
                  child: Text(
                    "Failed to load",
                    style: TextStyle(color: kColorTextDark),
                  ),
                ),
                loading: () => const Center(child: FluidHeadphoneLoader()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    List<HomeSection> sections,
  ) {
    // 1. Identify specific sections
    final madeForYouSection = sections.firstWhere(
      (s) =>
          s.title.toLowerCase().contains('made for you') ||
          s.title.toLowerCase().contains('mix'),
      orElse: () => HomeSection(title: '', items: []),
    );

    final newReleasesSection = sections.firstWhere(
      (s) => s.title.toLowerCase().contains('new releases'),
      orElse: () => HomeSection(title: 'New Releases', items: []),
    );

    final topChartsSection = sections.firstWhere(
      (s) =>
          s.title.toLowerCase().contains('top charts') ||
          s.title.toLowerCase().contains('top mix'),
      orElse: () => HomeSection(title: 'Top Charts', items: []),
    );

    final freshHitsSection = sections.firstWhere(
      (s) =>
          s.title.toLowerCase().contains('fresh hits') ||
          s.title.toLowerCase().contains('focus'),
      orElse: () => HomeSection(title: 'Fresh Hits', items: []),
    );

    // 2. Filter out already handled sections to avoid duplication
    // User requested: "keep the all sections in the home screen".
    // So we do NOT filter anything.
    final otherSections = sections;

    // Prepare Hero Item Action (First item of Made For You)
    final heroActionItem = madeForYouSection.items.isNotEmpty
        ? madeForYouSection.items.first
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // HERO SECTION (Static Visuals, Dynamic Action)
        _JumpBackInHero(navigationItem: heroActionItem),
        const SizedBox(height: 4),

        // DISCOVER BENTO GRID (Static Visuals, Dynamic Action)
        _DiscoverBentoGrid(
          newReleases: newReleasesSection,
          topCharts: topChartsSection,
          freshHits: freshHitsSection,
        ),
        const SizedBox(height: 4),

        // Render ALL sections as requested
        ...otherSections.map(
          (section) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: _HorizontalSection(
              title: section.title,
              items: section.items,
            ),
          ),
        ),
      ],
    );
  }
}

// --- COMPONENTS ---

class _Header extends StatelessWidget {
  const _Header();

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            _getGreeting(),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: kColorTextDark,
              letterSpacing: -0.5,
            ),
          ),
          const CircleAvatar(
            radius: 22,
            backgroundColor: kColorCard,
            backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=3'),
          ),
        ],
      ),
    );
  }
}

class _HorizontalSection extends ConsumerWidget {
  final String title;
  final List<JioSaavnItem> items;
  const _HorizontalSection({required this.title, required this.items});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            20,
            4,
            20,
            2,
          ), // Tightened top/bottom padding
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: kColorTextDark,
            ),
          ),
        ),
        SizedBox(
          height: 215, // Slightly tighter vertical fit
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 16),
            itemBuilder: (context, index) {
              final item = items[index];
              return _MixCard(item: item, sectionItems: items, index: index);
            },
          ),
        ),
      ],
    );
  }
}

class _MixCard extends ConsumerWidget {
  final JioSaavnItem item;
  final List<JioSaavnItem> sectionItems;
  final int index;

  const _MixCard({
    required this.item,
    required this.sectionItems,
    required this.index,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () {
        // Direct play for songs, navigate for lists
        if (item.type == 'song') {
          ref.read(audioHandlerProvider).playSongQueue(sectionItems, index);
        } else {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  PlaylistDetailScreen(id: item.id, type: item.type),
            ),
          );
        }
      },
      child: SizedBox(
        width: 150,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: kColorCard,
                  borderRadius: BorderRadius.circular(20),
                  image: item.imageUrl.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(item.imageUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: item.imageUrl.isEmpty
                    ? const Icon(
                        Icons.music_note,
                        color: kColorTextLight,
                        size: 40,
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: kColorTextDark,
              ),
            ),
            Text(
              item.subtitle.isNotEmpty ? item.subtitle : 'Chill & Lo-Fi',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: kColorTextLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DiscoverBentoGrid extends StatelessWidget {
  final HomeSection? newReleases;
  final HomeSection? topCharts;
  final HomeSection? freshHits;

  const _DiscoverBentoGrid({this.newReleases, this.topCharts, this.freshHits});

  void _navigateToSection(BuildContext context, HomeSection? section) {
    if (section == null || section.items.isEmpty) return;
    final item = section.items.first;
    // Simple navigation to the first item (likely an album/playlist)
    if (item.type != 'song') {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PlaylistDetailScreen(id: item.id, type: item.type),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Discover",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: kColorTextDark,
            ),
          ),
          const SizedBox(height: 16),
          // Row of 2 squares
          Row(
            children: [
              Expanded(
                child: _BentoCard(
                  title: "New Releases",
                  subtitle: "12 fresh tracks",
                  color: kColorCard,
                  height: 160,
                  onTap: () => _navigateToSection(context, newReleases),
                  // Placeholder for visual - STATIC IMAGE
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: FractionallySizedBox(
                      widthFactor: 0.6,
                      heightFactor: 0.6,
                      child: Container(
                        decoration: const BoxDecoration(
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(12),
                            bottomRight: Radius.circular(16),
                          ),
                          image: DecorationImage(
                            image: NetworkImage(
                              "https://images.unsplash.com/photo-1493225255756-d9584f8606e9?q=80&w=300&auto=format&fit=crop",
                            ),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _BentoCard(
                  title: "Your Top Mix",
                  subtitle: "Based on listening",
                  color: kColorCard,
                  height: 160,
                  onTap: () => _navigateToSection(context, topCharts),
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: FractionallySizedBox(
                      widthFactor: 0.6,
                      heightFactor: 0.6,
                      child: Container(
                        decoration: const BoxDecoration(
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(12),
                            bottomRight: Radius.circular(16),
                          ),
                          image: DecorationImage(
                            image: NetworkImage(
                              "https://images.unsplash.com/photo-1571330735066-03aaa9429d89?q=80&w=300&auto=format&fit=crop",
                            ),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Wide Card
          _BentoCard(
            title: "Focus Flow",
            subtitle: "Instrumental beats for deep work",
            color: kColorCard,
            height: 140,
            isHorizontal: true,
            onTap: () => _navigateToSection(context, freshHits),
            child: Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    "https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?q=80&w=300&auto=format&fit=crop",
                    height: 100,
                    width: 100,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BentoCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color color;
  final double height;
  final Widget? child;
  final bool isHorizontal;
  final VoidCallback? onTap;

  const _BentoCard({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.height,
    this.child,
    this.isHorizontal = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity, // CHANGED: Added width: double.infinity
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          children: [
            if (child != null) Positioned.fill(child: child!),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: isHorizontal
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: kColorTextDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: isHorizontal
                        ? 280
                        : null, // CHANGED: Increased to 280
                    child: Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: kColorTextDark,
                      ),
                    ),
                  ),
                  if (isHorizontal)
                    const Padding(
                      padding: EdgeInsets.only(top: 8.0),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 20,
                        color: kColorTextDark,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JumpBackInHero extends ConsumerWidget {
  final JioSaavnItem? navigationItem;
  const _JumpBackInHero({this.navigationItem});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () {
        if (navigationItem != null) {
          if (navigationItem!.type != 'song') {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PlaylistDetailScreen(
                  id: navigationItem!.id,
                  type: navigationItem!.type,
                ),
              ),
            );
          }
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          height: 200,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: kColorDarkBrown,
            // STATIC IMAGE
            image: const DecorationImage(
              image: NetworkImage(
                "https://images.unsplash.com/photo-1470225620780-dba8ba36b745?q=80&w=800&auto=format&fit=crop",
              ),
              fit: BoxFit.cover,
              opacity: 0.6,
            ),
          ),
          child: Stack(
            children: [
              // Gradient Overlay for text readability
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.4),
                    ], // Fixed deprecation
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      "JUMP BACK IN", // STATIC TEXT
                      style: TextStyle(
                        color: Colors.white.withValues(
                          alpha: 0.9,
                        ), // Fixed deprecation
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Neon Nights", // STATIC TEXT
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              "Synthwave Mix • 42 mins left", // STATIC TEXT
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: Colors.white24,
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
