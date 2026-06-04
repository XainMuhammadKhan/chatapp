import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

// Keep the selected bottom tab index in a provider so theme/app rebuilds don't reset it
final homeIndexProvider = StateProvider<int>((ref) => 0);
