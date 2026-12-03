# Design Doc: Muttaqin UI Unification, Layout/Psychology Fixes & Modularization

* **Author:** Rayees (`rayees3042`)
* **Date:** 2026-12-03
* **Status:** Draft for EGM Goldfish Review
* **Source Brief:** [concepts_brief.md](./concepts_brief.md)

---

## 1. Problem Statement & Goals

Muttaqin (`c:\Users\mraye\Desktop\success`) currently suffers from four compounding issues:
1. **Visual & Typographic Inconsistency:** Each of the 5 tabs uses a different background (pure black, navy, purple-navy), 6+ competing accent colors (gold, mint, orange, blue, red, green), inconsistent headers (34px large title on `Goals`, small label on `Income`, 2-line wrapped `"Habits & Momentum"` on `Habits`), mixed emoji + line icons, and a serif font for `"Rajab 1448 AH"` on `Income`.
2. **Layout & Truncation Bugs:**
   - Clipped username (`rayees3042`) at the top of `TodayScreen` caused by `ShaderMask` + `maxLines: 1` + tight `letterSpacing`.
   - Content bleeding under the Android status bar when scrolling (missing `SafeArea` top protection).
   - Truncated labels (`"INCOME ALLOCATI..."`, `"PATH TO ₹3,00,00..."`, `"Guilt-free F..."`, `"Steady Momen..."`, `"Read 1 page of ..."`, cut-off `Isha` in `Habits` prayer row, 2-line wrap on `"Day 1 (Clean)"`).
   - Bottom-right `+ Log` FAB overlapping `Income` Allocate buttons and milestone values at the bottom of scroll.
   - `WorkoutScreen` looking AI-generated with `RadialGradient` backdrops, `LinearGradient` stat boxes, and glowing neon borders.
3. **Psychological & Readability Friction:**
   - Clean Streaks pre-ticked green on Day 1 without user action.
   - `"2 / 100"` Daily Momentum score unclear (100 of what?).
   - Prayer count mismatch (`"5 Ahead"` on `Today` vs `"0/5 (Fard)"` on `Habits` while counting 6 prayers including `Tahajjud`).
   - Low-contrast muted grey text (`₹0`, `"Daily"`), small `11–12px` body copy, small water `-`/`+` tap targets, and unclear `"gl"` unit.
4. **Structural Monolith & Dead Code:**
   - `lib/main.dart` is 23,761 lines, mixing models, themes, and 4+ screens.
   - Unused `GoalsScreen` in `lib/main.dart` duplicates `LifePlanScreen` and collides on `weekly_scorecard_...`.

### In-Scope Goals
- Unify all 5 tabs on the `Goals` (`LifePlanScreen`) OLED theme:
  - **Dark:** `#000000` canvas, `#111214` grouped card, `#1C1C1E` elevated controls, `0x17FFFFFF` (`0.5px`) hairline border, `#F5F5F7` / `#AEAEB2` / `#8E8E93` text, `#32D9B6` primary accent, `#FF453A` destructive only (plus `#F5B642` amber reserved strictly for `Delivered Proof`).
  - **Light:** `#F2F2F7` canvas, `#FFFFFF` grouped card, `#E5E5EA` elevated controls, `0x1F000000` (`0.5px`) hairline border, `#000000` / `#6C6C70` / `#8E8E93` text.
- Fix every layout, truncation, icon, font, prayer-count, and readability bug listed above while keeping the `+ Log` FAB in the bottom-right thumb zone (increasing scroll bottom padding so nothing is covered).
- Make Clean Streaks opt-in daily (`Tap to confirm clean day` instead of auto-green on Day 1).
- Keep `Goals` (`LifePlanScreen`) as a 2-way `Parked | Action` toggle with lightweight `Act` / `Buy` tags inside `Action`.
- Remove dead `GoalsScreen` from `lib/main.dart` and extract `lib/main.dart` into clean modules (`lib/theme/`, `lib/models/`, `lib/widgets/`, `lib/screens/`).

### Out-of-Scope Non-Goals
- Renaming or migrating existing `SharedPreferences` or `MethodChannel('rayees.history/storage')` keys (all `users/rayees3042` Firestore sync data must remain 100% compatible).
- Changing prayer-time calculation math or workout split data.

