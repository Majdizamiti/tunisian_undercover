import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/game_fx.dart';
import '../theme/sidi_bou_widgets.dart';

/// Screen displaying the session scoreboard and player standings.
class ScoreboardScreen extends StatelessWidget {
  const ScoreboardScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    final scores = state.sortedScoreboard;

    return GameScaffold(
      body: Column(
        children: [
          TileDotHeader(
            title: 'جدول النقاط والترتيب',
            subtitle: scores.isEmpty
                ? 'لا توجد جولات مكتملة بعد'
                : '${scores.length} لاعبين في الترتيب العام',
            leading: IconButton(
              tooltip: 'رجوع',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            ),
            trailing: scores.isNotEmpty
                ? IconButton(
                    tooltip: 'إعادة ضبط النقاط',
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: const Text('إعادة ضبط جدول النقاط؟'),
                          content: const Text(
                            'سيتم مسح جميع النقاط والانتصارات المسجلة في هذه الجلسة.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(c).pop(),
                              child: const Text('إلغاء'),
                            ),
                            FilledButton(
                              onPressed: () {
                                state.resetScoreboard();
                                Navigator.of(c).pop();
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.terracotta,
                              ),
                              child: const Text('مسح النقاط'),
                            ),
                          ],
                        ),
                      );
                    },
                    icon: const Icon(Icons.restart_alt_rounded, color: Colors.white),
                  )
                : null,
          ),
          Expanded(
            child: scores.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: p.saffronSoft,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.emoji_events_outlined,
                              size: 40,
                              color: AppColors.saffronDeep,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'جدول النقاط فارغ',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  color: p.heading,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'العبوا الجولة الأولى وتنافسوا على الصدارة!\nتتسجل النقاط أوتوماتيك بعد كل جولة.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: p.mutedInk,
                              fontSize: 14,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: scores.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final score = scores[index];
                      final rank = index + 1;
                      return _ScoreRow(
                        score: score,
                        rank: rank,
                        colorIndex: index,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({
    required this.score,
    required this.rank,
    required this.colorIndex,
  });

  final PlayerScore score;
  final int rank;
  final int colorIndex;

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;

    final (rankBadgeBg, rankBadgeFg, rankIcon) = switch (rank) {
      1 => (
          p.saffronSoft,
          p.saffronText,
          Icons.emoji_events_rounded,
        ),
      2 => (
          p.accentBlue.withValues(alpha: 0.18),
          p.accentBlue,
          Icons.military_tech_rounded,
        ),
      3 => (
          p.terracottaSoft,
          p.terracottaText,
          Icons.military_tech_outlined,
        ),
      _ => (
          p.tile,
          p.mutedInk,
          null,
        ),
    };

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: rank == 1
              ? AppColors.saffron.withValues(alpha: 0.6)
              : p.border,
          width: rank == 1 ? 1.8 : 1.2,
        ),
        boxShadow: p.shadow(blur: 10, y: 4),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: rankBadgeBg,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: rankIcon != null
                  ? Icon(rankIcon, color: rankBadgeFg, size: 20)
                  : Text(
                      '#$rank',
                      style: TextStyle(
                        color: rankBadgeFg,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          PlayerAvatar(name: score.name, colorIndex: colorIndex),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  score.name,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: p.heading,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${score.wins} فوز · ${score.gamesPlayed} جولات',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.mutedInk,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: rank == 1 ? AppColors.goldGradient : null,
                  color: rank == 1 ? null : p.tile,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${score.totalPoints} ن',
                  style: TextStyle(
                    color: rank == 1 ? AppColors.ink : p.heading,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
              ),
              if (score.lastRoundPoints != 0) ...[
                const SizedBox(height: 4),
                Text(
                  score.lastRoundPoints > 0
                      ? '+${score.lastRoundPoints} في آخر جولة'
                      : '${score.lastRoundPoints} في آخر جولة',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: score.lastRoundPoints > 0
                        ? p.oliveText
                        : p.terracottaText,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
