import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/tab_provider.dart';
import '../providers/history_provider.dart';
import '../providers/tab_lock_provider.dart';
import '../../notes/views/notes_view.dart';
import '../../widgets/glass_box.dart';
import '../../widgets/solar_logo.dart';
import '../../profiles/providers/profile_provider.dart';

// StateProvider to keep track of active InAppWebViewControllers mapped by tab ID
final webViewControllerProvider = StateProvider<Map<String, InAppWebViewController>>((ref) => {});

class WebViewTab extends ConsumerStatefulWidget {
  final String tabId;

  const WebViewTab({
    super.key,
    required this.tabId,
  });

  @override
  ConsumerState<WebViewTab> createState() => _WebViewTabState();
}

class _WebViewTabState extends ConsumerState<WebViewTab> {
  InAppWebViewController? _webViewController;
  PullToRefreshController? _pullToRefreshController;

  @override
  void initState() {
    super.initState();
    
    // Pull to refresh support
    _pullToRefreshController = PullToRefreshController(
      settings: PullToRefreshSettings(
        color: const Color(0xFF6366F1),
      ),
      onRefresh: () async {
        _webViewController?.reload();
      },
    );
  }

  @override
  void dispose() {
    // Clean up controller reference
    if (_webViewController != null) {
      ref.read(webViewControllerProvider.notifier).update((state) {
        final Map<String, InAppWebViewController> updated = Map.from(state);
        updated.remove(widget.tabId);
        return updated;
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Watch tab state to get the current tab URL
    final tabState = ref.watch(tabProvider);
    final tab = tabState.tabs.firstWhere((t) => t.id == widget.tabId, orElse: () => throw Exception('Tab not found'));

    // Check if tab is locked and not authenticated in the current session
    final isLocked = tab.isLocked;
    final isUnlocked = ref.watch(tabLockProvider).contains(widget.tabId);

    if (isLocked && !isUnlocked) {
      final profileState = ref.watch(profileProvider);
      final activeProfile = profileState.activeProfile;
      final brandColor = tabState.isIncognito ? const Color(0xFFA855F7) : activeProfile.color;

      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: GlassBox(
            borderRadius: 28,
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: brandColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: brandColor.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.lock_outline,
                      size: 40,
                      color: brandColor,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Tab is Locked',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This tab belongs to your ${activeProfile.name} profile and requires biometric verification to unlock.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: brandColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.fingerprint),
                    label: const Text(
                      'Unlock Tab',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onPressed: () {
                      ref.read(tabLockProvider.notifier).unlockTab(widget.tabId);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Handle internal Notes page
    if (tab.url == 'solar://notes') {
      if (_webViewController != null) {
        Future.microtask(() {
          ref.read(webViewControllerProvider.notifier).update((state) {
            final Map<String, InAppWebViewController> updated = Map.from(state);
            updated.remove(widget.tabId);
            return updated;
          });
          _webViewController = null;
        });
      }
      return const NotesView();
    }

    // Handle internal empty pages — RICH NEW TAB PAGE
    if (tab.url == 'about:blank' || tab.url.isEmpty) {
      if (_webViewController != null) {
        Future.microtask(() {
          ref.read(webViewControllerProvider.notifier).update((state) {
            final Map<String, InAppWebViewController> updated = Map.from(state);
            updated.remove(widget.tabId);
            return updated;
          });
          _webViewController = null;
        });
      }
      return _buildNewTabPage(context, tab.isIncognito);
    }

    return InAppWebView(
      initialUrlRequest: URLRequest(url: WebUri(tab.url)),
      initialSettings: InAppWebViewSettings(
        useShouldOverrideUrlLoading: true,
        mediaPlaybackRequiresUserGesture: false,
        builtInZoomControls: true,
        displayZoomControls: false,
        supportZoom: true,
        // Premium security setting
        safeBrowsingEnabled: true,
        // Profile isolation support (will be enhanced in Phase 2)
        databaseEnabled: true,
        domStorageEnabled: true,
      ),
      pullToRefreshController: _pullToRefreshController,
      onWebViewCreated: (controller) {
        _webViewController = controller;
        ref.read(webViewControllerProvider.notifier).update((state) {
          return {...state, widget.tabId: controller};
        });
      },
      onLoadStart: (controller, url) {
        if (url != null) {
          ref.read(tabProvider.notifier).updateTab(
            widget.tabId,
            url: url.toString(),
            isLoading: true,
            progress: 0.0,
          );
        }
      },
      onLoadStop: (controller, url) async {
        _pullToRefreshController?.endRefreshing();
        final title = await controller.getTitle();
        final canBack = await controller.canGoBack();
        final canForward = await controller.canGoForward();
        
        if (url != null) {
          ref.read(tabProvider.notifier).updateTab(
            widget.tabId,
            url: url.toString(),
            title: title ?? url.toString(),
            isLoading: false,
            progress: 1.0,
            canGoBack: canBack,
            canGoForward: canForward,
          );

          // Save history if not incognito
          if (!tab.isIncognito) {
            ref.read(historyProvider.notifier).addHistory(
              title ?? url.toString(),
              url.toString(),
            );
          }
        }
      },
      onProgressChanged: (controller, progress) {
        ref.read(tabProvider.notifier).updateTab(
          widget.tabId,
          progress: progress / 100.0,
        );
        if (progress == 100) {
          _pullToRefreshController?.endRefreshing();
        }
      },
      onUpdateVisitedHistory: (controller, url, isReload) async {
        final canBack = await controller.canGoBack();
        final canForward = await controller.canGoForward();
        
        if (url != null) {
          ref.read(tabProvider.notifier).updateTab(
            widget.tabId,
            url: url.toString(),
            canGoBack: canBack,
            canGoForward: canForward,
          );
        }
      },
    );
  }

  /// Rich New Tab Page matching the reference design
  Widget _buildNewTabPage(BuildContext context, bool isIncognito) {
    final cs = Theme.of(context).colorScheme;
    final profileState = ref.watch(profileProvider);
    final activeProfile = profileState.activeProfile;
    
    // Determine greeting based on time
    final hour = DateTime.now().hour;
    String greeting;
    if (hour < 12) {
      greeting = 'Good Morning';
    } else if (hour < 17) {
      greeting = 'Good Afternoon';
    } else {
      greeting = 'Good Evening';
    }

    return Container(
      color: cs.surface,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).padding.bottom + 80,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Bar: Solar Logo + Solar + Menu
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    const SolarLogo(size: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Solar',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface.withOpacity(0.8),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.menu, color: cs.onSurface.withOpacity(0.5)),
                      onPressed: () {},
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Branding — SOLAR text with vibrant indigo-violet-cyan gradient
              Center(
                child: Column(
                  children: [
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [
                          Color(0xFF6366F1), // Indigo
                          Color(0xFF8B5CF6), // Violet
                          Color(0xFF06B6D4), // Cyan
                        ],
                      ).createShader(bounds),
                      child: const Text(
                        'SOLAR',
                        style: TextStyle(
                          fontSize: 54,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 10,
                          color: Colors.white,
                          height: 1.0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isIncognito ? 'Private Browsing' : '$greeting',
                      style: TextStyle(
                        fontSize: 14,
                        color: cs.onSurface.withOpacity(0.4),
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Search Bar - solid white card with subtle shadow and border (no transparency)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: GestureDetector(
                  onTap: () {
                    _triggerSearch();
                  },
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: cs.onSurface.withOpacity(0.1),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Icon(Icons.search, size: 22, color: cs.primary),
                        const SizedBox(width: 12),
                        Text(
                          'Search or type URL',
                          style: TextStyle(
                            fontSize: 15,
                            color: cs.onSurface.withOpacity(0.4),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Quick Links Grid
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 16),
                      child: Text(
                        'Quick Links',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface.withOpacity(0.4),
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    GridView.count(
                      crossAxisCount: 4,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 18,
                      childAspectRatio: 0.85,
                      children: [
                        _buildQuickLink(
                          context, 'Google', Icons.search,
                          const Color(0xFF4285F4),
                          () => _loadUrl('https://www.google.com'),
                        ),
                        _buildQuickLink(
                          context, 'YouTube', Icons.play_circle_fill,
                          const Color(0xFFFF0000),
                          () => _loadUrl('https://www.youtube.com'),
                        ),
                        _buildQuickLink(
                          context, 'Gmail', Icons.mail,
                          const Color(0xFFEA4335),
                          () => _loadUrl('https://mail.google.com'),
                        ),
                        _buildQuickLink(
                          context, 'Notes', Icons.note_alt,
                          const Color(0xFFFFB347),
                          () => _loadUrl('solar://notes'),
                        ),
                        _buildQuickLink(
                          context, 'GitHub', Icons.code,
                          const Color(0xFF333333),
                          () => _loadUrl('https://github.com'),
                        ),
                        _buildQuickLink(
                          context, 'Twitter', Icons.alternate_email,
                          const Color(0xFF1DA1F2),
                          () => _loadUrl('https://x.com'),
                        ),
                        _buildQuickLink(
                          context, 'Reddit', Icons.forum,
                          const Color(0xFFFF4500),
                          () => _loadUrl('https://www.reddit.com'),
                        ),
                        _buildQuickLink(
                          context, 'Wiki', Icons.menu_book,
                          const Color(0xFF7B7B7B),
                          () => _loadUrl('https://en.wikipedia.org'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Account Info Card
              if (activeProfile.email != null && activeProfile.email!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: activeProfile.color.withOpacity(0.15),
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: activeProfile.color.withOpacity(0.15),
                          child: Text(
                            activeProfile.name[0].toUpperCase(),
                            style: TextStyle(
                              color: activeProfile.color,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                activeProfile.name,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: cs.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                activeProfile.email!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onSurface.withOpacity(0.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.verified,
                          color: activeProfile.color.withOpacity(0.6),
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickLink(BuildContext context, String label, IconData icon, Color color, VoidCallback onTap) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: cs.onSurface.withOpacity(0.08),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: cs.onSurface.withOpacity(0.6),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  void _triggerSearch() {
    // Navigate to search by finding BrowserScreen ancestor
    final browserState = context.findAncestorStateOfType<State>();
    // Use a simple approach: update the tab URL trigger
    // We can't directly call _openSearch, so we use a workaround
    // The user taps the search bar on the new tab page, which triggers the browser screen search
    // We achieve this by posting a notification
    NewTabSearchNotification().dispatch(context);
  }

  void _loadUrl(String url) {
    final isInternal = url.startsWith('solar://') || url == 'about:blank';
    if (!isInternal) {
      final controller = ref.read(webViewControllerProvider)[widget.tabId];
      if (controller != null) {
        controller.loadUrl(urlRequest: URLRequest(url: WebUri(url)));
        return;
      }
    }
    ref.read(tabProvider.notifier).updateTab(widget.tabId, url: url);
  }
}

/// Notification to tell BrowserScreen to open the search overlay
class NewTabSearchNotification extends Notification {}