---

## 2. Unified Design System (`lib/app_theme.dart`)

`ThemeColors` (keeping `lib/app_theme.dart` at its existing path to avoid breaking imports) becomes the single source of truth for all 5 tabs:
- Keep existing fields (`bg`, `card`, `border`, `divider`, `navBg`, `text1`, `text2`, `text3`, `text4`, `gold`, `teal`, `blue`, `red`, `green`, `isDark`) and add `elevated`:
  - `bg`: `#000000` (dark) / `#F2F2F7` (light)
  - `card`: `#111214` (dark) / `#FFFFFF` (light)
  - `elevated`: `#1C1C1E` (dark) / `#E5E5EA` (light)
  - `border`: `Color(0x17FFFFFF)` (dark) / `Color(0x1F000000)` (light)
  - `divider`: `Color(0x17FFFFFF)` (dark) / `Color(0x1F000000)` (light)
  - `navBg`: `#0A0A0C` (dark) / `#F9F9FB` (light)
  - `text1`: `#F5F5F7` (dark) / `#000000` (light)
  - `text2`: `#AEAEB2` (dark) / `#3C3C43` (light) — raised contrast for readable amounts & sublabels
  - `text3`: `#8E8E93` (dark) / `#6C6C70` (light)
  - `teal`: `#32D9B6` (dark) / `#0D9488` (light)
  - `red`: `#FF453A` (destructive only)
- Update `AppColors` (`lib/app_theme.dart`) to delegate `bg`, `card`, `cardBorder`, `text1`, `text2`, `text3`, `emerald`, `red` directly to `theme` (`ThemeColors`), removing hardcoded `#0A0A0F` / `aurora*` drift.
- Update `_appTheme()` in `lib/main.dart` to use `ThemeColors` tokens (`#000000` / `#F2F2F7` scaffold) and remove unused duplicate `_dayTheme()` / `_nightTheme()`.
- **Typography:** Unified sans-serif (`AppFonts.text` / `AppFonts.display`) — replace `AppFonts.arabic(...)` on `IncomeScreen`'s `_hijriApprox()` date with `AppFonts.text`. Minimum `13px` for primary body/subtext, `11–12px` for uppercase section labels.
- **Icons:** Replace emoji icons (`🌱`, `💼`, `🔥`, etc.) in headers/cards with crisp Material rounded vector icons (`Icons.*_rounded`).
- **Headers:** Every tab uses `SafeArea(bottom: false)` + consistent top header (`34px` `w800` `-0.68` tracking) so nothing clips or scrolls under the status bar.

---

## 3. Screen-by-Screen Detailed Changes

### 3.1 `TodayScreen`
- **Username Header (`_buildHeader`):** Remove `ShaderMask`; render `displayUserName` in `text1` (`#F5F5F7` / `#000000`) at `28px` `w800`, `height: 1.2`, `maxLines: 2`, `softWrap: true` so ascenders never clip.
- **Prayer Count Consistency:** Show `X/5 Fard` for the 5 obligatory prayers (`5 Ahead` / `X/5 Done`), with `Tahajjud` clearly labeled `Sunnah · Optional` below and excluded from Fard counts and `_getNextPrayer()`.
- **Daily Momentum Card:** Show `X / Y` (`Z%`) where `X = fardDone + tasksDone + (water >= 8 ? 1 : 0)` and `Y = 5 + visibleTasks + 1`, with subtitle `"$X of $Y daily goals done"` and centered 360° ring.
- **Water Intake:** Increase `-` / `+` buttons to `44×44` tap targets, use `250ml/glass` consistently, and display `"glasses"` instead of `"gl"`.
- **Clean Streaks:** Stop forcing `effectiveStreak = 1` when `allClean && maxStreak == 0`, and start each day unconfirmed (`"Tap to confirm"` in neutral `text2`) via per-date `clean_confirmed_<key>_<dateKey>` keys, while preserving `hab_no_fap`, `hab_no_bad_habits`, `hab_no_fastfood`, `*_last_reset`, and `*_days_clean` for PDF reporting and `HabitsScreen`. Keep `"Day X"` on one line without wrapping `"Day 1 (Clean)"`.
- **OLED Surface Unification:** Replace `_GlassCard` blurs/glows with `OledGroupedCard` (`#111214` / `#FFFFFF`, `0.5px` hairline border).

