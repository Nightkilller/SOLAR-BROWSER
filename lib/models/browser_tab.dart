import 'package:uuid/uuid.dart';

class BrowserTab {
  final String id;
  final String title;
  final String url;
  final String? faviconUrl;
  final double progress;
  final bool isLoading;
  final bool isIncognito;
  final bool isLocked;
  final bool canGoBack;
  final bool canGoForward;

  BrowserTab({
    required this.id,
    this.title = 'New Tab',
    this.url = 'about:blank',
    this.faviconUrl,
    this.progress = 0.0,
    this.isLoading = false,
    this.isIncognito = false,
    this.isLocked = false,
    this.canGoBack = false,
    this.canGoForward = false,
  });

  factory BrowserTab.create({bool isIncognito = false}) {
    return BrowserTab(
      id: const Uuid().v4(),
      isIncognito: isIncognito,
    );
  }

  BrowserTab copyWith({
    String? title,
    String? url,
    String? faviconUrl,
    double? progress,
    bool? isLoading,
    bool? isIncognito,
    bool? isLocked,
    bool? canGoBack,
    bool? canGoForward,
  }) {
    return BrowserTab(
      id: id,
      title: title ?? this.title,
      url: url ?? this.url,
      faviconUrl: faviconUrl ?? this.faviconUrl,
      progress: progress ?? this.progress,
      isLoading: isLoading ?? this.isLoading,
      isIncognito: isIncognito ?? this.isIncognito,
      isLocked: isLocked ?? this.isLocked,
      canGoBack: canGoBack ?? this.canGoBack,
      canGoForward: canGoForward ?? this.canGoForward,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'url': url,
      'faviconUrl': faviconUrl,
      'isIncognito': isIncognito ? 1 : 0,
      'isLocked': isLocked ? 1 : 0,
    };
  }

  factory BrowserTab.fromMap(Map<String, dynamic> map) {
    return BrowserTab(
      id: map['id'] as String,
      title: map['title'] as String,
      url: map['url'] as String,
      faviconUrl: map['faviconUrl'] as String?,
      isIncognito: (map['isIncognito'] as int) == 1,
      isLocked: (map['isLocked'] as int) == 1,
    );
  }
}
