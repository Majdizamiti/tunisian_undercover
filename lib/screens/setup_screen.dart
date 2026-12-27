import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/word_pack.dart';
import '../game.dart';
import '../services/game_audio.dart';
import '../theme/app_colors.dart';
import '../theme/sidi_bou_widgets.dart';
import '../theme/special_role_ui.dart';
import 'adult_age_gate_screen.dart';
import 'deal_splash.dart';
import 'packs_screen.dart';
import 'reveal_screen.dart';
import 'special_roles_page.dart';

/// Interactive Setup lobby with live avatar ribbon, animated role balance bar,
/// bouncy steppers, icon-coded pack chips, and golden deal CTA.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.state});

  final AppState state;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final TextEditingController _nameController = TextEditingController();
  String? _errorText;

  AppState get state => widget.state;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _addPlayer() {
    final err = state.addPlayer(_nameController.text);
    if (err == null) {
      unawaited(GameAudio.instance.play(GameSfx.select));
    }
    setState(() {
      _errorText = err;
      if (err == null) {
        _nameController.clear();
      }
    });
  }

  Future<void> _renamePlayer(int index, String currentName) async {
    final controller = TextEditingController(text: currentName);
    final updated = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تبديل اسم اللاعب'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(labelText: 'الاسم'),
          onSubmitted: (value) {
            FocusScope.of(context).unfocus();
            Navigator.of(context).pop(value);
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              FocusScope.of(context).unfocus();
              Navigator.of(context).pop();
            },
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              FocusScope.of(context).unfocus();
              Navigator.of(context).pop(controller.text);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    Future.delayed(const Duration(milliseconds: 200), () {
      controller.dispose();
    });

    if (updated != null) {
      final err = state.updatePlayerName(index, updated);
      if (err != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err)),
        );
      }
    }
  }

  Future<void> _onSelectAdult() async {
    if (state.trySelectMode(PackMode.adult)) return;
    final optedIn = await AdultAgeGateScreen.show(context);
    if (optedIn && mounted) {
      state.enableAdultMode();
    }
  }

  Future<void> _dealRoles() async {
    final err = state.startNewGame();
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err)),
      );
      return;
    }
    unawaited(GameAudio.instance.play(GameSfx.deal));
    await showDealSplash(context);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      gameRoute(RevealScreen(state: state)),
    );
  }

  Future<void> _showSavedGroupsDialog(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final savedGroups = state.savedPlayerGroups;
            final currentPlayers = state.playerNames;

            final p = context.sidi;
            return Container(
              decoration: BoxDecoration(
                color: p.wall,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              ),
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: p.border,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'مجموعات اللاعبين المحفوظة (${savedGroups.length}/3)',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: p.heading,
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 14),
                  if (currentPlayers.isNotEmpty && savedGroups.length < 3) ...[
                    FilledButton.icon(
                      onPressed: () async {
                        final nameController = TextEditingController();
                        final groupName = await showDialog<String>(
                          context: dialogContext,
                          builder: (c) => AlertDialog(
                            title: const Text('احفظ المجموعة الحالية'),
                            content: TextField(
                              controller: nameController,
                              autofocus: true,
                              decoration: const InputDecoration(
                                labelText: 'اسم المجموعة (مثال: أصحابي)',
                              ),
                              onSubmitted: (v) => Navigator.of(c).pop(v),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(c).pop(),
                                child: const Text('إلغاء'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.of(c).pop(nameController.text),
                                child: const Text('حفظ'),
                              ),
                            ],
                          ),
                        );
                        Future.delayed(const Duration(milliseconds: 200), () {
                          nameController.dispose();
                        });
                        if (groupName != null && groupName.trim().isNotEmpty) {
                          final err = state.saveCurrentPlayerGroup(groupName);
                          if (err != null && mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(err)),
                            );
                          } else {
                            setSheetState(() {});
                          }
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.saffron,
                        foregroundColor: AppColors.ink,
                      ),
                      icon: const Icon(Icons.bookmark_add_rounded),
                      label: const Text('احفظ اللاعبين الحاليين كمجموعة جديدة'),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (savedGroups.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'ما فما حتى مجموعة محفوظة.\nأنشئ مجموعة لاعبين واضغط على "احفظ اللاعبين الحاليين".',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.mutedInk, height: 1.4),
                      ),
                    )
                  else
                    for (final group in savedGroups) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      group.name,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                        color: p.heading,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${group.players.length} لاعبين: ${group.players.join("، ")}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: p.mutedInk,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  FilledButton(
                                    onPressed: () {
                                      state.loadPlayerGroup(group);
                                      Navigator.of(dialogContext).pop();
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'تم تحميل مجموعة "${group.name}" بنجاح!',
                                          ),
                                        ),
                                      );
                                    },
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.sidiBlue,
                                      minimumSize: const Size(70, 36),
                                    ),
                                    child: const Text('استعمل'),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'تعديل الاسم',
                                        iconSize: 18,
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 32,
                                          minHeight: 32,
                                        ),
                                        onPressed: () async {
                                          final ctrl = TextEditingController(text: group.name);
                                          final newName = await showDialog<String>(
                                            context: dialogContext,
                                            builder: (c) => AlertDialog(
                                              title: const Text('تبديل اسم المجموعة'),
                                              content: TextField(
                                                controller: ctrl,
                                                autofocus: true,
                                                decoration: const InputDecoration(
                                                  labelText: 'الاسم الجديد',
                                                ),
                                                onSubmitted: (v) => Navigator.of(c).pop(v),
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () => Navigator.of(c).pop(),
                                                  child: const Text('إلغاء'),
                                                ),
                                                FilledButton(
                                                  onPressed: () => Navigator.of(c).pop(ctrl.text),
                                                  child: const Text('حفظ'),
                                                ),
                                              ],
                                            ),
                                          );
                                          ctrl.dispose();
                                          if (newName != null && newName.trim().isNotEmpty) {
                                            state.updatePlayerGroup(group.name, newName);
                                            setSheetState(() {});
                                          }
                                        },
                                        icon: const Icon(Icons.edit_outlined),
                                      ),
                                      IconButton(
                                        tooltip: 'حذف',
                                        iconSize: 18,
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 32,
                                          minHeight: 32,
                                        ),
                                        onPressed: () {
                                          state.deletePlayerGroup(group.name);
                                          setSheetState(() {});
                                        },
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: AppColors.terracotta,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = context.sidi;
        final players = state.playerNames;
        final maxOutsiders = Game.maxOutsidersFor(players.length);
        final totalOutsiders = state.undercoverCount + state.mrWhiteCount;
        final modePacks = [
          ...state.builtInPacksForMode(state.selectedMode),
          if (state.customPack.entries.isNotEmpty) state.customPack,
        ];

        return Scaffold(
          body: Column(
            children: [
              TileDotHeader(
                title: 'إعداد الجولة',
                subtitle: '${players.length} لاعبين · ${state.activePairCount} زوج كلمات مختار',
                leading: IconButton(
                  tooltip: 'رجوع',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                ),
                bottom: SizedBox(
                  height: 44,
                  child: Center(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < players.length; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: PlayerAvatar(
                                name: players[i],
                                colorIndex: i,
                                size: 40,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FadeSlideIn(
                        child: _SectionTitle(
                          title: 'اللاعبين (${players.length}/${Game.maxPlayers})',
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'خلّط ترتيب اللاعبين',
                                onPressed: players.length > 1
                                    ? state.shufflePlayerNames
                                    : null,
                                icon: Icon(
                                  Icons.shuffle_rounded,
                                  color: p.accentBlue,
                                  size: 20,
                                ),
                              ),
                              IconButton(
                                tooltip: 'إعادة ضبط قائمة اللاعبين',
                                onPressed: state.resetDefaultPlayers,
                                icon: Icon(
                                  Icons.restart_alt_rounded,
                                  color: p.mutedInk,
                                  size: 20,
                                ),
                              ),
                              IconButton(
                                tooltip: 'المجموعات المحفوظة (${state.savedPlayerGroups.length}/3)',
                                onPressed: () => _showSavedGroupsDialog(context),
                                icon: Icon(
                                  Icons.bookmarks_rounded,
                                  color: p.saffronText,
                                  size: 20,
                                ),
                              ),
                              AccentBadge(
                                label: 'بين ${Game.minPlayers} و${Game.maxPlayers}',
                                backgroundColor: p.tile,
                                foregroundColor: p.heading,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      FadeSlideIn(
                        delayMs: 40,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _nameController,
                                        textInputAction: TextInputAction.done,
                                        onChanged: (_) => setState(() {}),
                                        decoration: InputDecoration(
                                          hintText: 'زيد اسم لاعب جديد',
                                          errorText: _errorText,
                                          prefixIcon: const Icon(Icons.person_outline_rounded),
                                          suffixIcon: _nameController.text.isNotEmpty
                                              ? IconButton(
                                                  icon: const Icon(
                                                    Icons.clear_rounded,
                                                    size: 18,
                                                  ),
                                                  onPressed: () => setState(() {
                                                    _nameController.clear();
                                                  }),
                                                )
                                              : null,
                                        ),
                                        onSubmitted: (_) => _addPlayer(),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    FilledButton(
                                      onPressed: players.length < Game.maxPlayers
                                          ? _addPlayer
                                          : null,
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(54, 54),
                                        padding: const EdgeInsets.symmetric(horizontal: 14),
                                        backgroundColor: AppColors.sidiBlue,
                                      ),
                                      child: const Icon(Icons.person_add_alt_1_rounded),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                if (players.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      children: [
                                        Icon(
                                          Icons.group_add_rounded,
                                          size: 36,
                                          color: p.accentBlue,
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          'مجموعة اللاعبين فارغة.\nاكتب اسم لاعب لفوق واضغط على زر الإضافة (+)\n(تحتاج على الأقل 3 لاعبين للبدء).',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: p.heading,
                                            fontWeight: FontWeight.w700,
                                            height: 1.45,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  for (var i = 0; i < players.length; i++) ...[
                                    if (i > 0) const Divider(height: 1),
                                    ListTile(
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                                      leading: PlayerAvatar(name: players[i], colorIndex: i),
                                      title: Text(
                                        players[i],
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15.5,
                                        ),
                                      ),
                                      onTap: () => _renamePlayer(i, players[i]),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            tooltip: 'تعديل ${players[i]}',
                                            onPressed: () => _renamePlayer(i, players[i]),
                                            icon: const Icon(Icons.edit_outlined),
                                          ),
                                          IconButton(
                                            tooltip: 'فسّخ ${players[i]}',
                                            onPressed: () => state.removePlayer(i),
                                            icon: const Icon(
                                              Icons.close_rounded,
                                              color: AppColors.terracotta,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      const FadeSlideIn(
                        delayMs: 80,
                        child: _SectionTitle(title: 'توزيع الأدوار'),
                      ),
                      const SizedBox(height: 10),
                      FadeSlideIn(
                        delayMs: 110,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    ActionChip(
                                      avatar: const Icon(
                                        Icons.theater_comedy_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('1 دخيل'),
                                      onPressed: () {
                                        state.setMrWhiteCount(0);
                                        state.setUndercoverCount(1);
                                      },
                                    ),
                                    if (maxOutsiders >= 2) ...[
                                      ActionChip(
                                        avatar: const Icon(Icons.group_rounded, size: 16),
                                        label: const Text('2 دخلاء'),
                                        onPressed: () {
                                          state.setMrWhiteCount(0);
                                          state.setUndercoverCount(2);
                                        },
                                      ),
                                      ActionChip(
                                        avatar: const Icon(
                                          Icons.psychology_rounded,
                                          size: 16,
                                        ),
                                        label: const Text('1 دخيل + 1 مستر وايت'),
                                        onPressed: () {
                                          state.setUndercoverCount(1);
                                          state.setMrWhiteCount(1);
                                        },
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 12),
                                RoleBalanceBar(
                                  civilCount: state.civilCount,
                                  undercoverCount: state.undercoverCount,
                                  mrWhiteCount: state.mrWhiteCount,
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: p.oliveSoft,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Center(
                                        child: Icon(
                                          Icons.verified_rounded,
                                          size: 20,
                                          color: p.oliveText,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'المدنيين',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 15.5,
                                            ),
                                          ),
                                          Text(
                                            'يتحسبوا أوتوماتيك (على الأقل 2)',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color: p.mutedInk,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    AccentBadge(
                                      label: '${state.civilCount}',
                                      backgroundColor: p.oliveSoft,
                                      foregroundColor: p.oliveText,
                                    ),
                                  ],
                                ),
                                const Divider(height: 18),
                                RoleStepperRow(
                                  title: 'الدخيل',
                                  subtitle: 'ياخذ كلمة قريبة من كلمة المدنيين',
                                  count: state.undercoverCount,
                                  color: p.terracottaText,
                                  onDecrement: (state.undercoverCount > 0 &&
                                          totalOutsiders > 1)
                                      ? () => state.setUndercoverCount(
                                            state.undercoverCount - 1,
                                          )
                                      : null,
                                  onIncrement: totalOutsiders < maxOutsiders
                                      ? () => state.setUndercoverCount(
                                            state.undercoverCount + 1,
                                          )
                                      : null,
                                ),
                                const Divider(height: 18),
                                RoleStepperRow(
                                  title: 'مستر وايت',
                                  subtitle: 'ما عندوش كلمة وينجم يخمن لو خرج',
                                  count: state.mrWhiteCount,
                                  color: p.saffronText,
                                  onDecrement: (state.mrWhiteCount > 0 &&
                                          totalOutsiders > 1)
                                      ? () => state.setMrWhiteCount(
                                            state.mrWhiteCount - 1,
                                          )
                                      : null,
                                  onIncrement: totalOutsiders < maxOutsiders
                                      ? () => state.setMrWhiteCount(
                                            state.mrWhiteCount + 1,
                                          )
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      FadeSlideIn(
                        delayMs: 125,
                        child: _SectionTitle(
                          title: 'الأدوار الخاصة (${state.enabledSpecialRoles.length})',
                          trailing: TextButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                gameRoute(SpecialRolesPage(state: state)),
                              );
                            },
                            icon: const Icon(Icons.tune_rounded, size: 18),
                            label: const Text('تخصيص الأدوار'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      FadeSlideIn(
                        delayMs: 135,
                        child: _SpecialRolesCard(
                          state: state,
                          playerCount: players.length,
                        ),
                      ),
                      const SizedBox(height: 22),
                      FadeSlideIn(
                        delayMs: 140,
                        child: _SectionTitle(
                          title: 'حزم الكلمات',
                          trailing: TextButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                gameRoute(PacksScreen(state: state)),
                              );
                            },
                            icon: const Icon(Icons.tune_rounded, size: 18),
                            label: const Text('إدارة الكلمات'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ContentModeSelector(
                        isAdultSelected: state.selectedMode == PackMode.adult,
                        adultUnlocked: state.adultModeOptedIn,
                        onSelectSimple: () => state.trySelectMode(PackMode.simple),
                        onSelectAdult: _onSelectAdult,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final pack in modePacks)
                            FilterChip(
                              avatar: Icon(
                                packIconForId(pack.id),
                                size: 18,
                                color: state.selectedPackIds.contains(pack.id)
                                    ? Colors.white
                                    : AppColors.sidiBlue,
                              ),
                              selected: state.selectedPackIds.contains(pack.id),
                              label: Text('${pack.name} (${pack.entries.length})'),
                              onSelected: (_) => state.togglePackSelection(pack.id),
                              showCheckmark: false,
                            ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      GradientActionButton(
                        label: players.length < Game.minPlayers
                            ? 'زيد على الأقل ${Game.minPlayers} لاعبين (${players.length}/${Game.minPlayers})'
                            : 'وزّع الأدوار',
                        icon: Icons.casino_rounded,
                        gradient: AppColors.goldGradient,
                        foregroundColor: AppColors.ink,
                        shadowColor: AppColors.saffronDeep,
                        minHeight: 60,
                        onPressed: players.length >= Game.minPlayers ? _dealRoles : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: context.sidi.heading,
                ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _SpecialRolesCard extends StatelessWidget {
  const _SpecialRolesCard({
    required this.state,
    required this.playerCount,
  });

  final AppState state;
  final int playerCount;

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    final enabledRoles = state.enabledSpecialRoles;

    return Card(
      key: const ValueKey('open_special_roles_card'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: p.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          Navigator.of(context).push(
            gameRoute(SpecialRolesPage(state: state)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.saffronSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.sports_esports_rounded,
                      color: AppColors.saffronDeep,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'الأدوار الخاصة',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15.5,
                            color: p.heading,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          enabledRoles.isEmpty
                              ? 'انقر هنا لاختيار الأدوار الإضافية'
                              : '${enabledRoles.length} أدوار مفعّلة حالياً',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: p.mutedInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_left_rounded,
                    color: p.heading,
                  ),
                ],
              ),
              if (enabledRoles.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final role in enabledRoles)
                      Chip(
                        avatar: SpecialRoleBadgeImage(
                          role: role,
                          imageSize: 20,
                        ),
                        label: Text(
                          role.info.name,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: p.heading,
                          ),
                        ),
                        backgroundColor: p.tile,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(99),
                          side: BorderSide(color: p.border),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