### 3.2 `HabitsScreen`
- **Header:** Single-line title `"Habits"` (`34px` `w800`) + `"30-DAY LOG & AUDIT"` subtitle + `Report` PDF button in `SafeArea`.
- **Prayers Row:** Ensure all 5 Fard prayers (`Fajr`, `Dhuhr`, `Asr`, `Maghrib`, `Isha`) fit cleanly across 5 equal `Expanded` columns without clipping `Isha`, plus `Tahajjud` row below, with consistent `X/5 Fard` counter.
- **Tasks & Momentum:** Replace hardcoded `'9 core goals'` with dynamic total, and switch Tasks from cramped 2-column pills to a full-width grouped list inside `OledGroupedCard` with `0.5px` dividers so full task titles are readable.
- **Water Card:** Fix `260` -> `250` ml/glass and display `"glasses"` instead of `"gl"` on summary and chunk pills.

### 3.3 `WorkoutScreen`
- **Remove AI-Glow Aesthetic:** Delete `Positioned.fill` `RadialGradient`, `LinearGradient` stat cards, and glowing borders.
- **OLED Grouped Design:** Use `#000000` / `#F2F2F7` background, `#111214` / `#FFFFFF` grouped exercise list with `0.5px` dividers, flat `#1C1C1E` / `#E5E5EA` summary strip, and `#32D9B6` `Start Workout` button.

### 3.4 `IncomeScreen`
- **Keep `+ Log` FAB Position:** Keep the bottom-right `+ Log` FAB for thumb reachability, and increase bottom `ListView` / `SingleChildScrollView` padding to `130px` so Allocate buttons and milestone values scroll cleanly above the FAB.
- **Fix Truncation & Typography:** Use `AppFonts.text` (no `AppFonts.arabic`) for `_hijriApprox()`, and ensure `"INCOME ALLOCATION"`, `"PATH TO ₹3,00,000/MO"`, `"Guilt-free Fun"`, and `"Steady Momentum"` never truncate with `...` (use `softWrap: true` / responsive layout). Raise contrast on `₹0` labels from `text3` to `text2`.

### 3.5 `LifePlanScreen` (`Goals` Tab)
- Keep the 2-way `Parked | Action` toggle.
- Add optional `kind` field on `LifeGoal` (`'act'` | `'buy'`, defaulting to `'act'` for existing JSON; preserved when moving between `Parked` and `Action`; toggleable in `_showAddGoalSheet` and on existing `Action` rows via a subtle `Act`/`Buy` pill).
- Update section helper text: `Parked` = brain dump & out-of-control thoughts; `Action` = things to buy or act on.

---

## 4. Modularization Plan (Strangler Fig Extraction)

1. Remove dead `GoalsScreen` (`lib/main.dart:6905-7541`) to resolve the `weekly_scorecard_` collision.
2. Unify `ThemeColors` & `AppColors` in `lib/app_theme.dart` and remove duplicate `_dayTheme()`, `_nightTheme()` from `lib/main.dart`.
3. Extract shared `OledGroupedCard` widget (`lib/widgets/oled_grouped_card.dart`) and expose `arabicNames` + `hideBottomNavNotifier` cleanly from top-level helpers (`lib/core/islamic_data.dart` / `AppNavController`) before splitting screens.
4. Extract `IncomeScreen`, `WorkoutScreen`, `HabitsScreen`, and `TodayScreen` into `lib/screens/` with `flutter analyze` passing after each step.

---

## 5. Alternatives Considered

- **3-segment toggle (`Parked | Act | Buy`) on Goals:** Rejected by user in favor of `Parked | Action` with lightweight `Act`/`Buy` tags inside `Action`.
- **Moving `+ Log` FAB to Income top header:** Rejected by user to preserve one-handed bottom-right thumb reachability; solved via `130px` bottom scroll clearance instead.

---

## 6. Verification Plan

1. Run `egm-review` Goldfish critique on this `design_doc.md` and resolve any blocking issues.
2. Run `flutter analyze` -> 0 errors after each refactoring/UI step.
3. Build release APK via GitHub Actions and push to `/sdcard/Download/muttaqin-release.apk` on the connected POCO device.
