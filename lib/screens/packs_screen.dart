import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/word_pack.dart';
import '../services/game_audio.dart';
import '../theme/app_colors.dart';
import '../theme/game_fx.dart';
import '../theme/sidi_bou_widgets.dart';
import 'adult_age_gate_screen.dart';

/// Vibrant Word Packs gallery and editor for personal custom pairs.
class PacksScreen extends StatelessWidget {
  const PacksScreen({super.key, required this.state});

  final AppState state;

  Future<void> _onSelectAdult(BuildContext context) async {
    unawaited(GameAudio.instance.play(GameSfx.select));
    if (state.trySelectMode(PackMode.adult)) return;
    final optedIn = await AdultAgeGateScreen.show(context);
    if (optedIn && context.mounted) {
      state.enableAdultMode();
      unawaited(GameAudio.instance.play(GameSfx.sparkle));
    }
  }

  Future<void> _openCustomPairDialog(
    BuildContext context, {
    int? editIndex,
    WordEntry? existing,
  }) async {
    final civilController = TextEditingController(text: existing?.civil ?? '');
    final undercoverController =
        TextEditingController(text: existing?.undercover ?? '');
    final civilArabiziController =
        TextEditingController(text: existing?.civilArabizi ?? '');
    final undercoverArabiziController =
        TextEditingController(text: existing?.undercoverArabizi ?? '');
    String? errorMessage;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            void save() {
              final entry = WordEntry(
                civil: civilController.text.trim(),
                undercover: undercoverController.text.trim(),
                civilArabizi: civilArabiziController.text.trim().isEmpty
                    ? null
                    : civilArabiziController.text.trim(),
                undercoverArabizi: undercoverArabiziController.text.trim().isEmpty
                    ? null
                    : undercoverArabiziController.text.trim(),
              );
              final err = editIndex == null
                  ? state.addCustomPair(entry)
                  : state.updateCustomPair(editIndex, entry);
              if (err != null) {
                setDialogState(() => errorMessage = err);
              } else {
                unawaited(GameAudio.instance.play(GameSfx.select));
                FocusScope.of(dialogContext).unfocus();
                Navigator.of(dialogContext).pop();
              }
            }

            return AlertDialog(
              title: Row(
                children: [
                  const Icon(Icons.auto_awesome_rounded, color: AppColors.saffronDark),
                  const SizedBox(width: 8),
                  Text(editIndex == null ? 'زيد زوج كلمات' : 'عدّل زوج الكلمات'),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: civilController,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        labelText: 'كلمة المدنيين (بالعربية)',
                        prefixIcon: const Icon(Icons.verified_rounded, color: AppColors.olive),
                        suffixIcon: civilController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                onPressed: () => setDialogState(() => civilController.clear()),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: undercoverController,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        labelText: 'كلمة الدخيل (بالعربية)',
                        prefixIcon: const Icon(Icons.theater_comedy_rounded, color: AppColors.terracotta),
                        suffixIcon: undercoverController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                onPressed: () => setDialogState(() => undercoverController.clear()),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: civilArabiziController,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        labelText: 'أرابيزي المدنيين (اختياري)',
                        suffixIcon: civilArabiziController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                onPressed: () => setDialogState(() => civilArabiziController.clear()),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: undercoverArabiziController,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        labelText: 'أرابيزي الدخيل (اختياري)',
                        suffixIcon: undercoverArabiziController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                onPressed: () => setDialogState(() => undercoverArabiziController.clear()),
                              )
                            : null,
                      ),
                    ),
                    if (errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.terracottaSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          errorMessage!,
                          style: const TextStyle(
                            color: AppColors.terracotta,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    FocusScope.of(dialogContext).unfocus();
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: save,
                  child: const Text('حفظ'),
                ),
              ],
            );
          },
        );
      },
    );

    Future.delayed(const Duration(milliseconds: 200), () {
      civilController.dispose();
      undercoverController.dispose();
      civilArabiziController.dispose();
      undercoverArabiziController.dispose();
    });
  }

  Future<void> _clearAllCustomPairsWithConfirmation(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تأكيد مسح كل الكلمات'),
        content: const Text('متأكد تحب تسيّخ كل الكلمات الخاصة بك؟ العمليّة هذه ما فيهاش رجوع.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.terracotta,
            ),
            child: const Text('أكيد، فسّخ الكل'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      unawaited(GameAudio.instance.play(GameSfx.sting));
      state.clearAllCustomPairs();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = context.sidi;
        final modePacks = state.builtInPacksForMode(state.selectedMode);
        final customEntries = state.customPack.entries;

        return GameScaffold(
          body: Column(
            children: [
          TileDotHeader(
            title: 'كلماتي وحزم الكلمات',
            subtitle: 'اختار الحزم أو زيد أزواجك الخاصة أوفلاين',
            leading: IconButton(
              tooltip: 'رجوع',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            ),
            trailing: IconButton(
              tooltip: 'تفحّص تحديثات الحزم',
              onPressed: state.isSyncing
                  ? null
                  : () async {
                      final result = await state.syncPacks(force: true);
                      if (context.mounted && result.message != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(result.message!)),
                        );
                      }
                    },
              icon: state.isSyncing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.sync_rounded, color: Colors.white),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ContentModeSelector(
                    isAdultSelected: state.selectedMode == PackMode.adult,
                    adultUnlocked: state.adultModeOptedIn,
                    onSelectSimple: () {
                      unawaited(GameAudio.instance.play(GameSfx.select));
                      state.trySelectMode(PackMode.simple);
                    },
                    onSelectAdult: () => _onSelectAdult(context),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          state.selectedMode == PackMode.simple
                              ? 'الحزم البسيطة (${modePacks.length})'
                              : 'حزم الكبار +18 (${modePacks.length})',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: p.heading,
                              ),
                        ),
                      ),
                      TextButton(
                        onPressed: state.selectAllPacksForCurrentMode,
                        child: const Text('تحديد الكل'),
                      ),
                      TextButton(
                        onPressed: state.deselectAllPacksForCurrentMode,
                        child: const Text('إلغاء التحديد'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < modePacks.length; i++) ...[
                    FadeSlideIn(
                      delayMs: (i * 35).clamp(0, 220),
                      child: _PackTileCard(
                        pack: modePacks[i],
                        selected: state.selectedPackIds.contains(modePacks[i].id),
                        onTap: () => state.togglePackSelection(modePacks[i].id),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'كلماتي الخاصة (${customEntries.length})',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: p.heading,
                              ),
                        ),
                      ),
                      if (customEntries.isNotEmpty)
                        IconButton(
                          tooltip: 'مسح كل الكلمات الخاصة',
                          onPressed: () =>
                              _clearAllCustomPairsWithConfirmation(context),
                          icon: const Icon(
                            Icons.delete_sweep_rounded,
                            color: AppColors.terracotta,
                          ),
                        ),
                      const SizedBox(width: 4),
                      FilledButton.icon(
                        onPressed: () => _openCustomPairDialog(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.saffron,
                          foregroundColor: AppColors.ink,
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('زيد زوج'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (customEntries.isEmpty)
                    Card(
                      color: p.tile,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 32,
                              color: p.accentBlue,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'مازال ما زدت حتى زوج كلمات خاص.\nانزل على "زيد زوج" باش تعمل حزمتك!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: p.heading,
                                fontWeight: FontWeight.w700,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Card(
                      child: Column(
                        children: [
                          CheckboxListTile(
                            value: state.selectedPackIds.contains(AppState.customPackId),
                            onChanged: (_) =>
                                state.togglePackSelection(AppState.customPackId),
                            title: const Text(
                              'دخل "كلماتي الخاصة" في اللعب',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
                          ),
                          const Divider(height: 1),
                          for (var i = 0; i < customEntries.length; i++) ...[
                            if (i > 0) const Divider(height: 1),
                            ListTile(
                              title: Text(
                                '${customEntries[i].civil}  ↔  ${customEntries[i].undercover}',
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                              subtitle: (customEntries[i].civilArabizi != null ||
                                      customEntries[i].undercoverArabizi != null)
                                  ? Text(
                                      '${customEntries[i].civilArabizi ?? ''} / ${customEntries[i].undercoverArabizi ?? ''}',
                                    )
                                  : null,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'عدّل',
                                    onPressed: () => _openCustomPairDialog(
                                      context,
                                      editIndex: i,
                                      existing: customEntries[i],
                                    ),
                                    icon: const Icon(Icons.edit_outlined),
                                  ),
                                  IconButton(
                                    tooltip: 'فسّخ',
                                    onPressed: () => state.removeCustomPair(i),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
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

class _PackTileCard extends StatelessWidget {
  const _PackTileCard({
    required this.pack,
    required this.selected,
    required this.onTap,
  });

  final WordPack pack;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    final preview = pack.entries.take(2).map((e) => e.civil).join('، ');
    final accent = pack.mode == PackMode.adult
        ? p.terracottaText
        : p.accentBlue;

    return Semantics(
      button: true,
      selected: selected,
      child: BouncyTap(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          decoration: BoxDecoration(
            color: selected
                ? (pack.mode == PackMode.adult
                    ? p.terracottaSoft
                    : p.tile)
                : p.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? accent : p.border,
              width: selected ? 2.2 : 1.2,
            ),
            boxShadow: selected
                ? p.shadow(color: accent, blur: 14, y: 5)
                : p.shadow(blur: 8, y: 3),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: selected ? accent : accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    packIconForId(pack.id),
                    color: selected ? Colors.white : accent,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pack.name,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: p.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${pack.entries.length} زوج (${pack.wordCount} كلمة) · $preview...',
                        style: TextStyle(
                          color: p.mutedInk,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Icon(
                      selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                      color: selected ? accent : p.border,
                      size: 24,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'v${pack.version}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
