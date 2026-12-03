# Muttaqin (`success`) — Codebase Architecture

*Generated via EGM Bootstrap for `c:\Users\mraye\Desktop\success`.*

## Repository Layout

```
lib/
├── main.dart                  # App entry point, MainScreen shell, TodayScreen, HabitsScreen, WorkoutScreen, IncomeScreen
├── app_theme.dart             # ThemeColors, AppColors, dark/light palette tokens
├── core/
│   ├── app_fonts.dart         # Inter & Arabic typography helpers (AppFonts)
│   ├── colors.dart            # Legacy/shared color constants
│   ├── islamic_data.dart      # Daily hadith/quran quotes & Islamic reference data
│   └── theme.dart             # Core theme utilities
├── models/
│   ├── todo_task.dart         # Hive TodoTask model
│   ├── todo_task.g.dart       # Generated Hive adapter
│   └── todo_service.dart      # Model-layer todo persistence helper
├── providers/
│   └── theme_provider.dart    # ThemeNotifier (dark/light mode persisted in SharedPreferences)
├── screens/
│   ├── boot_screen.dart                 # Animated startup splash
│   ├── onboarding_screen.dart           # First-run onboarding flow
│   ├── username_sync_screen.dart        # Username login & Firebase cloud restore
│   ├── ghazali_accountability_screen.dart # 6-step Al-Ghazali Muhasabah audit
│   ├── life_plan_screen.dart            # Goals tab (Parked vs. Action matrix & Weekly Scorecard)
│   └── bluetooth_sync_sheet.dart        # Local device-to-device sync sheet
├── services/
│   ├── firebase_sync_service.dart       # Firestore REST sync (project: muttaqin-studio, users/<name>)
│   ├── psychology_report_service.dart   # 30-Day PDF Report & Complete Data Ledger generator
│   ├── app_open_service.dart            # App open date tracking for 30-day ledger
│   ├── audio_service.dart               # Completion chime playback
│   ├── sound_manager.dart               # Tap/UI sound effects
│   ├── haptic_service.dart              # Tactile feedback helpers
│   ├── bluetooth_service.dart           # Classic Bluetooth transport
│   ├── bluetooth_sync_engine.dart       # Sync payload framing
│   └── todo_service.dart                # Service-layer todo helper
└── widgets/
    ├── custom_card.dart                 # Card container helpers
    ├── pulse_m_logo.dart                # Animated brand mark
    ├── stick_figure_painter.dart        # Exercise pose illustrations
    ├── todo_service.dart                # Widget-layer todo helper
    └── todo_tile.dart                   # Todo row widget

test/
├── app_open_and_report_test.dart        # PDF report & open-date tests
├── dual_section_goals_test.dart         # Parked/Action goal split tests
├── friday_prayer_rule_test.dart         # Jumu'ah / prayer rule tests
├── muttaqin_qa_test.dart                # Core QA assertions
├── overflow_ui_audit_test.dart          # Layout overflow checks
├── render_pulse_icon_test.dart          # Pulse logo widget test
├── security_and_e2e_qa_test.dart        # Sync & E2E checks
└── widget_test.dart                     # Default smoke test
```

## Key Persistence Keys
* **MethodChannel (`rayees.history/storage`):** `history_v2`, `income_log_v1`, `expense_log_v1`, `water_<YYYY-MM-DD>`.
* **SharedPreferences:** `isDarkMode`, `user_name`, `primary_focus_title`, `primary_focus_locked`, `primary_focus_prep_<date>`, `primary_focus_proof_<date>`, `primary_focus_total_proofs`, `weekly_scorecard_<mondayKey>`, `life_plan_goals`, `ghazali_entry_<date>`, `ghazali_completed_steps_<date>`, `hab_no_fap`, `hab_no_bad_habits`, `hab_no_fastfood`, `islamic_habit_<name>_<date>`, `fast_status_<date>`.
