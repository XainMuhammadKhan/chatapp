import 'package:chatapp/ViewModel/provider.dart';
import 'package:chatapp/ViewModel/user_List_provider.dart';
import 'package:chatapp/ViewModel/user_profile_provider.dart';
import 'package:chatapp/screens/login_screen.dart';
import 'package:chatapp/utils/colors.dart';
import 'package:chatapp/utils/snackbar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../ViewModel/theme_provider.dart';
import 'package:intl/intl.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  String? lastUserId;
  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    print(profile);
    final notifier = ref.read(profileProvider.notifier);
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser?.uid != lastUserId) {
      lastUserId = currentUser?.uid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          notifier.refresh();
        }
      });
    }
    if (profile.isLoading) {
      return Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final currentThemeMode = ref.watch(themeModeProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        // use theme's AppBarTheme so colors follow light/dark properly
        title: Text(
          "Profile",
          style:
              Theme.of(context).textTheme.titleLarge ??
              TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        actions: [
          // Theme toggle
          IconButton(
            onPressed: () {
              final notifier = ref.read(themeModeProvider.notifier);
              if (currentThemeMode == ThemeMode.dark) {
                notifier.state = ThemeMode.light;
              } else {
                notifier.state = ThemeMode.dark;
              }
            },
            icon: Icon(
              currentThemeMode == ThemeMode.dark
                  ? Icons.wb_sunny_outlined
                  : Icons.nightlight_round,
            ),
          ),
          IconButton(
            onPressed: () => notifier.refresh(),
            icon: Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Center(
          child: Column(
            children: [
              SizedBox(height: 20),
              Stack(
                alignment: Alignment.center,
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundImage: profile.photoUrl != null
                        ? NetworkImage(profile.photoUrl!)
                        : null,
                    child: profile.photoUrl == null
                        ? Icon(Icons.person_2_rounded, size: 30)
                        : null,
                  ),
                  Positioned(
                    bottom: 5,
                    right: 8,
                    child: GestureDetector(
                      onTap: () async {
                        final success = await notifier.updateProfilePicture();
                        if (success && context.mounted) {
                          showAppSnackbar(
                            context: context,
                            type: SnackbarType.success,
                            description:
                                "Profile Picture Updated Successfully!",
                          );
                        } else if (context.mounted) {
                          showAppSnackbar(
                            context: context,
                            type: SnackbarType.error,
                            description: "Failed to Update Profile Picture!",
                          );
                        }
                      },
                      child: CircleAvatar(
                        radius: 13,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: Icon(
                          Icons.camera_alt_rounded,
                          color:
                              Theme.of(context).appBarTheme.foregroundColor ??
                              Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                  if (profile.isUploading)
                    Positioned.fill(
                      child: Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
              SizedBox(height: 5),
              Text(
                profile.name ?? "No Name",
                style:
                    Theme.of(context).textTheme.titleLarge ??
                    TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              Text(
                profile.email ?? "No Email",
                style:
                    Theme.of(context).textTheme.bodyLarge ??
                    TextStyle(fontSize: 16, color: Colors.black54),
              ),
              Text(
                "Joined on ${profile.createdAt != null ? DateFormat('MMM dd, yyyy').format(profile.createdAt!) : 'Not Known'}",
                style:
                    Theme.of(context).textTheme.bodySmall ??
                    TextStyle(fontSize: 14, color: Colors.black45),
              ),
              SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.secondary,
                    elevation: 6,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    shadowColor: Colors.black45,
                  ),
                  icon: const Icon(
                    Icons.exit_to_app_rounded,
                    color: Colors.white,
                  ),
                  label: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      'Logout',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  onPressed: () async {
                    final shouldLogOut = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text("Log Out"),
                        content: Text("Are you sure you want to logout?"),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text("Cancel"),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: Text("Logout"),
                          ),
                        ],
                      ),
                    );
                    if (shouldLogOut == true) {
                      await FirebaseAuth.instance.signOut();
                      if (!mounted) return;
                      ref.invalidate(profileProvider);
                      ref.invalidate(userListProvider);
                      ref.invalidate(requestProvider);
                      ref.invalidate(userProvider);
                      ref.invalidate(filteredUsersProvider);
                      ref.invalidate(searchQueryProvider);
                      ref.invalidate(chatsProvider);
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => LoginScreen()),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
