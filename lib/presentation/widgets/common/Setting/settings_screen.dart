import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:school_system/main.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';

class SettingsScreen extends StatelessWidget {
  final ValueChanged<ThemeMode>? onThemeChanged;

  const SettingsScreen({super.key, this.onThemeChanged});

  void _selectTheme(BuildContext context, ThemeMode mode) {
    context.read<ThemeBloc>().add(ToggleTheme(mode));
    onThemeChanged?.call(mode);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authVM = context.read<AuthViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: SafeArea(
        child: BlocBuilder<ThemeBloc, ThemeState>(
          builder: (context, state) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              children: [
                Text(
                  'PERSONALIZE',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Make SchoolApp comfortable to use.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 22),
                _SettingsSectionTitle(
                  title: 'Appearance',
                  subtitle: 'Choose how SchoolApp looks on this device.',
                ),
                const SizedBox(height: 12),
                _AppearanceCard(
                  selectedMode: state.themeMode,
                  onSelected: (mode) => _selectTheme(context, mode),
                ),
                const SizedBox(height: 28),
                const _SettingsSectionTitle(
                  title: 'Account',
                  subtitle: 'Manage your account access.',
                ),
                const SizedBox(height: 12),
                _SettingsPanel(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 6,
                      ),
                      leading: const _SettingsIcon(
                        icon: Icons.lock_reset_rounded,
                      ),
                      title: const Text('Change password'),
                      subtitle: const Text('Update your sign-in password'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Password settings are not available yet.'),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 70),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 6,
                      ),
                      leading: const _SettingsIcon(
                        icon: Icons.logout_rounded,
                        foregroundColor: Colors.red,
                        backgroundColor: Color(0x1AF04444),
                      ),
                      title: Text(
                        'Log out',
                        style: TextStyle(
                          color: theme.colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text('Sign out of this device'),
                      onTap: () async {
                        await authVM.signOut();
                        if (!context.mounted) return;
                        Navigator.of(context).pushNamedAndRemoveUntil(
                          '/login',
                          (route) => false,
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const _SettingsSectionTitle(
                  title: 'Notifications',
                  subtitle: 'Control how you receive school updates.',
                ),
                const SizedBox(height: 12),
                _SettingsPanel(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 6,
                      ),
                      leading: const _SettingsIcon(
                        icon: Icons.notifications_active_outlined,
                      ),
                      title: const Text('Push notifications'),
                      subtitle: const Text('Notification preferences'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Notification preferences are coming soon.'),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const _SettingsSectionTitle(
                  title: 'About',
                  subtitle: 'Information about SchoolApp.',
                ),
                const SizedBox(height: 12),
                _SettingsPanel(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 6,
                      ),
                      leading: const _SettingsIcon(
                        icon: Icons.privacy_tip_outlined,
                      ),
                      title: const Text('Privacy policy'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {},
                    ),
                    const Divider(height: 1, indent: 70),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 6,
                      ),
                      leading: const _SettingsIcon(
                        icon: Icons.info_outline_rounded,
                      ),
                      title: const Text('About SchoolApp'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {},
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Center(
                  child: Text(
                    'SchoolApp',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SettingsSectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SettingsSectionTitle({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  final ThemeMode selectedMode;
  final ValueChanged<ThemeMode> onSelected;

  const _AppearanceCard({
    required this.selectedMode,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final options = [
      (mode: ThemeMode.light, label: 'Light', detail: 'Bright', icon: Icons.light_mode_rounded),
      (mode: ThemeMode.dark, label: 'Dark', detail: 'Low light', icon: Icons.dark_mode_rounded),
      (mode: ThemeMode.system, label: 'System', detail: 'Device', icon: Icons.settings_suggest_rounded),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(
              theme.brightness == Brightness.dark ? 0.12 : 0.05,
            ),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.palette_outlined,
                color: theme.colorScheme.primary,
                size: 21,
              ),
              const SizedBox(width: 9),
              Text(
                'App theme',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                selectedMode == ThemeMode.system
                    ? 'Follows device'
                    : selectedMode == ThemeMode.dark
                        ? 'Dark selected'
                        : 'Light selected',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = (constraints.maxWidth - 20) / 3;
              return Row(
                children: [
                  for (var index = 0; index < options.length; index++) ...[
                    SizedBox(
                      width: itemWidth,
                      child: _AppearanceOption(
                        label: options[index].label,
                        detail: options[index].detail,
                        icon: options[index].icon,
                        selected: selectedMode == options[index].mode,
                        onTap: () => onSelected(options[index].mode),
                      ),
                    ),
                    if (index != options.length - 1)
                      const SizedBox(width: 10),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Text(
            'Your choice is saved on this device and applies across Admin, Teacher and Student screens.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _AppearanceOption extends StatelessWidget {
  final String label;
  final String detail;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _AppearanceOption({
    required this.label,
    required this.detail,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      label: '$label theme',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 108),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 12),
            decoration: BoxDecoration(
              color: selected
                  ? colors.primaryContainer
                  : colors.surfaceContainerHighest.withOpacity(0.55),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? colors.primary : colors.outlineVariant,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 25,
                  color: selected ? colors.onPrimaryContainer : colors.onSurface,
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: selected ? colors.onPrimaryContainer : colors.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: selected
                        ? colors.onPrimaryContainer.withOpacity(0.8)
                        : colors.onSurfaceVariant,
                  ),
                ),
                if (selected) ...[
                  const SizedBox(height: 5),
                  Icon(
                    Icons.check_circle_rounded,
                    size: 15,
                    color: colors.onPrimaryContainer,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsPanel extends StatelessWidget {
  final List<Widget> children;

  const _SettingsPanel({required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _SettingsIcon extends StatelessWidget {
  final IconData icon;
  final Color? foregroundColor;
  final Color? backgroundColor;

  const _SettingsIcon({
    required this.icon,
    this.foregroundColor,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: backgroundColor ?? colors.primaryContainer,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(
        icon,
        color: foregroundColor ?? colors.onPrimaryContainer,
        size: 21,
      ),
    );
  }
}
