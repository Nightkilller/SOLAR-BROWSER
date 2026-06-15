import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/tab_provider.dart';
import '../providers/tab_lock_provider.dart';

class TabSwitcherSheet extends ConsumerWidget {
  const TabSwitcherSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tabState = ref.watch(tabProvider);
    final activeTabId = tabState.activeTabId;
    final currentTabs = tabState.currentTabs;

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Drag handle
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          
          // Header with Incognito Toggle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tabState.isIncognito ? 'Private Tabs' : 'Tabs',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: tabState.isIncognito ? const Color(0xFFA855F7) : null,
                  ),
                ),
                // Toggle switch
                Row(
                  children: [
                    Icon(
                      Icons.security_outlined,
                      size: 18,
                      color: tabState.isIncognito ? const Color(0xFFA855F7) : null,
                    ),
                    const SizedBox(width: 8),
                    Switch(
                      value: tabState.isIncognito,
                      activeColor: const Color(0xFFA855F7),
                      onChanged: (value) {
                        ref.read(tabProvider.notifier).toggleIncognitoMode(value);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          
          // Grid View of Tabs
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 0.85,
              ),
              itemCount: currentTabs.length,
              itemBuilder: (context, index) {
                final tab = currentTabs[index];
                final isActive = tab.id == activeTabId;
                
                final isTabLocked = tab.isLocked;
                final isTabUnlocked = ref.watch(tabLockProvider).contains(tab.id);
                final hidePreview = isTabLocked && !isTabUnlocked;
                
                return GestureDetector(
                  onTap: () {
                    ref.read(tabProvider.notifier).selectTab(tab.id);
                    Navigator.pop(context);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: isActive 
                          ? (tab.isIncognito 
                              ? const Color(0xFFA855F7).withOpacity(0.15) 
                              : Theme.of(context).colorScheme.primary.withOpacity(0.1))
                          : Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isActive 
                            ? (tab.isIncognito ? const Color(0xFFA855F7) : Theme.of(context).colorScheme.primary)
                            : Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
                        width: 2,
                      ),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Tab Title & Close Button
                        Row(
                          children: [
                            if (tab.isLocked)
                              Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: Icon(
                                  Icons.lock,
                                  size: 14,
                                  color: tab.isIncognito
                                      ? const Color(0xFFA855F7)
                                      : Theme.of(context).colorScheme.primary,
                                  ),
                              ),
                            Expanded(
                              child: Text(
                                hidePreview ? 'Locked Tab' : tab.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                ref.read(tabProvider.notifier).closeTab(tab.id);
                              },
                              child: const Icon(Icons.close, size: 18),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        
                        // Tab URL Preview placeholder
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.all(8),
                            alignment: Alignment.center,
                            child: hidePreview
                                ? Icon(
                                    Icons.lock,
                                    size: 28,
                                    color: tab.isIncognito
                                        ? const Color(0xFFA855F7)
                                        : Theme.of(context).colorScheme.primary,
                                  )
                                : Text(
                                    tab.url == 'about:blank' ? 'Blank Page' : tab.url,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                                    ),
                                    maxLines: 4,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          
          // Action Buttons Bottom
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: tabState.isIncognito ? const Color(0xFFA855F7) : Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      ref.read(tabProvider.notifier).createNewTab(
                        url: 'about:blank',
                        isIncognito: tabState.isIncognito,
                      );
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('New Tab', style: TextStyle(fontWeight: FontWeight.bold)),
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
