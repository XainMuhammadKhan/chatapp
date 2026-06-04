import 'package:chatapp/screens/chat_list_screen.dart';
import 'package:chatapp/screens/chat_screen.dart';
import 'package:chatapp/screens/profile_screen.dart';
import 'package:chatapp/screens/users_screen.dart';
import 'package:floating_bottom_navigation_bar/floating_bottom_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../utils/colors.dart';
import '../ViewModel/theme_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final _currentIndex = ref.watch(homeIndexProvider);

    final List<Widget> _pages = const [
      ChatListScreen(),
      UsersScreen(),
      ProfileScreen(),
    ];

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final background = isDark ? AppColors.whatsAppDark : AppColors.whatsAppMid;
    final selectedBg = isDark ? AppColors.surfaceDark : AppColors.surface;
    final selectedColor = isDark
        ? AppColors.whatsAppLight
        : AppColors.whatsAppDark;
    final unselectedColor = isDark
        ? AppColors.textOnDark.withOpacity(0.7)
        : Theme.of(context).textTheme.bodySmall?.color ?? Colors.white70;

    return Scaffold(
      backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surface,
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: SafeArea(
        bottom: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
          child: FloatingNavbar(
            items: [
              FloatingNavbarItem(
                icon: Icons.chat_bubble_outline_rounded,
                title: "Chats",
              ),
              FloatingNavbarItem(
                icon: Icons.people_outline_rounded,
                title: "Users",
              ),
              FloatingNavbarItem(
                icon: Icons.person_outline_rounded,
                title: "Profile",
              ),
            ],
            currentIndex: _currentIndex,
            onTap: (int idx) =>
                ref.read(homeIndexProvider.notifier).state = idx,
            backgroundColor: background,
            selectedBackgroundColor: selectedBg,
            selectedItemColor: selectedColor,
            unselectedItemColor: unselectedColor,
            iconSize: 20.0,
            fontSize: 7.0,
            borderRadius: 12.0,
            itemBorderRadius: 8.0,
            margin: EdgeInsets.zero,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            elevation: 8.0,
          ),
        ),
      ),
    );
  }
}
