# Muttaqin UI Unification & Monolith Modularization

* **Author:** Rayees (`rayees3042`)
* **Date:** 2026-12-03

## Overview

Unify the Muttaqin Flutter app (`c:\Users\mraye\Desktop\success`) around the `Goals` (`LifePlanScreen`) OLED grouped-card visual system (`#000000` canvas, `#111214` grouped surface, `#1C1C1E` elevated controls, `0.5px` hairline borders, `#32D9B6` accent), fix the clipped username header on `TodayScreen`, redesign `WorkoutScreen` to remove the AI-generated glow/gradient aesthetic, remove the unused duplicate `GoalsScreen` in `lib/main.dart` while keeping `LifePlanScreen` as a fast brain-dump (`Parked`) & things-to-buy/act-on (`Action`) matrix, clarify `Today` (live daily execution) vs. `Habits` (30-day historical log & audit), and modularize the 23,761-line `lib/main.dart` monolith.

## Analysis

### 1. Design & Ergonomics (`egm-design`)
* **Single Source of Visual Truth:** Adopt `LifePlanScreen`'s exact dark/light palette (`#000000` / `#111214` / `#1C1C1E` dark; `#F2F2F7` / `#FFFFFF` / `#E5E5EA` light; `0.5px` hairline borders; `#32D9B6` primary accent; `#FF453A` destructive). Replace `_GlassCard` blurs, `RadialGradient` backdrops, and `BoxShadow` glows across `TodayScreen`, `HabitsScreen`, `WorkoutScreen`, and `IncomeScreen` with flat grouped containers and `0.5px` internal `Divider`s.
* **TodayScreen Clipped Username Fix (`lib/main.dart:4724-4789`):** `_buildHeader()` wraps `Text(displayUserName)` in a `ShaderMask` with `AppFonts.display(fontSize: 25, letterSpacing: -0.5)` and `maxLines: 1` inside an `Expanded` squeezed by two `42x42` circular buttons, causing vertical glyph clipping and truncation. Removing `ShaderMask` and rendering `displayUserName` cleanly in `#F5F5F7` / `#000000` with `height: 1.15`, `softWrap: true`, and `maxLines: 2` resolves the clipping.
* **WorkoutScreen Anti-Glow Redesign (`lib/main.dart:11564-11950`):** Remove `Positioned.fill` `RadialGradient` (`#12122A` -> `#0B0B14`) and `_StatCardWidget` `LinearGradient`s. Replace floating glowing exercise cards with a single `OledGroupedCard` with `0.5px` hairline dividers between exercise rows and `#32D9B6` primary CTA.

### 2. Codebase Details (`egm-codebase-details`)
* **Theme Fragmentation:** `lib/app_theme.dart` (`#080810`), `_appTheme()` in `lib/main.dart:332-384` (`#1C1C2E`), duplicate `_dayTheme()` / `_nightTheme()` (`lib/main.dart:973-1011`), and hardcoded `#000000` / `#111214` in `LifePlanScreen` all diverge. Consolidating into `ThemeColors` in `lib/app_theme.dart` removes drift.
* **Dead/Duplicate `GoalsScreen` & Key Collision (`lib/main.dart:6905+`):** `MainScreen` (`lib/main.dart:1394`) renders `LifePlanScreen` for tab index 4 (`Goals`), leaving `GoalsScreen` unreferenced while both read/write `'weekly_scorecard_$_currentWeekKey'` with different 5-item checklists. Removing `GoalsScreen` eliminates the dead code and schema conflict.
* **Persistence Coupling:** `MainScreen` uses `MethodChannel('rayees.history/storage')` for `history_v2`, `income_log_v1`, `expense_log_v1`, and `water_$date`, while `LifePlanScreen`, `TodayScreen`, and `HabitsScreen` use `SharedPreferences`. Modularization must preserve exact storage keys and `FirebaseSyncService.instance.scheduleAutoSyncUp()` triggers.

