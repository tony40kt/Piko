import 'package:flutter/material.dart';

import 'core/l10n/app_localizations.dart';
import 'core/subscription/subscription_manager.dart';
import 'features/island/island_screen.dart';
import 'features/profile/profile_controller.dart';
import 'features/profile/profile_screens.dart';
import 'features/quiz/quiz_controller.dart';

/// 應用程式根元件。
///
/// 同時監聽系統低記憶體事件（[WidgetsBindingObserver.didHaveMemoryPressure]），
/// 在記憶體吃緊時釋放「可重新取得」的非必要暫存，避免 App 被系統回收。
class PikoApp extends StatefulWidget {
  const PikoApp({
    super.key,
    required this.controller,
    required this.quizController,
    required this.subscription,
  });

  final ProfileController controller;
  final QuizController quizController;
  final SubscriptionManager subscription;

  @override
  State<PikoApp> createState() => _PikoAppState();
}

class _PikoAppState extends State<PikoApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didHaveMemoryPressure() {
    // 低記憶體時釋放「非必要、可重新取得」的暫存：
    // 1. Flutter 已解碼的圖片快取。
    // 2. 語系字典快取（下次需要文字時會重新由 assets 讀取）。
    final imageCache = PaintingBinding.instance.imageCache;
    imageCache.clear();
    imageCache.clearLiveImages();
    AppLocalizations.clearCache();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: StartupGate(
        controller: widget.controller,
        quizController: widget.quizController,
        subscription: widget.subscription,
      ),
    );
  }
}

/// 啟動導流頁：
/// - 0 個帳戶：建立個人檔案
/// - 1 個帳戶：直接進貼貼島
/// - 2 個以上：顯示帳戶選擇
class StartupGate extends StatefulWidget {
  const StartupGate({
    super.key,
    required this.controller,
    required this.quizController,
    required this.subscription,
  });

  final ProfileController controller;
  final QuizController quizController;
  final SubscriptionManager subscription;

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  ChildProfile? _selectedProfile;
  bool _creatingProfile = false;

  void _switchProfile() {
    setState(() => _selectedProfile = null);
  }

  Widget _island(ChildProfile profile) {
    return IslandScreen(
      profile: profile,
      profileController: widget.controller,
      quizController: widget.quizController,
      subscription: widget.subscription,
      onSwitchProfile: _switchProfile,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final selected = _selectedProfile;

        if (selected != null) {
          return _island(selected);
        }

        if (controller.profileCount == 0 || _creatingProfile) {
          return CreateProfileScreen(
            controller: controller,
            subscription: widget.subscription,
            onCreated: (profile) {
              setState(() {
                _creatingProfile = false;
                _selectedProfile = profile;
              });
            },
          );
        }

        if (controller.profileCount == 1) {
          return _island(controller.profiles.first);
        }

        return ProfileSelectionScreen(
          profiles: controller.profiles,
          subscription: widget.subscription,
          onSelected: (profile) {
            setState(() => _selectedProfile = profile);
          },
          onAddProfile: () {
            setState(() => _creatingProfile = true);
          },
        );
      },
    );
  }
}
