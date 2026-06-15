import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import '../providers/tab_provider.dart';
import '../providers/tab_lock_provider.dart';
import '../providers/bookmark_provider.dart';
import '../widgets/tab_switcher_sheet.dart';
import '../widgets/menu_sheet.dart';
import '../widgets/profile_switcher_sheet.dart';
import '../../widgets/glowing_orb.dart';
import '../../profiles/providers/profile_provider.dart';
import 'webview_tab.dart';

class BrowserScreen extends ConsumerStatefulWidget {
  const BrowserScreen({super.key});

  @override
  ConsumerState<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends ConsumerState<BrowserScreen> {
  bool _isSearchOpen = false;
  final TextEditingController _searchFieldController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void dispose() {
    _searchFieldController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _openSearch(String currentUrl) {
    setState(() {
      _isSearchOpen = true;
      _searchFieldController.text = currentUrl == 'about:blank' ? '' : currentUrl;
    });
    Future.delayed(const Duration(milliseconds: 50), () {
      _searchFocusNode.requestFocus();
    });
  }

  void _submitSearch(String query, String activeTabId) {
    if (query.trim().isEmpty) return;

    String formattedUrl = query.trim();
    final isUrl = (formattedUrl.contains('.') && !formattedUrl.contains(' ')) ||
        formattedUrl.startsWith('solar://') ||
        formattedUrl.startsWith('about:');
    
    if (isUrl) {
      if (!formattedUrl.startsWith('http://') &&
          !formattedUrl.startsWith('https://') &&
          !formattedUrl.startsWith('solar://') &&
          !formattedUrl.startsWith('about:')) {
        formattedUrl = 'https://$formattedUrl';
      }
    } else {
      formattedUrl = 'https://www.google.com/search?q=${Uri.encodeComponent(formattedUrl)}';
    }

    final isInternal = formattedUrl.startsWith('solar://') || formattedUrl == 'about:blank';

    final controller = ref.read(webViewControllerProvider)[activeTabId];
    if (controller != null && !isInternal) {
      controller.loadUrl(urlRequest: URLRequest(url: WebUri(formattedUrl)));
    } else {
      ref.read(tabProvider.notifier).updateTab(activeTabId, url: formattedUrl);
    }

    setState(() {
      _isSearchOpen = false;
    });
  }

  String _getDisplayUrl(String url) {
    if (url == 'about:blank' || url.isEmpty) return 'Search or enter address';
    if (url.startsWith('solar://')) return url.replaceFirst('solar://', '☀ ');
    try {
      final uri = Uri.parse(url);
      return uri.host.isEmpty ? url : uri.host;
    } catch (_) {
      return url;
    }
  }

  void _showModal(Widget sheet) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => sheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabState = ref.watch(tabProvider);
    final profileState = ref.watch(profileProvider);
    final activeProfile = profileState.activeProfile;
    
    final activeTab = tabState.activeTab;
    final currentTabs = tabState.currentTabs;
    
    final activeTabId = tabState.activeTabId;
    final activeIndex = currentTabs.indexWhere((t) => t.id == activeTabId);

    final isLocked = activeTab?.isLocked ?? false;
    final isUnlocked = activeTabId != null && ref.watch(tabLockProvider).contains(activeTabId);
    final hideAddress = isLocked && !isUnlocked;
    final isBookmarked = activeTab != null && ref.watch(bookmarkProvider).any((b) => b.url == activeTab.url);

    final cs = Theme.of(context).colorScheme;
    final accentColor = tabState.isIncognito ? const Color(0xFFA855F7) : activeProfile.color;

    return Scaffold(
      body: NotificationListener<NewTabSearchNotification>(
        onNotification: (notification) {
          if (activeTabId != null) {
            _openSearch('about:blank');
          }
          return true;
        },
        child: Stack(
          children: [
            // 1. WebViews Layer
            Positioned.fill(
              child: activeTabId == null || currentTabs.isEmpty
                  ? const SizedBox.shrink()
                  : IndexedStack(
                      index: activeIndex == -1 ? 0 : activeIndex,
                      children: currentTabs
                          .map((t) => WebViewTab(key: ValueKey(t.id), tabId: t.id))
                          .toList(),
                    ),
            ),

            // 2. Solid Bottom Controls Panel
            if (activeTab != null && activeTabId != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: cs.surface,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 12,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Loading bar
                          if (activeTab.isLoading && !hideAddress)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(2),
                                child: LinearProgressIndicator(
                                  value: activeTab.progress,
                                  backgroundColor: cs.surfaceContainerHighest.withOpacity(0.3),
                                  valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                                  minHeight: 2,
                                ),
                              ),
                            ),

                          // A. Address Bar — Solid pill
                          Container(
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            child: Row(
                              children: [
                                // Back
                                _navButton(Icons.chevron_left,
                                  enabled: activeTab.canGoBack && !hideAddress,
                                  onTap: () => ref.read(webViewControllerProvider)[activeTabId]?.goBack(),
                                ),
                                // Forward
                                _navButton(Icons.chevron_right,
                                  enabled: activeTab.canGoForward && !hideAddress,
                                  onTap: () => ref.read(webViewControllerProvider)[activeTabId]?.goForward(),
                                ),
                                const SizedBox(width: 4),
                                // Lock icon
                                Icon(
                                  hideAddress ? Icons.lock
                                      : (activeTab.url.startsWith('https://') ? Icons.lock : Icons.lock_open),
                                  size: 13,
                                  color: hideAddress ? accentColor
                                      : (activeTab.url.startsWith('https://') ? const Color(0xFF22C55E) : cs.onSurface.withOpacity(0.35)),
                                ),
                                const SizedBox(width: 6),
                                // URL text
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () async {
                                      if (hideAddress) {
                                        await ref.read(tabLockProvider.notifier).unlockTab(activeTabId);
                                      } else {
                                        _openSearch(activeTab.url);
                                      }
                                    },
                                    behavior: HitTestBehavior.opaque,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      child: Text(
                                        hideAddress ? 'Locked Tab' : _getDisplayUrl(activeTab.url),
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: hideAddress
                                              ? cs.onSurface.withOpacity(0.7)
                                              : (activeTab.url == 'about:blank'
                                                  ? cs.onSurface.withOpacity(0.4)
                                                  : cs.onSurface.withOpacity(0.8)),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ),
                                // Refresh / Lock / Loading
                                if (activeTab.isLoading && !hideAddress)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                    child: SizedBox(
                                      width: 14, height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.5,
                                        valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                                      ),
                                    ),
                                  )
                                else if (hideAddress)
                                  _navButton(Icons.fingerprint, iconColor: accentColor,
                                    onTap: () => ref.read(tabLockProvider.notifier).unlockTab(activeTabId))
                                else if (activeTab.url != 'about:blank')
                                  _navButton(Icons.refresh,
                                    onTap: () => ref.read(webViewControllerProvider)[activeTabId]?.reload()),
                                const SizedBox(width: 2),
                                // Profile badge
                                GestureDetector(
                                  onTap: () => _showModal(const ProfileSwitcherSheet()),
                                  child: Container(
                                    width: 28, height: 28,
                                    decoration: BoxDecoration(
                                      color: accentColor,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      activeProfile.name[0].toUpperCase(),
                                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),

                          // B. Navigation Dock — Solid
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _dockButton(
                                Icons.visibility_off,
                                color: tabState.isIncognito ? const Color(0xFFA855F7) : cs.onSurface.withOpacity(0.5),
                                onTap: () => ref.read(tabProvider.notifier).toggleIncognitoMode(!tabState.isIncognito),
                              ),
                              _dockButton(
                                isBookmarked ? Icons.star : Icons.star_border,
                                color: isBookmarked ? Colors.amber : cs.onSurface.withOpacity(0.5),
                                onTap: () async {
                                  if (activeTab.url != 'about:blank') {
                                    if (isBookmarked) {
                                      await ref.read(bookmarkProvider.notifier).removeBookmarkByUrl(activeTab.url);
                                    } else {
                                      await ref.read(bookmarkProvider.notifier).addBookmark(activeTab.title, activeTab.url);
                                    }
                                  }
                                },
                              ),
                              GlowingOrb(
                                icon: Icons.add,
                                color: accentColor,
                                onTap: () {
                                  ref.read(tabProvider.notifier).createNewTab(
                                    url: 'about:blank',
                                    isIncognito: tabState.isIncognito,
                                  );
                                },
                              ),
                              GestureDetector(
                                onTap: () => _showModal(const TabSwitcherSheet()),
                                child: Container(
                                  width: 30, height: 30,
                                  decoration: BoxDecoration(
                                    border: Border.all(color: cs.onSurface.withOpacity(0.45), width: 1.5),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    currentTabs.length.toString(),
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: cs.onSurface.withOpacity(0.7)),
                                  ),
                                ),
                              ),
                              _dockButton(
                                Icons.menu,
                                color: cs.onSurface.withOpacity(0.5),
                                onTap: () => _showModal(const MenuSheet()),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            // 3. Full Screen Search Overlay — Solid background
            if (_isSearchOpen && activeTabId != null)
              Positioned.fill(
                child: Material(
                  color: cs.surface,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          const SizedBox(height: 8),
                          // Search Input
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: cs.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: TextField(
                                    controller: _searchFieldController,
                                    focusNode: _searchFocusNode,
                                    decoration: InputDecoration(
                                      hintText: 'Search or type URL...',
                                      hintStyle: TextStyle(color: cs.onSurface.withOpacity(0.35)),
                                      prefixIcon: Icon(Icons.search, color: cs.onSurface.withOpacity(0.4)),
                                      suffixIcon: _searchFieldController.text.isNotEmpty
                                          ? IconButton(
                                              icon: Icon(Icons.close, size: 18, color: cs.onSurface.withOpacity(0.4)),
                                              onPressed: () {
                                                _searchFieldController.clear();
                                                setState(() {});
                                              },
                                            )
                                          : null,
                                      border: InputBorder.none,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                    ),
                                    style: TextStyle(fontSize: 15, color: cs.onSurface),
                                    textInputAction: TextInputAction.go,
                                    onSubmitted: (val) => _submitSearch(val, activeTabId),
                                    onChanged: (val) => setState(() {}),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              GestureDetector(
                                onTap: () => setState(() => _isSearchOpen = false),
                                child: Text(
                                  'Cancel',
                                  style: TextStyle(
                                    color: cs.primary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          
                          // Suggestions
                          Expanded(
                            child: ListView(
                              children: [
                                if (_searchFieldController.text.isNotEmpty) ...[
                                  _searchTile(Icons.search, _searchFieldController.text, 'Search with Google',
                                    () => _submitSearch(_searchFieldController.text, activeTabId)),
                                  _searchTile(Icons.arrow_outward, _searchFieldController.text, 'Go to site',
                                    () => _submitSearch(_searchFieldController.text, activeTabId)),
                                ] else ...[
                                  _searchTile(Icons.public, 'google.com', 'Google',
                                    () => _submitSearch('google.com', activeTabId)),
                                  _searchTile(Icons.play_circle_outline, 'youtube.com', 'YouTube',
                                    () => _submitSearch('youtube.com', activeTabId)),
                                  _searchTile(Icons.mail_outline, 'mail.google.com', 'Gmail',
                                    () => _submitSearch('mail.google.com', activeTabId)),
                                  _searchTile(Icons.code, 'github.com', 'GitHub',
                                    () => _submitSearch('github.com', activeTabId)),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              
            // 4. Profile Swapping Overlay
            if (profileState.isSwapping)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.5),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(activeProfile.color)),
                      const SizedBox(height: 16),
                      Text(
                        'Switching to ${activeProfile.name}...',
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _navButton(IconData icon, {bool enabled = true, Color? iconColor, VoidCallback? onTap}) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: 34, height: 34,
      child: IconButton(
        icon: Icon(icon, size: 18),
        color: iconColor ?? cs.onSurface.withOpacity(enabled ? 0.6 : 0.25),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        onPressed: enabled ? onTap : null,
      ),
    );
  }

  Widget _dockButton(IconData icon, {required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 44, height: 44,
        child: Icon(icon, size: 22, color: color),
      ),
    );
  }

  Widget _searchTile(IconData icon, String text, String subtitle, VoidCallback onTap) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 18, color: cs.onSurface.withOpacity(0.45)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: cs.onSurface)),
                  Text(subtitle, style: TextStyle(fontSize: 12, color: cs.onSurface.withOpacity(0.4))),
                ],
              ),
            ),
            Icon(Icons.north_west, size: 14, color: cs.onSurface.withOpacity(0.15)),
          ],
        ),
      ),
    );
  }
}
