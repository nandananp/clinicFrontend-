import 'package:flutter/material.dart';
import 'theme_controller.dart';

/// Centralized color constants for the Clinic Management application.
/// All colors are derived from the approved design palette.
class AppColors {
  AppColors._();

  static bool get _dark => ThemeController.isDark.value;
  static bool get isDark => _dark;

  // ─── Primary Colors ───────────────────────────────────────────────
  static Color get primary => _dark
      ? const Color(0xFF63C7BE)
      : const Color(0xFF369D96);
  static Color get primaryLight => _dark
      ? const Color(0xFF82D8D0)
      : const Color(0xFF4DB8B0);
  static Color get primaryDark => _dark
      ? const Color(0xFF3DA79E)
      : const Color(0xFF2A7D77);
  static Color get primarySurface => _dark
      ? const Color(0xFF203C3D)
      : const Color(0xFFE8F5F4);

  // ─── Text Colors ──────────────────────────────────────────────────
  static Color get heading => _dark
      ? const Color(0xFFE4EEF2)
      : const Color(0xFF123D50);
  static Color get textPrimary => _dark
      ? const Color(0xFFD9E3E8)
      : const Color(0xFF17212B);
  static Color get textSecondary => _dark
      ? const Color(0xFFAAB9C2)
      : const Color(0xFF6B7B8D);
  static Color get textLight => _dark
      ? const Color(0xFF90A2AD)
      : const Color(0xFF9CA3AF);
  static Color get textOnPrimary => _dark
      ? const Color(0xFF102326)
      : const Color(0xFFFFFFFF);

  // ─── Background Colors ────────────────────────────────────────────
  static Color get background => _dark
      ? const Color(0xFF10171C)
      : const Color(0xFFF5F7F9);
  static Color get surface => _dark
      ? const Color(0xFF1B272F)
      : const Color(0xFFFFFFFF);
  static Color get cardBackground => surface;
  static Color get inputBackground => _dark
      ? const Color(0xFF24323B)
      : const Color(0xFFF0F2F5);

  // ─── Sidebar Colors ───────────────────────────────────────────────
  static Color get sidebar => _dark
      ? const Color(0xFF0B1115)
      : const Color(0xFF123C4F);
  static Color get sidebarDark => _dark
      ? const Color(0xFF080D10)
      : const Color(0xFF0D2E3D);
  static Color get sidebarActive => primary;
  static Color get sidebarText => _dark
      ? const Color(0xFFC1CFD6)
      : const Color(0xFFB8C7D4);
  static Color get sidebarTextActive => const Color(0xFFFFFFFF);
  static Color get sidebarHover => _dark
      ? const Color(0xFF1B2A32)
      : const Color(0xFF1A5268);

  // ─── Status Colors ────────────────────────────────────────────────
  static const Color success = Color(0xFF22C55E);
  static Color get successLight => _dark
      ? const Color(0xFF1B3A2B)
      : const Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFF59E0B);
  static Color get warningLight => _dark
      ? const Color(0xFF3D321B)
      : const Color(0xFFFEF3C7);
  static const Color error = Color(0xFFEF4444);
  static Color get errorLight => _dark
      ? const Color(0xFF402426)
      : const Color(0xFFFEE2E2);
  static const Color info = Color(0xFF3B82F6);
  static Color get infoLight => _dark
      ? const Color(0xFF1D3348)
      : const Color(0xFFDBEAFE);

  // ─── Border & Divider ─────────────────────────────────────────────
  static Color get border => _dark
      ? const Color(0xFF34434C)
      : const Color(0xFFE5E7EB);
  static Color get borderLight => _dark
      ? const Color(0xFF2A3840)
      : const Color(0xFFF0F0F0);
  static Color get divider => borderLight;

  // ─── Neutral ──────────────────────────────────────────────────────
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static Color get grey50 => _dark
      ? const Color(0xFF1B272F)
      : const Color(0xFFF9FAFB);
  static Color get grey100 => _dark
      ? const Color(0xFF24323B)
      : const Color(0xFFF3F4F6);
  static Color get grey200 => _dark
      ? const Color(0xFF2A3942)
      : const Color(0xFFE5E7EB);
  static Color get grey300 => _dark
      ? const Color(0xFF3A4A54)
      : const Color(0xFFD1D5DB);
  static Color get grey400 => _dark
      ? const Color(0xFF71838D)
      : const Color(0xFF9CA3AF);
  static Color get grey500 => _dark
      ? const Color(0xFFAAB9C2)
      : const Color(0xFF6B7280);
}