### 3. Zoom-Out & Product Architecture (`egm-zoom-out`)
* **Clear 5-Tab Mental Model:**
  1. **Today (`TodayScreen`):** Live daily execution ("What do I do *right now* today?").
  2. **Habits (`HabitsScreen`):** 30-day historical log & audit ("How did I perform, and what needs auditing?").
  3. **Workout (`WorkoutScreen`):** Training split + rep/rest timer execution.
  4. **Income (`IncomeScreen`):** Cash flow, expenses, and 15% debt allocation.
  5. **Goals (`LifePlanScreen`):** Mind matrix — brain dump (`Parked`) vs. things to buy/act on (`Action`) + Weekly Outcome Scorecard.

### 4. Comprehension & Clarity (`egm-comprehension`)
* **`LifePlanScreen` Brain-Dump & Buy/Act Matrix:** Keep the 2-segment control (`Parked` | `Action`) and add an optional lightweight `Act` / `Buy` tag (backward-compatible `kind` field defaulting to `'act'`) so brain-dump capture into `Parked` stays zero-friction while `Action` cleanly separates things to buy from things to do.
* **`HabitsScreen` Framing:** Frame `HabitsScreen` explicitly as a **30-Day Log & Audit** so it stops feeling like a duplicate of `Today`.

### 5. Inventive Contradictions & Trade-offs (`egm-inventive-catalyst`)
* **Rich Daily Density vs. Minimalist OLED Calm:** Group related daily controls into 3–4 `OledGroupedCard` sections separated by `0.5px` internal hairlines—preserving all data while cutting visual noise.
* **Brain-Dump Speed vs. Structured Action Matrix:** Allow zero-metadata capture in `Parked`, with optional 1-tap `Act` / `Buy` tagging in `Action`.
* **Safe Modularization of 23,761 Lines:** Extract leaf files first (models -> shared widgets -> `_SettingsSheet` -> `IncomeScreen` -> `WorkoutScreen` -> `HabitsScreen` -> `TodayScreen`), running `flutter analyze` after each extraction.

## Goals vs. Non-Goals

* **In-Scope Goals:**
  * Fix clipped username header on `TodayScreen`.
  * Unify `Today`, `Habits`, `Workout`, `Income`, and `Goals` on the OLED grouped-card palette (`#000000`/`#111214`, `0.5px` hairlines, `#32D9B6` accent).
  * Redesign `WorkoutScreen` to remove glow/gradient styling.
  * Remove dead duplicate `GoalsScreen` from `lib/main.dart`.
  * Add optional `Act` / `Buy` tagging and brain-dump copy to `LifePlanScreen`.
  * Modularize `lib/main.dart` into `lib/models/`, `lib/widgets/`, `lib/screens/`, and `lib/theme/`.
  * Generate a full Design Doc (`egm-draft` + `egm-review`) and directory READMEs (`egm-bootstrap`).
* **Out-of-Scope Non-Goals:**
  * Changing `SharedPreferences` or `MethodChannel` storage keys (must remain 100% backward-compatible with `rayees3042` Firestore data).
  * Rewriting workout split logic, prayer calculation math, or PDF ledger structure.

## Alternatives Weighed

* **Keep `lib/main.dart` as a monolith and only restyle `WorkoutScreen`:** Rejected because theme drift, dead `GoalsScreen`, and `TodayScreen` header coupling will keep causing regressions.
* **Add a 3rd top-level segment (`Parked | Act | Buy`) in `LifePlanScreen`:** Weighed against keeping `Parked | Action` with a lightweight `Act` / `Buy` tag inside `Action` (pending user confirmation).

## Key Decisions & Staging for Next Steps

1. **Confirm `LifePlanScreen` `Act` / `Buy` UX:** Lightweight tag/filter inside `Action` vs. 3rd top-level segment.
2. **Confirm `Habits` Tab Naming:** Keep bottom nav label `Habits` (with `30-Day Audit` header) vs. rename tab to `History`.
3. **Confirm Light Mode Palette:** Adopt `LifePlanScreen`'s iOS `#F2F2F7` / `#FFFFFF` across all screens vs. keeping warm cream `#F5F0E8`.
