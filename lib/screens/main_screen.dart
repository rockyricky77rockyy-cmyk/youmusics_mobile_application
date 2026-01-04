import 'package:flutter/material.dart';
import 'package:youmusics/screens/home_screen.dart';
import 'package:youmusics/screens/search_screen.dart';
import 'package:youmusics/screens/library_screen.dart';
import 'package:youmusics/screens/profile_screen.dart';
import 'package:youmusics/screens/stats_screen.dart';
import 'package:youmusics/theme/app_theme.dart';
import 'package:youmusics/widgets/mini_player.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const HomeScreen(),
    const SearchScreen(),
    const LibraryScreen(), // POS 3
    const StatsScreen(), // POS 4
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    // The MainScreen now acts as the "Shell" with a Stack.
    return Scaffold(
      backgroundColor: AppColors.mustardBackground,
      resizeToAvoidBottomInset:
          false, // Prevents keyboard from pushing floating UI up awkwardly
      body: Stack(
        children: [
          // 1. Main Content (Behind the floating UI)
          IndexedStack(index: _currentIndex, children: _screens),

          // 2. Floating UI Elements (Pinned to Bottom)
          Positioned(
            left: 0,
            right: 0,
            bottom: 24, // Margin from bottom
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Mini Player
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0),
                  child: MiniPlayer(),
                ),

                const SizedBox(height: 8),

                // Navigation Bar
                _buildFloatingNavBar(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingNavBar() {
    return Container(
      width: MediaQuery.of(context).size.width * 0.85,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
      decoration: BoxDecoration(
        color: AppColors.darkBrown,
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildNavItem(Icons.home_filled, 0),
          _buildNavItem(Icons.search, 1),
          _buildNavItem(Icons.music_note_rounded, 2),
          _buildNavItem(Icons.bar_chart_rounded, 3),
          _buildNavItem(Icons.person_outline_rounded, 4),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, int index) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected ? Colors.white : Colors.white54,
            size: 26,
          ),
          if (isSelected)
            Container(
              margin: const EdgeInsets.only(top: 4),
              height: 4,
              width: 4,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}
