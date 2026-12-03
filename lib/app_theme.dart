import 'package:flutter/material.dart';

const Color kGold = Color(0xFFFF5500);
const Color kTeal = Color(0xFF00C896);
const Color kGreen = Color(0xFF00C896);
const Color kBlue = Color(0xFF38BDF8);
const Color kAzure = Color(0xFF38BDF8);
const Color kRed = Color(0xFFF87171);
const Color kAmber = Color(0xFFFFD580);
const Color kPurple = Color(0xFFA78BFA);
const Color pGold = Color(0xFFFF5500);
const Color pEmerald = Color(0xFF00C896);
const Color pAzure = Color(0xFF38BDF8);
const Color pBg = Color(0xFF06060F);

const cBg = Color(0xFF080810);
const cGold = Color(0xFFFF5500);
const cGold2 = Color(0xFFFF8844);
const cGold3 = Color(0xFFB8861E);
const cEmerald = Color(0xFF2ECC71);
const cAzure = Color(0xFF38BDF8);
const cRose = Color(0xFFE74C3C);
const cCard = Color(0x14FFFFFF);
const cCardBorder = Color(0x18FFFFFF);
const cText = Color(0xFFF0F0F5);
const cSub = Color(0xFF9898AC);
const cSub2 = Color(0xFF808096);

const kMuted = cSub;

class ThemeColors {
  const ThemeColors({
    required this.bg,
    required this.card,
    this.elevated = const Color(0xFF1C1C1E),
    required this.border,
    required this.divider,
    required this.navBg,
    required this.text1,
    required this.text2,
    required this.text3,
    required this.text4,
    required this.gold,
    required this.teal,
    required this.blue,
    required this.red,
    required this.green,
    required this.isDark,
  });

  final Color bg;
  final Color card;
  final Color elevated;
  final Color border;
  final Color divider;
  final Color navBg;
  final Color text1;
  final Color text2;
  final Color text3;
  final Color text4;
  final Color gold;
  final Color teal;
  final Color blue;
  final Color red;
  final Color green;
  final bool isDark;
}

const ThemeColors oledLightTheme = ThemeColors(
  isDark: false,
  bg: Color(0xFFF2F2F7),
  card: Color(0xFFFFFFFF),
  elevated: Color(0xFFE5E5EA),
  border: Color(0x1F000000),
  divider: Color(0x1F000000),
  navBg: Color(0xFFF9F9FB),
  text1: Color(0xFF000000),
  text2: Color(0xFF3C3C43),
  text3: Color(0xFF6C6C70),
  text4: Color(0xFF8E8E93),
  gold: Color(0xFFD49218),
  teal: Color(0xFF0D9488),
  blue: Color(0xFF0284C7),
  red: Color(0xFFFF3B30),
  green: Color(0xFF0D9488),
);

const ThemeColors oledDarkTheme = ThemeColors(
  isDark: true,
  bg: Color(0xFF000000),
  card: Color(0xFF111214),
  elevated: Color(0xFF1C1C1E),
  border: Color(0x17FFFFFF),
  divider: Color(0x17FFFFFF),
  navBg: Color(0xFF0A0A0C),
  text1: Color(0xFFF5F5F7),
  text2: Color(0xFFAEAEB2),
  text3: Color(0xFF8E8E93),
  text4: Color(0xFF5A5A5E),
  gold: Color(0xFFF5B642),
  teal: Color(0xFF32D9B6),
  blue: Color(0xFF38BDF8),
  red: Color(0xFFFF453A),
  green: Color(0xFF32D9B6),
);

ThemeColors getTheme() {
  final hour = DateTime.now().hour;
  final isDay = hour >= 6 && hour < 20;
  return isDay ? oledLightTheme : oledDarkTheme;
}

class AppColors {
  final ThemeColors theme;

  AppColors(this.theme);

  Color get bg => theme.bg;
  Color get card => theme.card;
  Color get cardBorder => theme.border;
  Color get cardSolid => theme.card;
  Color get elevated => theme.elevated;
  Color get gold => theme.teal;
  Color get gold2 => theme.gold;
  Color get gold3 => theme.teal.withValues(alpha: 0.14);
  Color get emerald => theme.teal;
  Color get emerald2 => theme.teal.withValues(alpha: 0.12);
  Color get red => theme.red;
  Color get red2 => theme.red.withValues(alpha: 0.12);
  Color get text1 => theme.text1;
  Color get text2 => theme.text2;
  Color get text3 => theme.text3;
  Color get text4 => theme.text4;
  Color get track => theme.elevated;
  Color get pink => theme.teal;

  // ── Unified Workout & Surface Tokens ──
  Color get auroraText => theme.text1;
  Color get auroraTextSec => theme.text2;
  Color get auroraTextMuted => theme.text3;
  Color get auroraTeal => theme.teal;
  Color get auroraTealSoft => theme.teal.withValues(alpha: 0.15);
  Color get solarGold => theme.gold;
  Color get solarGoldSoft => theme.gold.withValues(alpha: 0.14);
  Color get auroraCoral => theme.red;
  Color get glassSurface => theme.card;
  Color get glassBorder => theme.border;
  Color get glassBorderBottom => theme.border;
  Color get voidBg => theme.bg;

  List<BoxShadow>? get shadow => null;
}