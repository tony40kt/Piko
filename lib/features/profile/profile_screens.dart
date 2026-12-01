import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/subscription/paywall_controller.dart';
import '../../core/subscription/paywall_sheet.dart';
import '../../core/subscription/premium_gate.dart';
import '../../core/subscription/subscription_manager.dart';
import 'profile_controller.dart';

/// 建立／修改個人檔案畫面。
class CreateProfileScreen extends StatefulWidget {
  const CreateProfileScreen({
    super.key,
    required this.controller,
    required this.subscription,
    this.initial,
    this.onCreated,
  });

  /// 個人檔案控制器
  final ProfileController controller;

  /// 訂閱狀態（用於免費版單一帳戶限制）
  final SubscriptionManager subscription;

  /// 若有值代表正在修改既有帳戶
  final ChildProfile? initial;

  /// 建立完成後的回呼
  final ValueChanged<ChildProfile>? onCreated;

  @override
  State<CreateProfileScreen> createState() => _CreateProfileScreenState();
}

class _CreateProfileScreenState extends State<CreateProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late String _selectedDob;
  late String _selectedLanguage;
  bool _busy = false;

  bool get _isEditing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _selectedDob = initial?.dob ?? '';
    _selectedLanguage = initial?.mainLanguage ?? 'zh-TW';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  Future<void> _pickDob() async {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDob.isNotEmpty
          ? DateTime.tryParse(_selectedDob) ?? now
          : now,
      firstDate: DateTime(now.year - 8),
      lastDate: now,
      helpText: l10n.t('dobLabel'),
      cancelText: l10n.t('cancel'),
      confirmText: l10n.t('confirm'),
    );

    if (picked == null) return;
    setState(() => _selectedDob = _formatDate(picked));
  }

  /// 免費用戶只可建立 1 個帳戶。
  ///
  /// 判斷統一交由 [PremiumGate.canAddAdditionalProfile]，
  /// 這裡只負責在「被攔下」時顯示付費牆。
  Future<bool> _canAddProfile() async {
    if (_isEditing) return true;
    if (widget.subscription.gate.canAddAdditionalProfile(
      widget.controller.profileCount,
    )) {
      return true;
    }

    final premium = await showPaywall(
      context,
      reason: PaywallReason.additionalChildProfile,
      subscription: widget.subscription,
    );
    return premium;
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);
    final l10n = AppLocalizations.of(context);
    try {
      if (!await _canAddProfile()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.t('freeLimitReached'))),
          );
        }
        return;
      }

      final initial = widget.initial;
      final ChildProfile saved;
      if (initial != null) {
        saved = initial.copyWith(
          name: _nameController.text.trim(),
          dob: _selectedDob,
          mainLanguage: _selectedLanguage,
        );
        await widget.controller.editProfile(saved);
      } else {
        saved = await widget.controller.createProfile(
          name: _nameController.text,
          dob: _selectedDob,
          mainLanguage: _selectedLanguage,
        );
      }

      if (!mounted) return;
      widget.onCreated?.call(saved);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(
        title: Text(
          _isEditing ? l10n.t('editProfile') : l10n.createProfileTitle,
        ),
        backgroundColor: const Color(0xFFFFD93D),
        foregroundColor: const Color(0xFF4A3728),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            '🐑',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 56),
          ),
          const SizedBox(height: 12),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: l10n.nameLabel,
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return l10n.nameRequired;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _pickDob,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.calendar_month),
                  label: Text(
                    _selectedDob.isEmpty
                        ? l10n.t('dobPick')
                        : '${l10n.t('dobLabel')}：$_selectedDob',
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _selectedLanguage,
                  decoration: InputDecoration(
                    labelText: l10n.t('mainLanguageLabel'),
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'zh-TW',
                      child: Text('${l10n.t('langZhTw')}（zh-TW）'),
                    ),
                    DropdownMenuItem(
                      value: 'zh-CN',
                      child: Text('${l10n.t('langZhCn')}（zh-CN）'),
                    ),
                    DropdownMenuItem(
                      value: 'en',
                      child: Text(l10n.t('langEnglish')),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _selectedLanguage = value);
                  },
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _busy ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6B6B),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(54),
                  ),
                  child: Text(
                    _isEditing
                        ? l10n.t('save')
                        : l10n.createProfileButton,
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 帳戶選擇畫面（2 個以上帳戶時顯示）。
class ProfileSelectionScreen extends StatelessWidget {
  const ProfileSelectionScreen({
    super.key,
    required this.profiles,
    required this.subscription,
    required this.onSelected,
    required this.onAddProfile,
  });

  final List<ChildProfile> profiles;
  final SubscriptionManager subscription;
  final ValueChanged<ChildProfile> onSelected;
  final VoidCallback onAddProfile;

  Future<void> _add(BuildContext context) async {
    if (subscription.gate.canAddAdditionalProfile(profiles.length)) {
      onAddProfile();
      return;
    }
    final premium = await showPaywall(
      context,
      reason: PaywallReason.additionalChildProfile,
      subscription: subscription,
    );
    if (premium) onAddProfile();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFE8F4FF),
      appBar: AppBar(
        title: Text(l10n.selectProfileTitle),
        backgroundColor: const Color(0xFF2E6BD0),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: l10n.addProfile,
            onPressed: () => _add(context),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: profiles.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final profile = profiles[index];
          return Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFFFD93D),
                child: Text(
                  profile.name.isEmpty
                      ? '🐑'
                      : profile.name.characters.first,
                  style: const TextStyle(color: Color(0xFF4A3728)),
                ),
              ),
              title: Text(
                profile.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                [
                  if (profile.dob.isNotEmpty) profile.dob,
                  if (profile.mainLanguage.isNotEmpty) profile.mainLanguage,
                ].join(' · '),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onSelected(profile),
            ),
          );
        },
      ),
    );
  }
}

