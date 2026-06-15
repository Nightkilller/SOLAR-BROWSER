import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../database/db_helper.dart';
import '../../models/browser_tab.dart';
import '../../profiles/providers/profile_provider.dart';
import 'tab_lock_provider.dart';

class TabState {
  final List<BrowserTab> tabs;
  final String? activeNormalTabId;
  final String? activeIncognitoTabId;
  final bool isIncognito;

  TabState({
    required this.tabs,
    this.activeNormalTabId,
    this.activeIncognitoTabId,
    this.isIncognito = false,
  });

  TabState copyWith({
    List<BrowserTab>? tabs,
    String? activeNormalTabId,
    String? activeIncognitoTabId,
    bool? isIncognito,
  }) {
    return TabState(
      tabs: tabs ?? this.tabs,
      activeNormalTabId: activeNormalTabId ?? this.activeNormalTabId,
      activeIncognitoTabId: activeIncognitoTabId ?? this.activeIncognitoTabId,
      isIncognito: isIncognito ?? this.isIncognito,
    );
  }

  // Getters for filtered tab lists based on current incognito mode
  List<BrowserTab> get currentTabs =>
      tabs.where((t) => t.isIncognito == isIncognito).toList();

  String? get activeTabId => isIncognito ? activeIncognitoTabId : activeNormalTabId;

  BrowserTab? get activeTab {
    final id = activeTabId;
    if (id == null) return null;
    for (final tab in tabs) {
      if (tab.id == id) return tab;
    }
    return null;
  }
}

class TabNotifier extends StateNotifier<TabState> {
  final Ref ref;

  TabNotifier(this.ref) : super(TabState(tabs: [])) {
    // Listen for profile switches
    ref.listen<ProfileState>(profileProvider, (previous, next) {
      if (previous?.activeProfile.id != next.activeProfile.id) {
        _handleProfileChange(previous?.activeProfile.id, next.activeProfile.id);
      }
    });

    // Initial load for active profile
    final initialProfileId = ref.read(profileProvider).activeProfile.id;
    loadSavedSession(initialProfileId);
  }

  Future<void> loadSavedSession(String profileId) async {
    try {
      final savedTabs = await BrowserDatabase.instance.getSavedTabs(profileId);
      if (savedTabs.isNotEmpty) {
        state = TabState(
          tabs: savedTabs,
          activeNormalTabId: savedTabs.first.id,
          isIncognito: false,
        );
      } else {
        createNewTab(url: 'about:blank');
      }
    } catch (e) {
      createNewTab(url: 'about:blank');
    }
  }

  Future<void> _handleProfileChange(String? oldProfileId, String newProfileId) async {
    // Lock all tabs upon profile change to ensure security
    ref.read(tabLockProvider.notifier).lockAll();

    // 1. Save old profile tabs session
    if (oldProfileId != null) {
      final normalTabs = state.tabs.where((t) => !t.isIncognito).toList();
      await BrowserDatabase.instance.saveTabs(normalTabs, oldProfileId);
    }

    // 2. Load tabs for the new profile
    await loadSavedSession(newProfileId);
  }

  void createNewTab({String? url, bool isIncognito = false}) {
    final newTab = BrowserTab.create(isIncognito: isIncognito);
    final updatedTab = newTab.copyWith(
      url: url ?? 'about:blank',
      title: url != null && url != 'about:blank' ? url : 'New Tab',
    );

    final List<BrowserTab> newTabs = [...state.tabs, updatedTab];
    
    if (isIncognito) {
      state = state.copyWith(
        tabs: newTabs,
        activeIncognitoTabId: updatedTab.id,
        isIncognito: true,
      );
    } else {
      state = state.copyWith(
        tabs: newTabs,
        activeNormalTabId: updatedTab.id,
        isIncognito: false,
      );
      _persistSession();
    }
  }

  void closeTab(String tabId) {
    final tabToClose = state.tabs.firstWhere((t) => t.id == tabId);
    final isIncognitoTab = tabToClose.isIncognito;

    final updatedTabs = state.tabs.where((t) => t.id != tabId).toList();

    String? newActiveNormalTabId = state.activeNormalTabId;
    String? newActiveIncognitoTabId = state.activeIncognitoTabId;

    if (isIncognitoTab) {
      if (state.activeIncognitoTabId == tabId) {
        final remainingIncognito = updatedTabs.where((t) => t.isIncognito).toList();
        newActiveIncognitoTabId = remainingIncognito.isNotEmpty 
            ? remainingIncognito.last.id 
            : null;
      }
    } else {
      if (state.activeNormalTabId == tabId) {
        final remainingNormal = updatedTabs.where((t) => !t.isIncognito).toList();
        newActiveNormalTabId = remainingNormal.isNotEmpty 
            ? remainingNormal.last.id 
            : null;
      }
    }

    state = state.copyWith(
      tabs: updatedTabs,
      activeNormalTabId: newActiveNormalTabId,
      activeIncognitoTabId: newActiveIncognitoTabId,
    );

    final currentModeTabs = updatedTabs.where((t) => t.isIncognito == state.isIncognito).toList();
    if (currentModeTabs.isEmpty) {
      createNewTab(url: 'about:blank', isIncognito: state.isIncognito);
    } else {
      _persistSession();
    }
  }

  void selectTab(String tabId) {
    final tab = state.tabs.firstWhere((t) => t.id == tabId);
    if (tab.isIncognito) {
      state = state.copyWith(
        activeIncognitoTabId: tabId,
        isIncognito: true,
      );
    } else {
      state = state.copyWith(
        activeNormalTabId: tabId,
        isIncognito: false,
      );
    }
    _persistSession();
  }

  void updateTab(String tabId, {
    String? title,
    String? url,
    String? faviconUrl,
    double? progress,
    bool? isLoading,
    bool? isLocked,
    bool? canGoBack,
    bool? canGoForward,
  }) {
    final updatedTabs = state.tabs.map((tab) {
      if (tab.id == tabId) {
        return tab.copyWith(
          title: title,
          url: url,
          faviconUrl: faviconUrl,
          progress: progress,
          isLoading: isLoading,
          isLocked: isLocked,
          canGoBack: canGoBack,
          canGoForward: canGoForward,
        );
      }
      return tab;
    }).toList();

    state = state.copyWith(tabs: updatedTabs);
    
    final isIncognitoTab = state.tabs.firstWhere((t) => t.id == tabId).isIncognito;
    if (!isIncognitoTab && (url != null || title != null)) {
      _persistSession();
    }
  }

  void toggleIncognitoMode(bool value) {
    if (value && state.tabs.where((t) => t.isIncognito).isEmpty) {
      createNewTab(url: 'about:blank', isIncognito: true);
    } else if (!value && state.tabs.where((t) => !t.isIncognito).isEmpty) {
      createNewTab(url: 'about:blank', isIncognito: false);
    } else {
      state = state.copyWith(isIncognito: value);
    }
  }

  void _persistSession() {
    final activeProfileId = ref.read(profileProvider).activeProfile.id;
    final normalTabs = state.tabs.where((t) => !t.isIncognito).toList();
    BrowserDatabase.instance.saveTabs(normalTabs, activeProfileId);
  }
}

final tabProvider = StateNotifierProvider<TabNotifier, TabState>((ref) {
  return TabNotifier(ref);
});
