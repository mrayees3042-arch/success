import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_fonts.dart';
import '../providers/theme_provider.dart';
import '../services/haptic_service.dart';
import '../services/sound_manager.dart';

/// Data model for Imam Al-Ghazali's 6-Step Daily Self-Accountability Audit
class GhazaliDailyEntry {
  final String dateKey; // YYYY-MM-DD
  String musharatahIntention;
  String muraqabahNotice;
  String muhasabahDidWell;
  String muhasabahFellShort;
  String muhasabahLearned;
  String muaqabahRepair;
  String mujahadahHabit;
  String muatabahAdmonition;
  bool isCompleted;

  GhazaliDailyEntry({
    required this.dateKey,
    this.musharatahIntention = '',
    this.muraqabahNotice = '',
    this.muhasabahDidWell = '',
    this.muhasabahFellShort = '',
    this.muhasabahLearned = '',
    this.muaqabahRepair = '',
    this.mujahadahHabit = '',
    this.muatabahAdmonition = '',
    this.isCompleted = false,
  });

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'musharatahIntention': musharatahIntention,
        'muraqabahNotice': muraqabahNotice,
        'muhasabahDidWell': muhasabahDidWell,
        'muhasabahFellShort': muhasabahFellShort,
        'muhasabahLearned': muhasabahLearned,
        'muaqabahRepair': muaqabahRepair,
        'mujahadahHabit': mujahadahHabit,
        'muatabahAdmonition': muatabahAdmonition,
        'isCompleted': isCompleted,
      };

  factory GhazaliDailyEntry.fromJson(Map<String, dynamic> json) =>
      GhazaliDailyEntry(
        dateKey: json['dateKey'] ?? '',
        musharatahIntention: json['musharatahIntention'] ?? '',
        muraqabahNotice: json['muraqabahNotice'] ?? '',
        muhasabahDidWell: json['muhasabahDidWell'] ?? '',
        muhasabahFellShort: json['muhasabahFellShort'] ?? '',
        muhasabahLearned: json['muhasabahLearned'] ?? '',
        muaqabahRepair: json['muaqabahRepair'] ?? '',
        mujahadahHabit: json['mujahadahHabit'] ?? '',
        muatabahAdmonition: json['muatabahAdmonition'] ?? '',
        isCompleted: json['isCompleted'] ?? false,
      );

  int get completedStepsCount {
    int c = 0;
    if (musharatahIntention.trim().isNotEmpty) c++;
    if (muraqabahNotice.trim().isNotEmpty) c++;
    if (muhasabahDidWell.trim().isNotEmpty ||
        muhasabahFellShort.trim().isNotEmpty ||
        muhasabahLearned.trim().isNotEmpty) c++;
    if (muaqabahRepair.trim().isNotEmpty) c++;
    if (mujahadahHabit.trim().isNotEmpty) c++;
    if (muatabahAdmonition.trim().isNotEmpty) c++;
    return c;
  }
}

class GhazaliAccountabilityScreen extends StatefulWidget {
  final VoidCallback? onSaved;

  const GhazaliAccountabilityScreen({super.key, this.onSaved});

  @override
  State<GhazaliAccountabilityScreen> createState() =>
      _GhazaliAccountabilityScreenState();
}

