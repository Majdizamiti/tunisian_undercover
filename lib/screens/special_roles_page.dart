import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../special_roles.dart';
import '../theme/app_colors.dart';
import '../theme/sidi_bou_widgets.dart';
import '../theme/special_role_ui.dart';

/// Dedicated special roles selection page.
///
/// Allows the host to enable/disable special roles (Goddess, Mr. Meme, Lovers, etc.)
/// with live validation (e.g., Lovers only available with 5+ players).
class SpecialRolesPage extends StatelessWidget {
  const SpecialRolesPage({
    super.key,
    required this.state,
  });

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    final playerCount = state.playerNames.length;
    final enabled = state.enabledSpecialRoles;

    return Scaffold(
      body: Column(
        children: [
          TileDotHeader(
            title: 'الأدوار الخاصة',
            subtitle: 'اختر الأدوار الإضافية للجولة · $playerCount لاعبين حالياً',
            leading: IconButton(
              tooltip: 'رجوع',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final role in SpecialRole.values) ...[
                    Builder(
                      builder: (context) {
                        final info = role.info;
                        final isEnabled = enabled.contains(role);
                        final isUnlocked = playerCount >= info.minPlayers;

                        return Opacity(
                          opacity: isUnlocked ? 1.0 : 0.55,
                          child: Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: SwitchListTile(
                              key: ValueKey('special_role_switch_${role.name}'),
                              value: isEnabled,
                              onChanged: isUnlocked
                                  ? (_) {
                                      final err = state.toggleSpecialRole(role);
                                      if (err != null && context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text(err)),
                                        );
                                      }
                                    }
                                  : null,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              secondary: SpecialRoleImage(
                                role: role,
                                size: 48,
                                animated: isEnabled,
                                glow: isEnabled,
                                pulse: isEnabled,
                              ),
                              title: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      info.name,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                        color: p.heading,
                                      ),
                                    ),
                                  ),
                                  if (info.minPlayers > 3) ...[
                                    const SizedBox(width: 8),
                                    AccentBadge(
                                      label: '${info.minPlayers}+ لاعبين',
                                      backgroundColor:
                                          isUnlocked ? p.tile : p.saffronSoft,
                                      foregroundColor:
                                          isUnlocked ? p.heading : p.saffronText,
                                    ),
                                  ],
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  info.shortDescription,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: p.mutedInk,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 16),
                  GradientActionButton(
                    label: 'تأكيد الأدوار المختارة',
                    icon: Icons.check_circle_rounded,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
