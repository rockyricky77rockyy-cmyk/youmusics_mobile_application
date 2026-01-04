import 'package:flutter/material.dart';
import 'package:youmusics/theme/app_theme.dart';
import 'package:youmusics/screens/equalizer_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text('Settings', style: textTheme.displayMedium)),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader(context, 'PREFERENCES'),
              _buildPreferenceList(context, textTheme),
              const SizedBox(height: 30),
              _buildSectionHeader(context, 'ACCOUNT'),
              _buildAccountList(context, textTheme),
              // DEFINITIVE FIX: Re-added the necessary bottom padding
              const SizedBox(height: 150),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.textDark.withAlpha(178),
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  Widget _buildPreferenceList(BuildContext context, TextTheme textTheme) {
    return Card(
      color: AppColors.mustardCard,
      child: Column(
        children: [
          _buildPrefItem(
            context,
            Icons.headset_outlined,
            'Audio Quality',
            textTheme,
            () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EqualizerScreen()),
              );
            },
          ),
          _buildDivider(),
          _buildPrefItem(
            context,
            Icons.download_outlined,
            'Downloads & Cache',
            textTheme,
            () {},
          ),
          _buildDivider(),
          _buildPrefItem(
            context,
            Icons.notifications_outlined,
            'Notifications',
            textTheme,
            () {},
          ),
        ],
      ),
    );
  }

  Widget _buildAccountList(BuildContext context, TextTheme textTheme) {
    return Card(
      color: AppColors.mustardCard,
      child: Column(
        children: [
          _buildPrefItem(
            context,
            Icons.shield_outlined,
            'Privacy & Social',
            textTheme,
            () {},
          ),
          _buildDivider(),
          _buildPrefItem(
            context,
            Icons.logout,
            'Log Out',
            textTheme,
            () {},
            isLogout: true,
          ),
        ],
      ),
    );
  }

  Widget _buildPrefItem(
    BuildContext context,
    IconData icon,
    String title,
    TextTheme textTheme,
    VoidCallback onTap, {
    bool isLogout = false,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.textDark),
      title: Text(
        title,
        style: textTheme.labelLarge?.copyWith(
          color: isLogout ? Colors.red.shade800 : AppColors.textDark,
        ),
      ),
      trailing: isLogout
          ? null
          : const Icon(
              Icons.arrow_forward_ios,
              color: AppColors.textDark,
              size: 16,
            ),
      onTap: onTap,
    );
  }

  Widget _buildDivider() => const Divider(
    height: 1,
    color: AppColors.textDark,
    indent: 16,
    endIndent: 16,
  );
}