class _GhazaliAccountabilityScreenState
    extends State<GhazaliAccountabilityScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  bool _isLoading = true;

  late GhazaliDailyEntry _entry;
  late String _todayKey;

  // Step Controllers
  final TextEditingController _musharatahCtrl = TextEditingController();
  final TextEditingController _muraqabahCtrl = TextEditingController();
  final TextEditingController _didWellCtrl = TextEditingController();
  final TextEditingController _fellShortCtrl = TextEditingController();
  final TextEditingController _learnedCtrl = TextEditingController();
  final TextEditingController _repairCtrl = TextEditingController();
  final TextEditingController _habitCtrl = TextEditingController();
  final TextEditingController _admonitionCtrl = TextEditingController();

  static const List<Map<String, String>> _stepsMetadata = [
    {
      'stepNum': '1',
      'arabic': 'المُشَارَطَة',
      'title': 'Musharatah',
      'subtitle': 'Set the condition before the day begins',
      'quote':
          'Make an agreement with yourself. Choose one intention for the day, not vague hope.',
      'psychology':
          'Morning Intention Setting: Clarity of commitment activates prefrontal focus and reduces cognitive drift.',
      'timing': 'Morning Routine',
    },
    {
      'stepNum': '2',
      'arabic': 'المُرَاقَبَة',
      'title': 'Muraqabah',
      'subtitle': 'Stay watchful while life is happening',
      'quote':
          'Notice your thoughts, reactions, and intentions in real time. "You cannot change what you do not notice."',
      'psychology':
          'Mindful Self-Monitoring: Observing impulses without immediate reactivity creates space for deliberate virtue.',
      'timing': 'Midday Vigilance',
    },
    {
      'stepNum': '3',
      'arabic': 'المُحَاسَبَة',
      'title': 'Muhasabah',
      'subtitle': 'Review the day with honesty',
      'quote':
          'Review the day with honesty: Did I finish what I started, or hide in preparation and distraction? Honest reflection is different from harsh self-criticism.',
      'psychology':
          'The Heart of the Audit: A non-judgmental financial audit of the soul. No guilt-spirals, only compassionate clarity.',
      'timing': 'Evening Check-in',
    },
    {
      'stepNum': '4',
      'arabic': 'المُعَاقَبَة',
      'title': 'Mu\'aqabah',
      'subtitle': 'Respond when you fall short',
      'quote':
          'Not punishment, but repair. Do I need to make something right? What fair repair would help me not repeat this? "Guilt changes little. Responsible action changes more."',
      'psychology':
          'Behavioral Restitution: Replacing toxic shame with practical reparative action restores self-efficacy.',
      'timing': 'Repair & Restitution',
    },
    {
      'stepNum': '5',
      'arabic': 'المُجَاهَدَة',
      'title': 'Mujahadah',
      'subtitle': 'Strive against the pattern',
      'quote':
          'Awareness alone isn\'t enough. Change takes repeated practice. "Growth is often repetition, not revelation."',
      'psychology':
          'Habit Restructuring: Enduring the discomfort of resisting automated maladaptive neural loops.',
      'timing': 'Consistent Striving',
    },
    {
      'stepNum': '6',
      'arabic': 'المُعَاتَبَة',
      'title': 'Mu\'atabah',
      'subtitle': 'Speak truth to your nafs',
      'quote':
          'Firm but kind self-admonition. No excuses, but also no humiliation. "Accountability should humble you, not destroy you."',
      'psychology':
          'Compassionate Self-Admonition: Speaking with internal authority as a wise mentor guiding a loved student.',
      'timing': 'Night Reflection',
    },
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _todayKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    _entry = GhazaliDailyEntry(dateKey: _todayKey);
    _loadEntry();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _musharatahCtrl.dispose();
    _muraqabahCtrl.dispose();
    _didWellCtrl.dispose();
    _fellShortCtrl.dispose();
    _learnedCtrl.dispose();
    _repairCtrl.dispose();
    _habitCtrl.dispose();
    _admonitionCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadEntry() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('ghazali_entry_$_todayKey');
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _entry = GhazaliDailyEntry.fromJson(decoded);
        _musharatahCtrl.text = _entry.musharatahIntention;
        _muraqabahCtrl.text = _entry.muraqabahNotice;
        _didWellCtrl.text = _entry.muhasabahDidWell;
        _fellShortCtrl.text = _entry.muhasabahFellShort;
        _learnedCtrl.text = _entry.muhasabahLearned;
        _repairCtrl.text = _entry.muaqabahRepair;
        _habitCtrl.text = _entry.mujahadahHabit;
        _admonitionCtrl.text = _entry.muatabahAdmonition;
      } catch (_) {}
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveCurrentEntry({bool markCompleted = false}) async {
    _entry.musharatahIntention = _musharatahCtrl.text.trim();
    _entry.muraqabahNotice = _muraqabahCtrl.text.trim();
    _entry.muhasabahDidWell = _didWellCtrl.text.trim();
    _entry.muhasabahFellShort = _fellShortCtrl.text.trim();
    _entry.muhasabahLearned = _learnedCtrl.text.trim();
    _entry.muaqabahRepair = _repairCtrl.text.trim();
    _entry.mujahadahHabit = _habitCtrl.text.trim();
    _entry.muatabahAdmonition = _admonitionCtrl.text.trim();
    if (markCompleted) {
      _entry.isCompleted = true;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'ghazali_entry_$_todayKey', jsonEncode(_entry.toJson()));

    // Record last accountability date
    await prefs.setString('ghazali_last_active_date', _todayKey);
    await prefs.setInt(
        'ghazali_completed_steps_$_todayKey', _entry.completedStepsCount);

    widget.onSaved?.call();
  }

  void _nextPage() {
    HapticService.tapFeedback();
    SoundManager.playTapClick();
    _saveCurrentEntry();
    if (_currentStep < 5) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _finishAudit();
    }
  }

  void _prevPage() {
    HapticService.tapFeedback();
    SoundManager.playTapClick();
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _finishAudit() async {
    HapticService.heavy();
    SoundManager.playWorkoutComplete();
    await _saveCurrentEntry(markCompleted: true);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '✨ Muhasabah Audit Completed! "Accountability should humble you, not destroy you."',
          style: AppFonts.text(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF00C896),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final isDark = themeNotifier.isDark;

    // Goals screen color palette
    final bgColor = isDark ? const Color(0xFF0B0C10) : const Color(0xFFF8F6F0);
    final cardBg = isDark ? const Color(0xFF161922) : Colors.white;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final text1 = isDark ? const Color(0xFFF5F5F7) : const Color(0xFF1E232A);
    final text2 = isDark ? const Color(0xFF8E8E93) : const Color(0xFF6C6C70);
    final accentTeal = const Color(0xFF00C896);
    final accentGold = const Color(0xFFE8B84B);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: bgColor,
        body: Center(
          child: CircularProgressIndicator(color: accentTeal),
        ),
      );
    }

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close_rounded, color: text1, size: 22),
          onPressed: () {
            _saveCurrentEntry();
            Navigator.of(context).pop();
          },
        ),
        title: Column(
          children: [
            Text(
              'MUHASABAH & NAFS AUDIT',
              style: AppFonts.compact(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: accentGold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Imam Al-Ghazali\'s 6 Steps',
              style: AppFonts.display(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: text1,
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.bookmark_added_outlined, color: accentTeal, size: 20),
            tooltip: 'Save Reflection',
            onPressed: () {
              _saveCurrentEntry();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Reflection saved for today',
                      style: AppFonts.text(fontSize: 12)),
                  duration: const Duration(seconds: 1),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Step Progress Bar
            _buildStepIndicator(accentTeal, accentGold, isDark),

            // Page View with the 6 Ghazali Steps
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (page) {
                  setState(() => _currentStep = page);
                },
                children: [
                  _buildMusharatahStep(text1, text2, cardBg, borderColor, isDark, accentTeal, accentGold),
                  _buildMuraqabahStep(text1, text2, cardBg, borderColor, isDark, accentTeal, accentGold),
                  _buildMuhasabahStep(text1, text2, cardBg, borderColor, isDark, accentTeal, accentGold),
                  _buildMuaqabahStep(text1, text2, cardBg, borderColor, isDark, accentTeal, accentGold),
                  _buildMujahadahStep(text1, text2, cardBg, borderColor, isDark, accentTeal, accentGold),
                  _buildMuatabahStep(text1, text2, cardBg, borderColor, isDark, accentTeal, accentGold),
                ],
              ),
            ),

            // Bottom Navigation Controls
            _buildBottomControls(text1, text2, cardBg, borderColor, accentTeal, accentGold),
          ],
        ),
      ),
    );
  }

  Widget _buildStepIndicator(Color accentTeal, Color accentGold, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'STEP ${_currentStep + 1} OF 6',
                style: AppFonts.compact(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: _currentStep == 2 ? accentGold : accentTeal,
                ),
              ),
              Text(
                _stepsMetadata[_currentStep]['timing']!,
                style: AppFonts.compact(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isDark ? const Color(0xFF8E8E93) : const Color(0xFF6C6C70),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: List.generate(6, (index) {
              final isPassed = index < _currentStep;
              final isActive = index == _currentStep;
              final isHeart = index == 2; // Slide 4 / Step 3 is the heart

              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticService.selection();
                    _pageController.animateToPage(
                      index,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    height: 5,
                    decoration: BoxDecoration(
                      color: isActive
                          ? (isHeart ? accentGold : accentTeal)
                          : (isPassed
                              ? accentTeal.withValues(alpha: 0.5)
                              : (isDark
                                  ? Colors.white.withValues(alpha: 0.1)
                                  : Colors.black.withValues(alpha: 0.08))),
                      borderRadius: BorderRadius.circular(3),
                      boxShadow: isActive
                          ? [
                              BoxShadow(
                                color: (isHeart ? accentGold : accentTeal)
                                    .withValues(alpha: 0.4),
                                blurRadius: 6,
                                offset: const Offset(0, 1),
                              )
                            ]
                          : null,
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildStepHeader({
    required int stepIndex,
    required Color text1,
    required Color text2,
    required Color cardBg,
    required Color borderColor,
    required bool isDark,
    required Color accentTeal,
    required Color accentGold,
  }) {
    final meta = _stepsMetadata[stepIndex];
    final isHeart = stepIndex == 2;
    final primaryAccent = isHeart ? accentGold : accentTeal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: primaryAccent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: primaryAccent.withValues(alpha: 0.3),
                            width: 0.6,
                          ),
                        ),
                        child: Text(
                          'STEP ${meta['stepNum']}',
                          style: AppFonts.compact(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: primaryAccent,
                          ),
                        ),
                      ),
                      if (isHeart) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: accentGold.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '❤️ THE HEART OF AUDIT',
                            style: AppFonts.compact(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: accentGold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    meta['title']!,
                    style: AppFonts.display(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: text1,
                    ),
                  ),
                  Text(
                    meta['subtitle']!,
                    style: AppFonts.text(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: text2,
                    ),
                  ),
                ],
              ),
            ),
            // Arabic Calligraphy Tag
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E2230) : const Color(0xFFF1EDE4),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor),
              ),
              child: Text(
                meta['arabic']!,
                style: AppFonts.arabic(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isHeart ? accentGold : accentTeal,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Quote Card (Matches carousel aesthetic)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF141720) : const Color(0xFFFAF7F2),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isHeart
                  ? accentGold.withValues(alpha: 0.25)
                  : accentTeal.withValues(alpha: 0.15),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '“${meta['quote']!}”',
                style: AppFonts.text(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontStyle: FontStyle.italic,
                  color: text1,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                meta['psychology']!,
                style: AppFonts.text(
                  fontSize: 11,
                  color: text2,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // STEP 1: Musharatah (Morning Agreement & Intention)
  // -------------------------------------------------------------
  Widget _buildMusharatahStep(
    Color text1,
    Color text2,
    Color cardBg,
    Color borderColor,
    bool isDark,
    Color accentTeal,
    Color accentGold,
  ) {
    final presets = [
      'Guard my tongue from gossip & harsh words',
      'Pray all 5 prayers on time with full presence',
      'Respond with patience when angered or stressed',
      'Dedicate 90 minutes to deep focused work',
      'Lower gaze and protect my thoughts',
    ];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            stepIndex: 0,
            text1: text1,
            text2: text2,
            cardBg: cardBg,
            borderColor: borderColor,
            isDark: isDark,
            accentTeal: accentTeal,
            accentGold: accentGold,
          ),
          const SizedBox(height: 18),
          Text(
            'TODAY\'S CHOSEN SACRED INTENTION',
            style: AppFonts.compact(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: accentTeal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Choose one concrete agreement with your soul for today, not a vague hope.',
            style: AppFonts.text(fontSize: 12, color: text2),
          ),
          const SizedBox(height: 10),

          // Preset Chips
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: presets.map((preset) {
              final isSelected = _musharatahCtrl.text == preset;
              return GestureDetector(
                onTap: () {
                  HapticService.selection();
                  setState(() {
                    _musharatahCtrl.text = preset;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? accentTeal.withValues(alpha: 0.16)
                        : cardBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected ? accentTeal : borderColor,
                      width: isSelected ? 1.2 : 0.8,
                    ),
                  ),
                  child: Text(
                    preset,
                    style: AppFonts.text(
                      fontSize: 11.5,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? accentTeal : text1,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // Custom Input Field
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: TextField(
              controller: _musharatahCtrl,
              maxLines: 3,
              style: AppFonts.text(fontSize: 14, color: text1, height: 1.3),
              decoration: InputDecoration(
                hintText: 'Or write your own specific intention...',
                hintStyle: AppFonts.text(fontSize: 13, color: text2),
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // STEP 2: Muraqabah (Midday Watchfulness)
  // -------------------------------------------------------------
  Widget _buildMuraqabahStep(
    Color text1,
    Color text2,
    Color cardBg,
    Color borderColor,
    bool isDark,
    Color accentTeal,
    Color accentGold,
  ) {
    final statePills = [
      'Peaceful & Focused',
      'Distracted & Rushed',
      'Triggered / Tested',
      'Grateful & Mindful',
      'Sluggish / Tired',
    ];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            stepIndex: 1,
            text1: text1,
            text2: text2,
            cardBg: cardBg,
            borderColor: borderColor,
            isDark: isDark,
            accentTeal: accentTeal,
            accentGold: accentGold,
          ),
          const SizedBox(height: 18),
          Text(
            'CURRENT INNER STATE',
            style: AppFonts.compact(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: accentTeal,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: statePills.map((st) {
              return ActionChip(
                label: Text(st),
                labelStyle: AppFonts.text(fontSize: 11.5, color: text1),
                backgroundColor: cardBg,
                side: BorderSide(color: borderColor),
                onPressed: () {
                  HapticService.selection();
                  if (_muraqabahCtrl.text.isEmpty) {
                    _muraqabahCtrl.text = 'I noticed I felt $st.';
                  } else {
                    _muraqabahCtrl.text += ' Feeling $st.';
                  }
                  setState(() {});
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text(
            'WHAT DID YOU NOTICE WHILE LIFE WAS HAPPENING?',
            style: AppFonts.compact(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: accentTeal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Notice your thoughts, triggers, and impulses without self-condemnation.',
            style: AppFonts.text(fontSize: 12, color: text2),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: TextField(
              controller: _muraqabahCtrl,
              maxLines: 4,
              style: AppFonts.text(fontSize: 14, color: text1, height: 1.3),
              decoration: InputDecoration(
                hintText:
                    'e.g. When my meeting got delayed, I noticed irritation rising, paused, and took 3 deep breaths...',
                hintStyle: AppFonts.text(fontSize: 13, color: text2),
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // STEP 3: Muhasabah (The Heart of the Audit - Slide 4)
  // -------------------------------------------------------------
  Widget _buildMuhasabahStep(
    Color text1,
    Color text2,
    Color cardBg,
    Color borderColor,
    bool isDark,
    Color accentTeal,
    Color accentGold,
  ) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            stepIndex: 2,
            text1: text1,
            text2: text2,
            cardBg: cardBg,
            borderColor: borderColor,
            isDark: isDark,
            accentTeal: accentTeal,
            accentGold: accentGold,
          ),
          const SizedBox(height: 20),

          // 3 Essential Journal Prompts from Slide 4
          // Prompt 1: What did I do well today?
          _buildPromptBox(
            number: '1',
            question: 'What did I do well today?',
            subtitle: 'Celebrate your wins, consistency, and Allah\'s blessings.',
            controller: _didWellCtrl,
            icon: Icons.thumb_up_alt_rounded,
            accentColor: accentTeal,
            cardBg: cardBg,
            borderColor: borderColor,
            text1: text1,
            text2: text2,
            hint: 'e.g. Prayed Fajr on time, ate clean, stayed patient with family...',
          ),
          const SizedBox(height: 16),

          // Prompt 2: Where did I fall short?
          _buildPromptBox(
            number: '2',
            question: 'Where did I fall short?',
            subtitle: 'Honest audit without guilt or self-loathing.',
            controller: _fellShortCtrl,
            icon: Icons.flag_outlined,
            accentColor: const Color(0xFFF59E0B), // Warm amber
            cardBg: cardBg,
            borderColor: borderColor,
            text1: text1,
            text2: text2,
            hint: 'e.g. Scrolled for 45 mins late afternoon, skipped workout...',
          ),
          const SizedBox(height: 16),

          // Prompt 3: What can I learn without attacking myself? (The Key Question)
          _buildPromptBox(
            number: '3',
            question: 'What can I learn without attacking myself?',
            subtitle: 'THE KEY: Understand the trigger with self-compassion.',
            controller: _learnedCtrl,
            icon: Icons.lightbulb_outline_rounded,
            accentColor: accentGold,
            cardBg: cardBg,
            borderColor: borderColor,
            text1: text1,
            text2: text2,
            hint: 'e.g. I only scrolled because I was exhausted. Tomorrow I need a 10 min break instead of picking up my phone.',
            highlight: true,
          ),
        ],
      ),
    );
  }

  Widget _buildPromptBox({
    required String number,
    required String question,
    required String subtitle,
    required TextEditingController controller,
    required IconData icon,
    required Color accentColor,
    required Color cardBg,
    required Color borderColor,
    required Color text1,
    required Color text2,
    required String hint,
    bool highlight = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlight ? accentColor.withValues(alpha: 0.45) : borderColor,
          width: highlight ? 1.2 : 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  number,
                  style: AppFonts.compact(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  question,
                  style: AppFonts.text(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: text1,
                  ),
                ),
              ),
              Icon(icon, color: accentColor, size: 18),
            ],
          ),
          const SizedBox(height: 3),
          Padding(
            padding: const EdgeInsets.only(left: 32),
            child: Text(
              subtitle,
              style: AppFonts.text(fontSize: 11, color: text2),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accentColor.withValues(alpha: 0.1)),
            ),
            child: TextField(
              controller: controller,
              maxLines: 3,
              style: AppFonts.text(fontSize: 13.5, color: text1, height: 1.3),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: AppFonts.text(fontSize: 12.5, color: text2),
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // STEP 4: Mu'aqabah (Constructive Repair)
  // -------------------------------------------------------------
  Widget _buildMuaqabahStep(
    Color text1,
    Color text2,
    Color cardBg,
    Color borderColor,
    bool isDark,
    Color accentTeal,
    Color accentGold,
  ) {
    final repairChips = [
      'Give ₹100 charity (Sadaqah)',
      'Recite 100x Astaghfirullah',
      'Send sincere apology text',
      'Read 2 pages of Quran',
      'Put phone outside bedroom tonight',
    ];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            stepIndex: 3,
            text1: text1,
            text2: text2,
            cardBg: cardBg,
            borderColor: borderColor,
            isDark: isDark,
            accentTeal: accentTeal,
            accentGold: accentGold,
          ),
          const SizedBox(height: 18),
          Text(
            'WHAT FAIR REPAIR WILL YOU TAKE TONIGHT?',
            style: AppFonts.compact(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: accentTeal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Guilt changes little. Responsible action changes more. Choose an uplifting restitution.',
            style: AppFonts.text(fontSize: 12, color: text2),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: repairChips.map((chip) {
              return ActionChip(
                label: Text(chip),
                labelStyle: AppFonts.text(fontSize: 11.5, color: text1),
                backgroundColor: cardBg,
                side: BorderSide(color: borderColor),
                onPressed: () {
                  HapticService.selection();
                  setState(() {
                    _repairCtrl.text = chip;
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: TextField(
              controller: _repairCtrl,
              maxLines: 3,
              style: AppFonts.text(fontSize: 14, color: text1, height: 1.3),
              decoration: InputDecoration(
                hintText: 'Describe your constructive repair action...',
                hintStyle: AppFonts.text(fontSize: 13, color: text2),
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // STEP 5: Mujahadah (Striving Against the Pattern)
  // -------------------------------------------------------------
  Widget _buildMujahadahStep(
    Color text1,
    Color text2,
    Color cardBg,
    Color borderColor,
    bool isDark,
    Color accentTeal,
    Color accentGold,
  ) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            stepIndex: 4,
            text1: text1,
            text2: text2,
            cardBg: cardBg,
            borderColor: borderColor,
            isDark: isDark,
            accentTeal: accentTeal,
            accentGold: accentGold,
          ),
          const SizedBox(height: 18),
          Text(
            'WHAT PATTERN ARE YOU STRIVING AGAINST TOMORROW?',
            style: AppFonts.compact(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: accentTeal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Growth is often repetition, not revelation. What micro-practice will you reinforce tomorrow?',
            style: AppFonts.text(fontSize: 12, color: text2),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: TextField(
              controller: _habitCtrl,
              maxLines: 4,
              style: AppFonts.text(fontSize: 14, color: text1, height: 1.3),
              decoration: InputDecoration(
                hintText:
                    'e.g. When the urge to check social media hits after lunch, I will do 10 pushups and drink a glass of water instead.',
                hintStyle: AppFonts.text(fontSize: 13, color: text2),
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // STEP 6: Mu'atabah (Speak Truth to your Nafs)
  // -------------------------------------------------------------
  Widget _buildMuatabahStep(
    Color text1,
    Color text2,
    Color cardBg,
    Color borderColor,
    bool isDark,
    Color accentTeal,
    Color accentGold,
  ) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            stepIndex: 5,
            text1: text1,
            text2: text2,
            cardBg: cardBg,
            borderColor: borderColor,
            isDark: isDark,
            accentTeal: accentTeal,
            accentGold: accentGold,
          ),
          const SizedBox(height: 18),
          Text(
            'KIND BUT FIRM WORDS TO YOUR SOUL',
            style: AppFonts.compact(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: accentGold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'No excuses, but zero humiliation. "Accountability should humble you, not destroy you."',
            style: AppFonts.text(fontSize: 12, color: text2),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: TextField(
              controller: _admonitionCtrl,
              maxLines: 4,
              style: AppFonts.text(fontSize: 14, color: text1, height: 1.3),
              decoration: InputDecoration(
                hintText:
                    'e.g. O my nafs, life is short and precious. Do not trade everlasting serenity for fleeting distraction. Turn back to Allah in gratitude tonight.',
                hintStyle: AppFonts.text(fontSize: 13, color: text2),
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 20),

          // The Final Message Card (Slide 7 aesthetic)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  accentGold.withValues(alpha: 0.15),
                  accentTeal.withValues(alpha: 0.15),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: accentGold.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome, color: accentGold, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'THE ULTIMATE GOAL',
                      style: AppFonts.compact(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: accentGold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'The goal was never to become harsher with yourself.\n\nThe method leads to Intention, Awareness, Review, Repair, Effort, and Honesty — to notice the self, return to Allah, and become more responsible for the life you live.',
                  style: AppFonts.text(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: text1,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // Bottom Action Bar
  // -------------------------------------------------------------
  Widget _buildBottomControls(
    Color text1,
    Color text2,
    Color cardBg,
    Color borderColor,
    Color accentTeal,
    Color accentGold,
  ) {
    final isLast = _currentStep == 5;
    final isHeart = _currentStep == 2;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: cardBg,
        border: Border(top: BorderSide(color: borderColor, width: 0.8)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Back Button
          if (_currentStep > 0)
            OutlinedButton.icon(
              onPressed: _prevPage,
              icon: Icon(Icons.arrow_back_rounded, size: 16, color: text1),
              label: Text('Back', style: AppFonts.text(fontSize: 13, color: text1)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: borderColor),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
            )
          else
            const SizedBox(width: 80),

          // Next / Complete Button
          GestureDetector(
            onTap: _nextPage,
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isLast
                      ? [const Color(0xFFE8B84B), const Color(0xFFC88B1E)]
                      : [const Color(0xFF00C896), const Color(0xFF25A35A)],
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: (isLast ? accentGold : accentTeal).withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isLast ? 'COMPLETE AUDIT 🎉' : 'NEXT STEP →',
                    style: AppFonts.compact(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
