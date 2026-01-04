import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:youmusics/screens/equalizer_screen.dart';
import 'package:youmusics/services/cache_manager.dart';
import 'package:youmusics/services/persistence_service.dart';
import 'package:youmusics/theme/app_theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final CacheManager _cacheManager = CacheManager();
  final PersistenceService _persistenceService = PersistenceService();

  String _cacheSize = "Calculating...";
  String _lockScreenDesign = "Classic";
  String _notificationBarDesign = "Default";

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final size = await _cacheManager.getCacheSize();
    final lockScreen = await _persistenceService.getLockScreenDesign();
    final notifBar = await _persistenceService.getNotificationBarDesign();

    if (mounted) {
      setState(() {
        _cacheSize = size;
        _lockScreenDesign = lockScreen;
        _notificationBarDesign = notifBar;
      });
    }
  }

  Future<void> _handleClearCache() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.mustardCard,
        title: const Text('Clear Cache?'),
        content: const Text(
          'This will delete temporary files (downloads might be affected if cached).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textDark),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.darkBrown,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Clear',
              style: TextStyle(color: AppColors.mustardBackground),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _cacheManager.clearCache();
      _loadData(); // Audit size again
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Cache cleared')));
      }
    }
  }

  void _showDesignSelector(
    String title,
    String current,
    List<String> options,
    Function(String) onSelect,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent, // Transparent for Glass Effect
      isScrollControlled: true,
      builder: (context) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10), // Blur effect
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.darkBrown.withOpacity(
                0.7,
              ), // Matched MiniPlayer color
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              border: Border(
                top: BorderSide(
                  color: Colors.white.withOpacity(0.1),
                  width: 1,
                ), // Matched border
              ),
              boxShadow: [
                // Added shadow to match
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
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white, // White text for dark background
                  ),
                ),
                const SizedBox(height: 16),
                ...options.map(
                  (option) => ListTile(
                    title: Text(
                      option,
                      style: const TextStyle(
                        color: Colors.white,
                      ), // White list text
                    ),
                    trailing: option == current
                        ? const Icon(
                            Icons.check_circle,
                            color: AppColors.mustardBackground,
                          ) // Gold check
                        : const Icon(
                            Icons.circle_outlined,
                            color: Colors.white54,
                          ),
                    onTap: () {
                      onSelect(option);
                      Navigator.pop(context);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.mustardBackground,
      appBar: AppBar(
        title: Text('Profile', style: textTheme.displayMedium),
        automaticallyImplyLeading: false,
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  _buildSectionHeader(context, 'PREFERENCES'),
                  _buildPreferencesCard(context, textTheme),
                  const SizedBox(height: 24),
                  _buildSectionHeader(context, 'CUSTOMIZATION'),
                  _buildCustomizationCard(context, textTheme),
                  const SizedBox(height: 24),
                  _buildSectionHeader(context, 'ACCOUNT'),
                  _buildAccountCard(context, textTheme),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(left: 8.0, bottom: 8.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.textDark.withOpacity(0.8),
          fontWeight: FontWeight.w700, // Reverted to standard bold
          fontSize: 14, // Reverted size
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildPreferencesCard(BuildContext context, TextTheme textTheme) {
    return Card(
      child: Column(
        children: [
          _buildListTile(
            context,
            icon: Icons.headset_mic_outlined,
            title: 'Audio Quality',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EqualizerScreen()),
              );
            },
          ),
          _buildDivider(),
          _buildListTile(
            context,
            icon: Icons.download_outlined,
            title: 'Downloads & Cache',
            trailingText: _cacheSize,
            onTap: _handleClearCache,
          ),
          _buildDivider(),
          _buildListTile(
            context,
            icon: Icons.notifications_outlined,
            title: 'Notifications',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Notifications settings updated (Simulation)'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCustomizationCard(BuildContext context, TextTheme textTheme) {
    return Card(
      child: Column(
        children: [
          _buildListTile(
            context,
            icon: Icons.screen_lock_portrait_outlined,
            title: 'Lock Screen Design',
            trailingText: _lockScreenDesign,
            onTap: () {
              _showDesignSelector(
                'Lock Screen Design',
                _lockScreenDesign,
                ['Classic', 'Modern', 'Canvas'],
                (val) {
                  setState(() => _lockScreenDesign = val);
                  _persistenceService.setLockScreenDesign(val);
                },
              );
            },
          ),
          _buildDivider(),
          _buildListTile(
            context,
            icon: Icons.view_sidebar_outlined,
            title: 'Notification Bar Design',
            trailingText: _notificationBarDesign,
            onTap: () {
              _showDesignSelector(
                'Notification Bar Design',
                _notificationBarDesign,
                ['Default', 'Compact', 'Expanded'],
                (val) {
                  setState(() => _notificationBarDesign = val);
                  _persistenceService.setNotificationBarDesign(val);
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard(BuildContext context, TextTheme textTheme) {
    return Card(
      child: Column(
        children: [
          _buildListTile(
            context,
            icon: Icons.shield_outlined,
            title: 'Privacy & Social',
            onTap: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildListTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? trailingText,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.textDark.withOpacity(0.05),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: AppColors.textDark,
          size: 20,
        ), // Reverted icon size
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15, // Reverted font size
          color: AppColors.textDark,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: Text(
                trailingText,
                style: const TextStyle(
                  color: AppColors.textLight,
                  fontSize: 13, // Reverted trailing text size
                ),
              ),
            ),
          const Icon(
            Icons.arrow_forward_ios,
            size: 14,
            color: AppColors.textDark,
          ),
        ],
      ),
      onTap: onTap,
    );
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 60,
      endIndent: 20,
      color: AppColors.textLight.withOpacity(0.1),
    );
  }
}
