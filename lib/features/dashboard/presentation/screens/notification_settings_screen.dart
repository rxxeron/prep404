import 'package:flutter/material.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/services/cache_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/page_width.dart';

/// Dedicated full screen for managing user notification preferences
class NotificationSettingsScreen extends StatefulWidget {
  final V2RedesignRepository? repository;
  final String? userId;

  const NotificationSettingsScreen({super.key, this.repository, this.userId});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  // Notification preference keys
  static const String _keyPracticeReminders = 'practice_reminders_enabled';
  static const String _keyStreakAlerts = 'streak_alerts_enabled';
  static const String _keyCircularAlerts = 'circular_alerts_enabled';
  static const String _keyExamDateAlerts = 'exam_schedule_alerts_enabled';
  static const String _keyContentUpdates = 'content_updates_enabled';
  static const String _keyWeeklySummary = 'weekly_summary_enabled';

  /// The server's name for each switch.
  static const Map<String, String> _serverNames = {
    _keyPracticeReminders: 'practiceReminders',
    _keyStreakAlerts: 'streakAlerts',
    _keyCircularAlerts: 'circularAlerts',
    _keyExamDateAlerts: 'examScheduleAlerts',
    _keyContentUpdates: 'contentUpdates',
    _keyWeeklySummary: 'weeklySummary',
  };

  /// Whose switches this phone holds; empty for ones saved before the account
  /// kept them.
  static const String _keyOwner = 'notification_settings_owner';

  late final _repo = widget.repository ?? V2RedesignRepository();
  late final String? _userId =
      widget.userId ?? SupabaseService().currentUser?.id;

  /// What the screen shows, including switches still being saved.
  final Map<String, bool> _on = {};

  /// What was really saved: a switch goes back to this when saving fails, and
  /// only this is kept on the phone.
  final Map<String, bool> _confirmed = {};

  final Set<String> _saving = {};

  /// Saved from this screen, so newer than the first load.
  final Set<String> _savedHere = {};

  bool _isOn(String key) => _on[key] ?? true;

  @override
  void initState() {
    super.initState();
    final cache = CacheService();
    final owner = cache.read<String>(_keyOwner);
    if (owner == null || owner == _userId) {
      for (final key in _serverNames.keys) {
        final saved = cache.read<bool>(key);
        if (saved != null) _on[key] = _confirmed[key] = saved;
      }
    }
    _loadFromAccount();
  }

  Future<void> _loadFromAccount() async {
    if (_userId == null) return;
    final saved = await _repo.fetchNotificationSettings();
    if (saved == null || !mounted) return;
    if (!saved.isSet && _on.containsValue(false)) {
      // Chosen on this phone before the account kept them: hand them over.
      final sent = {for (final key in _serverNames.keys) key: _isOn(key)};
      final ok = await _repo.saveNotificationSettings({
        for (final e in _serverNames.entries) e.value: sent[e.key]!,
      });
      if (!ok) return;
      for (final e in sent.entries) {
        if (!_savedHere.contains(e.key)) _confirmed[e.key] = e.value;
      }
      _remember();
      return;
    }
    setState(() {
      for (final e in _serverNames.entries) {
        final value = saved.switches[e.value];
        if (value == null || _savedHere.contains(e.key)) continue;
        _confirmed[e.key] = value;
        if (!_saving.contains(e.key)) _on[e.key] = value;
      }
    });
    _remember();
  }

  void _remember() {
    final cache = CacheService();
    for (final key in _serverNames.keys) {
      cache.write(key, _confirmed[key] ?? true);
    }
    if (_userId != null) cache.write(_keyOwner, _userId);
  }

  Future<void> _set(String key, bool value) async {
    setState(() => _on[key] = value);
    // One save at a time for each switch; it sends the newest choice next.
    if (!_saving.add(key)) return;
    bool sent;
    bool ok;
    do {
      sent = _isOn(key);
      ok = _userId == null ||
          await _repo.saveNotificationSettings({_serverNames[key]!: sent});
      if (ok) {
        _confirmed[key] = sent;
        _savedHere.add(key);
        _remember();
      }
    } while (_isOn(key) != sent);
    _saving.remove(key);
    if (ok || !mounted) return;
    setState(() => _on[key] = _confirmed[key] ?? true);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.tr(
            'Couldn’t save this. Check your connection and try again.',
            'সেভ করা গেল না। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।'))));
  }

  Widget _buildGroupCard({
    required AppColors colors,
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
        boxShadow: colors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildSwitchRow({
    required AppColors colors,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch.adaptive(
            value: value,
            activeTrackColor: colors.primary,
            activeThumbColor: Colors.white,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildDivider(AppColors colors) {
    return Divider(
      height: 18,
      thickness: 1,
      color: colors.borderSubtle,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: colors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Notifications',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colors.textPrimary,
          ),
        ),
        actions: const [
          ThemeToggleIconButton(),
          SizedBox(width: 8),
        ],
      ),
      body: PageWidth(child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Study Habits Group
            _buildGroupCard(
              colors: colors,
              title: 'Study Habits & Reminders',
              icon: Icons.timer_outlined,
              iconColor: const Color(0xFFF97316),
              children: [
                _buildSwitchRow(
                  colors: colors,
                  title: 'Daily Practice Reminders',
                  subtitle:
                      'Timely reminders to complete your scheduled topic practice.',
                  value: _isOn(_keyPracticeReminders),
                  onChanged: (val) => _set(_keyPracticeReminders, val),
                ),
                _buildDivider(colors),
                _buildSwitchRow(
                  colors: colors,
                  title: 'Streak Saver Alert',
                  subtitle:
                      'Get notified before midnight if your practice streak is about to reset.',
                  value: _isOn(_keyStreakAlerts),
                  onChanged: (val) => _set(_keyStreakAlerts, val),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Admission Circulars Group
            _buildGroupCard(
              colors: colors,
              title: 'Admission & University Alerts',
              icon: Icons.school_outlined,
              iconColor: const Color(0xFF2563EB),
              children: [
                _buildSwitchRow(
                  colors: colors,
                  title: 'Circular & Deadline Alerts',
                  subtitle:
                      'Immediate alerts when application windows open or close for your targeted universities.',
                  value: _isOn(_keyCircularAlerts),
                  onChanged: (val) => _set(_keyCircularAlerts, val),
                ),
                _buildDivider(colors),
                _buildSwitchRow(
                  colors: colors,
                  title: 'Exam Reschedule Notices',
                  subtitle:
                      'Critical push alerts if official admission exam dates or shift timings change.',
                  value: _isOn(_keyExamDateAlerts),
                  onChanged: (val) => _set(_keyExamDateAlerts, val),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Question Bank & Insights Group
            _buildGroupCard(
              colors: colors,
              title: 'Content & Progress Insights',
              icon: Icons.insights_rounded,
              iconColor: const Color(0xFF059669),
              children: [
                _buildSwitchRow(
                  colors: colors,
                  title: 'New Exam Papers & Variants',
                  subtitle:
                      'Notifies when new past year questions or KaTeX formula sets are published.',
                  value: _isOn(_keyContentUpdates),
                  onChanged: (val) => _set(_keyContentUpdates, val),
                ),
                _buildDivider(colors),
                _buildSwitchRow(
                  colors: colors,
                  title: 'Weekly Readiness Report',
                  subtitle:
                      'A weekly summary of your topic accuracy, strengths, and target admission readiness score.',
                  value: _isOn(_keyWeeklySummary),
                  onChanged: (val) => _set(_keyWeeklySummary, val),
                ),
              ],
            ),

            const SizedBox(height: 24),
          ],
        ),
      )),
    );
  }
}