/// 設定頁：修改帳戶、切換帳戶、刪除帳戶。
class ProfileSettingsScreen extends StatelessWidget {
  const ProfileSettingsScreen({
    super.key,
    required this.profile,
    required this.profileController,
    required this.subscription,
    required this.onSwitchProfile,
  });

  final ChildProfile profile;
  final ProfileController profileController;
  final SubscriptionManager subscription;
  final VoidCallback onSwitchProfile;

  Future<void> _edit(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) => CreateProfileScreen(
          controller: profileController,
          subscription: subscription,
          initial: profile,
          onCreated: (_) => Navigator.of(routeContext).pop(),
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.t('deleteProfileTitle')),
        content: Text(l10n.t('deleteProfileBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.t('deleteProfile')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await profileController.deleteProfile(profile.id);
    if (!context.mounted) return;
    Navigator.of(context).pop();
    onSwitchProfile();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = profileController.getById(profile.id) ?? profile;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(
        title: Text(l10n.t('settingsTitle')),
        backgroundColor: const Color(0xFFFFD93D),
        foregroundColor: const Color(0xFF4A3728),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.child_care),
              title: Text(current.name),
              subtitle: Text(
                [
                  if (current.dob.isNotEmpty) current.dob,
                  current.mainLanguage,
                ].join(' · '),
              ),
              trailing: const Icon(Icons.edit),
              onTap: () => _edit(context),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.switch_account),
              title: Text(l10n.t('selectProfileTitle')),
              onTap: () {
                Navigator.of(context).pop();
                onSwitchProfile();
              },
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.delete_outline, color: Color(0xFFFF6B6B)),
              title: Text(
                l10n.t('deleteProfile'),
                style: const TextStyle(color: Color(0xFFFF6B6B)),
              ),
              onTap: () => _delete(context),
            ),
          ),
        ],
      ),
    );
  }
}
