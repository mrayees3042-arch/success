import '../core/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:success/main.dart';
import 'package:success/providers/theme_provider.dart';
import 'package:success/services/firebase_sync_service.dart';
import 'package:success/services/haptic_service.dart';
import 'package:success/services/sound_manager.dart';

class UsernameSyncScreen extends StatefulWidget {
  final bool isInitialSetup;
  final VoidCallback? onSyncCompleted;

  const UsernameSyncScreen({
    super.key,
    this.isInitialSetup = false,
    this.onSyncCompleted,
  });

  @override
  State<UsernameSyncScreen> createState() => _UsernameSyncScreenState();
}

class _UsernameSyncScreenState extends State<UsernameSyncScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _projectIdController = TextEditingController();
  final TextEditingController _apiKeyController = TextEditingController();

  bool _isLoading = false;
  bool _showSettings = false;
  String _selectedDbType = 'firestore';
  String? _statusMessage;
  bool? _isSuccessStatus;
  bool _usernameNotFound = false;
  DateTime? _lastSyncTime;

  @override
  void initState() {
    super.initState();
    _loadExistingConfig();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _projectIdController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('user_name') ?? '';
    final projId = await FirebaseSyncService.instance.getProjectId();
    final apiKey = await FirebaseSyncService.instance.getApiKey() ?? '';
    final dbType = await FirebaseSyncService.instance.getDatabaseType();
    final lastSync = await FirebaseSyncService.instance.getLastSyncTime();

    if (mounted) {
      setState(() {
        _usernameController.text = name;
        _projectIdController.text = projId;
        _apiKeyController.text = apiKey;
        _selectedDbType = dbType;
        _lastSyncTime = lastSync;
      });
    }
  }

  Future<void> _saveFirebaseSettings() async {
    await FirebaseSyncService.instance.setProjectId(_projectIdController.text);
    await FirebaseSyncService.instance.setApiKey(_apiKeyController.text);
    await FirebaseSyncService.instance.setDatabaseType(_selectedDbType);
  }

  Future<void> _verifyAndSyncUsername() async {
    final username = _usernameController.text.trim();
    if (username.isEmpty) {
      setState(() {
        _statusMessage = 'Please enter a username to continue.';
        _isSuccessStatus = false;
        _usernameNotFound = false;
      });
      return;
    }

    HapticService.tapFeedback();
    SoundManager.playTapClick();
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _statusMessage = 'Connecting to Firebase Studio & checking username...';
      _isSuccessStatus = null;
      _usernameNotFound = false;
    });

    await _saveFirebaseSettings();

    final result = await FirebaseSyncService.instance.syncDownIfUsernameMatches(username);

    if (!mounted) return;

    if (result.success && result.usernameMatched) {
      HapticService.heavy();
      setState(() {
        _isLoading = false;
        _statusMessage = result.message;
        _isSuccessStatus = true;
        _usernameNotFound = false;
        _lastSyncTime = result.lastSyncedAt;
      });

      // Proceed into app
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        if (widget.isInitialSetup) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const MainScreen()),
          );
        } else {
          widget.onSyncCompleted?.call();
          Navigator.of(context).pop();
        }
      });
    } else if (!result.usernameMatched) {
      HapticService.heavy();
      setState(() {
        _isLoading = false;
        _statusMessage = 'Username "$username" was not found in the database. Only matching usernames can sync cloud data.';
        _isSuccessStatus = false;
        _usernameNotFound = true;
      });
    } else {
      setState(() {
        _isLoading = false;
        _statusMessage = result.message;
        _isSuccessStatus = false;
        _usernameNotFound = false;
      });
    }
  }

  Future<void> _registerAndUploadNewUser() async {
    final username = _usernameController.text.trim();
    if (username.isEmpty) return;

    HapticService.tapFeedback();
    SoundManager.playTapClick();

    setState(() {
      _isLoading = true;
      _statusMessage = 'Uploading current app data to Firebase for "$username"...';
      _isSuccessStatus = null;
    });

    await _saveFirebaseSettings();

    final result = await FirebaseSyncService.instance.uploadDataForUsername(username);

    if (!mounted) return;

    setState(() {
      _isLoading = false;
      _statusMessage = result.message;
      _isSuccessStatus = result.success;
      _usernameNotFound = false;
      _lastSyncTime = result.lastSyncedAt;
    });

    if (result.success) {
      HapticService.heavy();
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        if (widget.isInitialSetup) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const MainScreen()),
          );
        } else {
          widget.onSyncCompleted?.call();
          Navigator.of(context).pop();
        }
      });
    }
  }

  Future<void> _continueOffline() async {
    final username = _usernameController.text.trim();
    final prefs = await SharedPreferences.getInstance();
    if (username.isNotEmpty) {
      await prefs.setString('user_name', username);
    }
    await prefs.setBool('first_boot_completed', true);

    if (!mounted) return;
    if (widget.isInitialSetup) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainScreen()),
      );
    } else {
      widget.onSyncCompleted?.call();
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final isDark = themeNotifier.isDark;

    final bgColor = isDark ? const Color(0xFF0A0C10) : const Color(0xFFF8F6F0);
    final cardBg = isDark ? const Color(0xFF141720) : Colors.white;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.08);
    final textColor = isDark ? Colors.white : const Color(0xFF1E232A);
    final textMuted = isDark ? const Color(0xFF8A909A) : const Color(0xFF6B7280);
    final accentEmerald = const Color(0xFF00C896);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: widget.isInitialSetup
            ? null
            : IconButton(
                icon: Icon(Icons.arrow_back_ios_new_rounded, color: textColor, size: 20),
                onPressed: () => Navigator.of(context).pop(),
              ),
        title: Text(
          widget.isInitialSetup ? 'Account Setup' : 'Cloud Sync',
          style: AppFonts.display(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Hero Icon & Heading
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: accentEmerald.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accentEmerald.withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.cloud_sync_rounded,
                    color: accentEmerald,
                    size: 38,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Username & Cloud Sync',
                textAlign: TextAlign.center,
                style: AppFonts.display(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Enter your username to connect with Firebase Studio.\nData will sync if your username matches the database.',
                textAlign: TextAlign.center,
                style: AppFonts.text(
                  fontSize: 13,
                  color: textMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),

              // Username Input Card
              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: TextField(
                  controller: _usernameController,
                  autofocus: widget.isInitialSetup,
                  style: AppFonts.text(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    prefixIcon: Icon(Icons.alternate_email_rounded, color: accentEmerald, size: 20),
                    hintText: 'Enter your username (e.g. rayees)',
                    hintStyle: AppFonts.text(
                      fontSize: 14,
                      color: textMuted.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Toggle Firebase Project Configuration
              GestureDetector(
                onTap: () {
                  setState(() => _showSettings = !_showSettings);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _showSettings ? Icons.expand_less_rounded : Icons.tune_rounded,
                        size: 16,
                        color: textMuted,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _showSettings ? 'Hide Database Settings' : 'Firebase Database Settings (Optional)',
                        style: AppFonts.text(
                          fontSize: 12,
                          color: textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_showSettings) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FIREBASE STUDIO SETTINGS',
                        style: AppFonts.text(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: accentEmerald,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Project ID',
                        style: AppFonts.text(fontSize: 12, color: textMuted),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: _projectIdController,
                        style: AppFonts.text(fontSize: 14, color: textColor),
                        decoration: InputDecoration(
                          hintText: 'muttaqin-studio',
                          hintStyle: AppFonts.text(fontSize: 13, color: textMuted),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: borderColor),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'API Key (Optional)',
                        style: AppFonts.text(fontSize: 12, color: textMuted),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: _apiKeyController,
                        style: AppFonts.text(fontSize: 14, color: textColor),
                        decoration: InputDecoration(
                          hintText: 'Enter Firebase Web API Key if required',
                          hintStyle: AppFonts.text(fontSize: 13, color: textMuted),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: borderColor),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Database Engine',
                        style: AppFonts.text(fontSize: 12, color: textMuted),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          ChoiceChip(
                            label: const Text('Firestore REST'),
                            selected: _selectedDbType == 'firestore',
                            onSelected: (val) {
                              if (val) setState(() => _selectedDbType = 'firestore');
                            },
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Realtime DB'),
                            selected: _selectedDbType == 'rtdb',
                            onSelected: (val) {
                              if (val) setState(() => _selectedDbType = 'rtdb');
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Status Banner (if any)
              if (_statusMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _isSuccessStatus == true
                        ? accentEmerald.withValues(alpha: 0.12)
                        : (_usernameNotFound
                            ? const Color(0xFFF59E0B).withValues(alpha: 0.12)
                            : Colors.redAccent.withValues(alpha: 0.12)),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _isSuccessStatus == true
                          ? accentEmerald.withValues(alpha: 0.4)
                          : (_usernameNotFound
                              ? const Color(0xFFF59E0B).withValues(alpha: 0.4)
                              : Colors.redAccent.withValues(alpha: 0.4)),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        _isSuccessStatus == true
                            ? Icons.check_circle_rounded
                            : (_usernameNotFound
                                ? Icons.warning_amber_rounded
                                : Icons.info_outline_rounded),
                        color: _isSuccessStatus == true
                            ? accentEmerald
                            : (_usernameNotFound ? const Color(0xFFF59E0B) : Colors.redAccent),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _statusMessage!,
                          style: AppFonts.text(
                            fontSize: 12.5,
                            color: textColor,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Main Sync Button: Verify & Sync
              GestureDetector(
                onTap: _isLoading ? null : _verifyAndSyncUsername,
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00C896), Color(0xFF25A35A)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accentEmerald.withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.sync_rounded, color: Colors.white, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'VERIFY & SYNC DATA',
                              style: AppFonts.text(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.8,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                ),
              ),

              // If username is not found in database, offer to register/upload or retry
              if (_usernameNotFound) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                  label: const Text('REGISTER & UPLOAD LOCAL DATA AS NEW USER'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFF59E0B),
                    side: const BorderSide(color: Color(0xFFF59E0B)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: _isLoading ? null : _registerAndUploadNewUser,
                ),
              ],

              // If not initial setup and user already has a name, offer manual upload button
              if (!widget.isInitialSetup && !_usernameNotFound) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.cloud_upload_rounded, size: 18),
                  label: const Text('BACKUP CURRENT DATA TO CLOUD'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accentEmerald,
                    side: BorderSide(color: accentEmerald.withValues(alpha: 0.6)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: _isLoading ? null : _registerAndUploadNewUser,
                ),
              ],

              const SizedBox(height: 14),

              // Offline / Skip option
              TextButton(
                onPressed: _isLoading ? null : _continueOffline,
                child: Text(
                  widget.isInitialSetup ? 'Continue Offline without Cloud Sync' : 'Dismiss',
                  style: AppFonts.text(
                    fontSize: 12.5,
                    color: textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              if (_lastSyncTime != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Last synced: ${_lastSyncTime!.toLocal().toString().split('.')[0]}',
                  textAlign: TextAlign.center,
                  style: AppFonts.text(
                    fontSize: 11,
                    color: textMuted.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
