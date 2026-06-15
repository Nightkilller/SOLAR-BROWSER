import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/bookmark_provider.dart';
import '../providers/tab_provider.dart';
import '../providers/tab_lock_provider.dart';
import '../views/webview_tab.dart';
import '../views/settings_screen.dart';
import 'bookmarks_sheet.dart';
import 'history_sheet.dart';
import 'profile_switcher_sheet.dart';

class MenuSheet extends ConsumerStatefulWidget {
  const MenuSheet({super.key});

  @override
  ConsumerState<MenuSheet> createState() => _MenuSheetState();
}

class _MenuSheetState extends ConsumerState<MenuSheet> {
  bool _isBookmarked = false;

  @override
  void initState() {
    super.initState();
    _checkBookmarkStatus();
  }

  Future<void> _checkBookmarkStatus() async {
    final tabState = ref.read(tabProvider);
    final activeTab = tabState.activeTab;
    if (activeTab != null && activeTab.url != 'about:blank') {
      final isBookmarked = await ref.read(bookmarkProvider.notifier).isBookmarked(activeTab.url);
      if (mounted) {
        setState(() {
          _isBookmarked = isBookmarked;
        });
      }
    }
  }

  void _showSheet(Widget sheet) {
    Navigator.pop(context); // Close menu sheet first
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => sheet,
    );
  }

  void _openFullScreen(Widget screen) {
    Navigator.pop(context); // Close menu sheet first
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabState = ref.watch(tabProvider);
    final activeTab = tabState.activeTab;
    final activeTabId = tabState.activeTabId;
    final cs = Theme.of(context).colorScheme;

    return Container(
      height: 420,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          const SizedBox(height: 12),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: cs.onSurface.withOpacity(0.15),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // Grid of Action Shortcuts — 4 columns
          Expanded(
            child: GridView.count(
              crossAxisCount: 4,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              mainAxisSpacing: 8,
              crossAxisSpacing: 4,
              childAspectRatio: 0.85,
              children: [
                // Bookmark toggle
                _buildMenuItem(
                  icon: _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                  iconColor: _isBookmarked ? Colors.amber : null,
                  label: _isBookmarked ? 'Saved' : 'Bookmark',
                  onTap: () async {
                    if (activeTab != null && activeTab.url != 'about:blank') {
                      if (_isBookmarked) {
                        await ref.read(bookmarkProvider.notifier).removeBookmarkByUrl(activeTab.url);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Bookmark removed'), duration: Duration(seconds: 1)),
                        );
                      } else {
                        await ref.read(bookmarkProvider.notifier).addBookmark(activeTab.title, activeTab.url);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Bookmark added'), duration: Duration(seconds: 1)),
                        );
                      }
                      Navigator.pop(context);
                    }
                  },
                ),

                // Refresh Page
                _buildMenuItem(
                  icon: Icons.refresh,
                  label: 'Refresh',
                  onTap: () {
                    if (activeTabId != null) {
                      ref.read(webViewControllerProvider)[activeTabId]?.reload();
                    }
                    Navigator.pop(context);
                  },
                ),

                // Incognito Switch
                _buildMenuItem(
                  icon: Icons.security,
                  iconColor: tabState.isIncognito ? const Color(0xFFA855F7) : null,
                  label: tabState.isIncognito ? 'Exit Private' : 'Private',
                  onTap: () {
                    ref.read(tabProvider.notifier).toggleIncognitoMode(!tabState.isIncognito);
                    Navigator.pop(context);
                  },
                ),

                // Share Page
                _buildMenuItem(
                  icon: Icons.share_outlined,
                  label: 'Share',
                  onTap: () {
                    if (activeTab != null && activeTab.url != 'about:blank') {
                      // TODO: integrate share_plus
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('URL copied: ${activeTab.url}'), duration: const Duration(seconds: 2)),
                      );
                    }
                    Navigator.pop(context);
                  },
                ),

                // Open Bookmarks
                _buildMenuItem(
                  icon: Icons.bookmark_outline,
                  label: 'Bookmarks',
                  onTap: () => _showSheet(const BookmarksSheet()),
                ),

                // Open History
                _buildMenuItem(
                  icon: Icons.history,
                  label: 'History',
                  onTap: () => _showSheet(const HistorySheet()),
                ),

                // Open Notes
                _buildMenuItem(
                  icon: Icons.note_alt_outlined,
                  iconColor: const Color(0xFFFFB347),
                  label: 'Notes',
                  onTap: () {
                    Navigator.pop(context);
                    if (activeTabId != null) {
                      ref.read(tabProvider.notifier).updateTab(activeTabId, url: 'solar://notes', title: 'Notes');
                    }
                  },
                ),

                // Switch Profile
                _buildMenuItem(
                  icon: Icons.people_outline,
                  label: 'Profiles',
                  onTap: () => _showSheet(const ProfileSwitcherSheet()),
                ),

                // Find in Page
                _buildMenuItem(
                  icon: Icons.find_in_page_outlined,
                  label: 'Find',
                  onTap: () {
                    Navigator.pop(context);
                    // TODO: implement find in page
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Find in Page coming soon'), duration: Duration(seconds: 1)),
                    );
                  },
                ),

                // Lock / Unlock Tab toggle
                if (activeTab != null && activeTabId != null)
                  _buildMenuItem(
                    icon: activeTab.isLocked ? Icons.lock : Icons.lock_open,
                    iconColor: activeTab.isLocked ? Colors.redAccent : null,
                    label: activeTab.isLocked ? 'Unlock' : 'Lock Tab',
                    onTap: () async {
                      Navigator.pop(context); // Close the sheet first
                      if (activeTab.isLocked) {
                        final success = await ref.read(tabLockProvider.notifier).unlockTab(activeTabId);
                        if (success) {
                          ref.read(tabProvider.notifier).updateTab(activeTabId, isLocked: false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Tab lock disabled'), duration: Duration(seconds: 1)),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Authentication failed'), duration: Duration(seconds: 1)),
                          );
                        }
                      } else {
                        final success = await ref.read(tabLockProvider.notifier).unlockTab(activeTabId);
                        if (success) {
                          ref.read(tabProvider.notifier).updateTab(activeTabId, isLocked: true);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Tab locked successfully'), duration: Duration(seconds: 1)),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Authentication failed to lock tab'), duration: Duration(seconds: 1)),
                          );
                        }
                      }
                    },
                  ),

                // Downloads (placeholder)
                _buildMenuItem(
                  icon: Icons.download_outlined,
                  label: 'Downloads',
                  onTap: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Downloads coming soon'), duration: Duration(seconds: 1)),
                    );
                  },
                ),

                // Settings
                _buildMenuItem(
                  icon: Icons.settings_outlined,
                  label: 'Settings',
                  onTap: () => _openFullScreen(const SettingsScreen()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    Color? iconColor,
    required String label,
    required VoidCallback onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 22,
              color: iconColor ?? cs.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: cs.onSurface.withOpacity(0.8),
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
