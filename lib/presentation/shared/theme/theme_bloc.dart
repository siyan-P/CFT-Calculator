import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Events
abstract class ThemeEvent {}

class ThemeInitialized extends ThemeEvent {}

class ThemeChanged extends ThemeEvent {
  final ThemeMode themeMode;
  ThemeChanged(this.themeMode);
}

// States
class ThemeState {
  final ThemeMode themeMode;
  const ThemeState(this.themeMode);
}

@singleton
class ThemeBloc extends Bloc<ThemeEvent, ThemeState> {
  static const String _themeKey = 'theme_mode';

  ThemeBloc() : super(const ThemeState(ThemeMode.system)) {
    on<ThemeInitialized>(_onThemeInitialized);
    on<ThemeChanged>(_onThemeChanged);
  }

  Future<void> _onThemeInitialized(
      ThemeInitialized event, Emitter<ThemeState> emit) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final themeStr = prefs.getString(_themeKey);
      
      ThemeMode mode = ThemeMode.system;
      if (themeStr == 'light') {
        mode = ThemeMode.light;
      } else if (themeStr == 'dark') {
        mode = ThemeMode.dark;
      }
      
      emit(ThemeState(mode));
    } catch (_) {
      emit(const ThemeState(ThemeMode.system));
    }
  }

  Future<void> _onThemeChanged(
      ThemeChanged event, Emitter<ThemeState> emit) async {
    emit(ThemeState(event.themeMode));
    try {
      final prefs = await SharedPreferences.getInstance();
      String val = 'system';
      if (event.themeMode == ThemeMode.light) {
        val = 'light';
      } else if (event.themeMode == ThemeMode.dark) {
        val = 'dark';
      }
      await prefs.setString(_themeKey, val);
    } catch (_) {}
  }
}
