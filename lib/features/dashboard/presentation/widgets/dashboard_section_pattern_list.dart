import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/university_roadmap_service.dart';
import '../../../../core/widgets/prep_staggered_list.dart';
import '../../../../core/widgets/redesign_components.dart';

class DashboardSectionPatternList extends StatelessWidget {
  final UniversityRoadmapData currentUni;
  final VoidCallback? onViewRoadmap;

  const DashboardSectionPatternList({
    super.key,
    required this.currentUni,
    this.onViewRoadmap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${currentUni.shortCode} Question Pattern Sections',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: colors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Practice each section separately',
                    style: TextStyle(fontSize: 12, color: colors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (onViewRoadmap != null)
              InkWell(
                onTap: onViewRoadmap,
                child: Text(
                  'View Plan',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: colors.tangerine,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        RedesignBlockGrid(children: [
          for (final (idx, sec) in currentUni.sections.indexed)
            PrepStaggeredItem(
              index: idx,
              slideOffset: 14,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Color.alphaBlend(
                      sec.color.withValues(alpha: 0.10), colors.surface),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: sec.color.withValues(alpha: 0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${idx + 1}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '${sec.progress}%',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      sec.name,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: colors.textPrimary,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    // join only the parts that are stated; no subtitle when neither is
                    if ([sec.marks, sec.chapters]
                        .any((x) => x.trim().isNotEmpty))
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          [sec.marks, sec.chapters]
                              .where((x) => x.trim().isNotEmpty)
                              .join(' • '),
                          style: TextStyle(
                              fontSize: 12, color: colors.textSecondary),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: sec.progress / 100.0,
                        minHeight: 4,
                        backgroundColor: colors.borderSubtle,
                        valueColor: AlwaysStoppedAnimation<Color>(sec.color),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ]),
      ],
    );
  }
}
