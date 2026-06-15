import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../profiles/providers/profile_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _selectedTheme = 'Dark Theme';
  String _searchEngine = 'Google';
  bool _searchSuggestions = true;
  bool _quickSearch = false;
  bool _autoFill = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: cs.surface,
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: true,
        leading: const SizedBox.shrink(),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // Appearance Section
          _buildSectionHeader('Appearance', cs),
          _buildSettingsCard(cs, [
            _buildRadioTile('Automatic', _selectedTheme == 'Automatic', () {
              setState(() => _selectedTheme = 'Automatic');
            }, cs),
            _divider(cs),
            _buildRadioTile('Light Theme', _selectedTheme == 'Light Theme', () {
              setState(() => _selectedTheme = 'Light Theme');
            }, cs),
            _divider(cs),
            _buildRadioTile('Dark Theme', _selectedTheme == 'Dark Theme', () {
              setState(() => _selectedTheme = 'Dark Theme');
            }, cs, isSelected: true),
          ]),

          const SizedBox(height: 24),

          // General Section
          _buildSectionHeader('General', cs),
          _buildSettingsCard(cs, [
            _buildNavigationTile('Downloads', 'Phone', Icons.download_outlined, cs),
            _divider(cs),
            _buildNavigationTile('Favorites', 'My Favorites', Icons.star_border, cs),
            _divider(cs),
            _buildSwitchTile('AutoFill', _autoFill, (v) {
              setState(() => _autoFill = v);
            }, cs),
          ]),

          const SizedBox(height: 24),

          // Search Section
          _buildSectionHeader('Search', cs),
          _buildSettingsCard(cs, [
            _buildNavigationTile('Search Engine', _searchEngine, Icons.search, cs),
            _divider(cs),
            _buildSwitchTile('Search Engine Suggestions', _searchSuggestions, (v) {
              setState(() => _searchSuggestions = v);
            }, cs),
            _divider(cs),
            _buildSwitchTile('Quick Website Search', _quickSearch, (v) {
              setState(() => _quickSearch = v);
            }, cs),
          ]),

          const SizedBox(height: 24),

          // Account Section
          _buildSectionHeader('Account', cs),
          _buildSettingsCard(cs, [
            _buildAccountTile(cs),
          ]),

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF8B7EC8),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSettingsCard(ColorScheme cs, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(children: children),
    );
  }

  Widget _divider(ColorScheme cs) {
    return Divider(
      height: 1,
      indent: 16,
      endIndent: 16,
      color: cs.onSurface.withOpacity(0.06),
    );
  }

  Widget _buildRadioTile(String title, bool isActive, VoidCallback onTap, ColorScheme cs, {bool isSelected = false}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isActive ? const Color(0xFF8B7EC8) : cs.onSurface.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: isActive
                    ? Center(
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF8B7EC8),
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: cs.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationTile(String title, String value, IconData icon, ColorScheme cs) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {},
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: cs.onSurface,
                  ),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  color: cs.onSurface.withOpacity(0.5),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: cs.onSurface.withOpacity(0.3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSwitchTile(String title, bool value, ValueChanged<bool> onChanged, ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: cs.onSurface,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: const Color(0xFF8B7EC8),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountTile(ColorScheme cs) {
    final profileState = ref.watch(profileProvider);
    final activeProfile = profileState.activeProfile;
    final email = activeProfile.email;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showEmailDialog(activeProfile),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: activeProfile.color.withOpacity(0.2),
                child: Text(
                  activeProfile.name[0].toUpperCase(),
                  style: TextStyle(
                    color: activeProfile.color,
                    fontWeight: FontWeight.bold,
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
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                    if (email != null && email.isNotEmpty)
                      Text(
                        email,
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurface.withOpacity(0.5),
                        ),
                      )
                    else
                      Text(
                        'Tap to add email',
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurface.withOpacity(0.35),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: cs.onSurface.withOpacity(0.3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEmailDialog(UserProfile profile) {
    final controller = TextEditingController(text: profile.email ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Set Email', style: TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            hintText: 'you@gmail.com',
            prefixIcon: const Icon(Icons.email_outlined),
            filled: true,
            fillColor: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.3),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final email = controller.text.trim();
              if (email.isNotEmpty) {
                ref.read(profileProvider.notifier).updateProfileEmail(profile.id, email);
              }
              Navigator.pop(ctx);
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF8B7EC8),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
