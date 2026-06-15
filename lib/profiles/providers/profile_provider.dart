import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../database/db_helper.dart';
import '../../browser/views/webview_tab.dart';
import '../../browser/providers/tab_provider.dart';

class UserProfile {
  final String id;
  final String name;
  final Color color;
  final IconData icon;
  final String? email;

  UserProfile({
    required this.id,
    required this.name,
    required this.color,
    required this.icon,
    this.email,
  });

  UserProfile copyWith({String? email}) {
    return UserProfile(
      id: id,
      name: name,
      color: color,
      icon: icon,
      email: email ?? this.email,
    );
  }
}

class ProfileState {
  final UserProfile activeProfile;
  final List<UserProfile> profiles;
  final bool isSwapping;

  ProfileState({
    required this.activeProfile,
    required this.profiles,
    this.isSwapping = false,
  });

  ProfileState copyWith({
    UserProfile? activeProfile,
    List<UserProfile>? profiles,
    bool? isSwapping,
  }) {
    return ProfileState(
      activeProfile: activeProfile ?? this.activeProfile,
      profiles: profiles ?? this.profiles,
      isSwapping: isSwapping ?? this.isSwapping,
    );
  }
}

class ProfileNotifier extends StateNotifier<ProfileState> {
  final Ref ref;

  ProfileNotifier(this.ref)
      : super(
          ProfileState(
            activeProfile: UserProfile(id: 'personal', name: 'Personal', color: Colors.blue, icon: Icons.person),
            profiles: [
              UserProfile(id: 'personal', name: 'Personal', color: Colors.blue, icon: Icons.person),
              UserProfile(id: 'work', name: 'Work', color: Colors.teal, icon: Icons.work),
              UserProfile(id: 'study', name: 'Study', color: Colors.amber, icon: Icons.school),
              UserProfile(id: 'guest', name: 'Guest', color: Colors.grey, icon: Icons.account_circle_outlined),
            ],
          ),
        ) {
    // Load saved emails for all profiles
    _loadProfileEmails();
  }

  Future<void> _loadProfileEmails() async {
    final updatedProfiles = <UserProfile>[];
    for (final profile in state.profiles) {
      final email = await BrowserDatabase.instance.getProfileEmail(profile.id);
      updatedProfiles.add(profile.copyWith(email: email));
    }
    final activeEmail = await BrowserDatabase.instance.getProfileEmail(state.activeProfile.id);
    state = state.copyWith(
      profiles: updatedProfiles,
      activeProfile: state.activeProfile.copyWith(email: activeEmail),
    );
  }

  Future<void> updateProfileEmail(String profileId, String email) async {
    await BrowserDatabase.instance.saveProfileEmail(profileId, email);

    final updatedProfiles = state.profiles.map((p) {
      if (p.id == profileId) return p.copyWith(email: email);
      return p;
    }).toList();

    final updatedActive = state.activeProfile.id == profileId
        ? state.activeProfile.copyWith(email: email)
        : state.activeProfile;

    state = state.copyWith(
      profiles: updatedProfiles,
      activeProfile: updatedActive,
    );
  }

  Future<void> switchProfile(String targetProfileId) async {
    final currentProfile = state.activeProfile;
    if (currentProfile.id == targetProfileId) return;

    state = state.copyWith(isSwapping: true);

    try {
      // 1. Save Cookies for the Current Profile
      await _saveCurrentProfileCookies(currentProfile.id);

      // 2. Clear Global Cookie Store
      final cookieManager = CookieManager.instance();
      await cookieManager.deleteAllCookies();

      // 3. Restore Cookies for the Target Profile
      await _restoreProfileCookies(targetProfileId);

      // 4. Update Profile State
      final targetProfile = state.profiles.firstWhere((p) => p.id == targetProfileId);
      state = state.copyWith(
        activeProfile: targetProfile,
        isSwapping: false,
      );
    } catch (e) {
      // Handle error gracefully
      state = state.copyWith(isSwapping: false);
    }
  }

  Future<void> _saveCurrentProfileCookies(String profileId) async {
    final cookieManager = CookieManager.instance();
    final tabState = ref.read(tabProvider);
    final activeControllers = ref.read(webViewControllerProvider);

    List<Map<String, dynamic>> cookieList = [];

    // Extract cookies from active WebView controllers
    for (final tab in tabState.tabs) {
      if (tab.isIncognito || tab.url == 'about:blank' || tab.url.isEmpty) continue;

      final controller = activeControllers[tab.id];
      if (controller != null) {
        try {
          final webUri = WebUri(tab.url);
          final cookies = await cookieManager.getCookies(url: webUri);
          for (final cookie in cookies) {
            cookieList.add({
              'url': tab.url,
              'name': cookie.name,
              'value': cookie.value,
              'domain': cookie.domain,
              'path': cookie.path,
            });
          }
        } catch (_) {
          // Ignore exceptions for individual tabs
        }
      }
    }

    if (cookieList.isNotEmpty) {
      final cookieJson = jsonEncode(cookieList);
      await BrowserDatabase.instance.saveProfileCookies(profileId, cookieJson);
    }
  }

  Future<void> _restoreProfileCookies(String profileId) async {
    final cookieJson = await BrowserDatabase.instance.getProfileCookies(profileId);
    if (cookieJson == null) return;

    final cookieManager = CookieManager.instance();
    try {
      final List<dynamic> cookieList = jsonDecode(cookieJson);
      for (final item in cookieList) {
        final urlStr = item['url'] as String;
        final name = item['name'] as String;
        final value = item['value'] as String;
        final domain = item['domain'] as String?;
        final path = item['path'] as String?;

        await cookieManager.setCookie(
          url: WebUri(urlStr),
          name: name,
          value: value,
          domain: domain,
          path: path ?? '/',
        );
      }
    } catch (_) {
      // Ignore parsing/decoding errors
    }
  }
}

final profileProvider = StateNotifierProvider<ProfileNotifier, ProfileState>((ref) {
  return ProfileNotifier(ref);
});
