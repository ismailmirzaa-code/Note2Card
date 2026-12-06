import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_notes_srs/models/stats_models.dart';
import 'package:study_notes_srs/theme/app_theme.dart';
import 'package:study_notes_srs/widgets/article_badge.dart';
import 'package:study_notes_srs/widgets/mastery_distribution_bar.dart';

void main() {
  testWidgets('ArticleBadge renders German article text', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: ArticleBadge(article: 'der'),
        ),
      ),
    );

    expect(find.text('der'), findsOneWidget);
  });

  testWidgets('MasteryDistributionBar renders mastery counts', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: MasteryDistributionBar(
            distribution: MasteryDistribution(
              newCount: 4,
              learningCount: 3,
              masteredCount: 3,
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('Ustalaşıldı'), findsOneWidget);
    expect(find.textContaining('Öğreniliyor'), findsOneWidget);
    expect(find.textContaining('Yeni'), findsOneWidget);
  });
}
