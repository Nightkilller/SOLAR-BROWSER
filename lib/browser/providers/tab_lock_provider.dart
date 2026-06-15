import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/biometric_service.dart';

class TabLockNotifier extends StateNotifier<Set<String>> {
  TabLockNotifier() : super({});

  /// Registers a tab as authenticated in the current session.
  void markUnlocked(String tabId) {
    state = {...state, tabId};
  }

  /// Lock all tabs again (useful when app goes to background).
  void lockAll() {
    state = {};
  }

  /// Attempts to unlock a tab via biometric authentication.
  /// Returns [true] if successfully authenticated or already unlocked.
  Future<bool> unlockTab(String tabId) async {
    if (state.contains(tabId)) return true;
    final success = await BiometricService.authenticate('Authenticate to unlock this tab');
    if (success) {
      markUnlocked(tabId);
    }
    return success;
  }
  
  /// Checks if a tab is unlocked.
  bool isUnlocked(String tabId) {
    return state.contains(tabId);
  }
}

final tabLockProvider = StateNotifierProvider<TabLockNotifier, Set<String>>((ref) {
  return TabLockNotifier();
});
