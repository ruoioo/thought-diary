import 'package:flutter_test/flutter_test.dart';
import 'package:thought_diary/main.dart';

void main() {
  test('ThoughtParser extracts tags, wikilinks, URLs and semantic stems', () {
    const sample =
        'Интересная мысль про [[Дневник мыслей]] и [[Чистый интерфейс]]! '
        'Нужно сохранить https://obsidian.md для вдохновения #фокус #дизайн_2027';

    final tags = ThoughtParser.extractTags(sample);
    expect(tags, containsAll(['фокус', 'дизайн_2027']));

    final wikis = ThoughtParser.extractWikiLinks(sample);
    expect(wikis, containsAll(['Дневник мыслей', 'Чистый интерфейс']));

    final urls = ThoughtParser.extractUrls(sample);
    expect(urls, equals(['https://obsidian.md']));

    final stemsA = ThoughtParser.extractKeywords('Размышляю про архитектуру нейрографа и космос');
    final stemsB = ThoughtParser.extractKeywords('Вчерашняя архитектура показала красивый космос');
    expect(stemsA.intersection(stemsB).length, greaterThanOrEqualTo(2));
  });

  test('ThoughtKind provides distinct Russian hints and examples for every record type', () {
    final hints = ThoughtKind.all.map(ThoughtKind.shortHint).toSet();
    final examples = ThoughtKind.all.map(ThoughtKind.exampleText).toSet();
    expect(hints.length, equals(ThoughtKind.all.length));
    expect(examples.length, equals(ThoughtKind.all.length));
  });

  test('ConstellationGraph respects Obsidian GraphConfig forces, orphans filter and node locking', () {
    final entries = [
      ThoughtEntry(
        id: 't1',
        date: '2026-12-19',
        time: '21:10',
        createdAt: 1000,
        updatedAt: 1000,
        text: 'Первая запись про [[Нейрограф]] и #космос архитектуры',
        kind: ThoughtKind.idea,
      ),
      ThoughtEntry(
        id: 't2',
        date: '2026-12-20',
        time: '10:30',
        createdAt: 2000,
        updatedAt: 2000,
        text: 'Вторая мысль развивает [[Нейрограф]] через живую архитектуру #космос',
        kind: ThoughtKind.insight,
      ),
      ThoughtEntry(
        id: 't3',
        date: '2026-12-21',
        time: '12:00',
        createdAt: 3000,
        updatedAt: 3000,
        text: 'Одинокая короткая заметка',
        kind: ThoughtKind.thought,
      ),
    ];

    const accent = CosmicAtmosphere(
      id: 'ether',
      name: 'Эфир',
      primary: ColorValue.cyan,
      secondary: ColorValue.violet,
    );

    final graph = ConstellationGraph();
    graph.rebuild(
      entries: entries,
      accent: accent,
      graphConfig: const GraphConfig(
        repelForce: 1.6,
        linkDistance: 140,
        linkForce: 1.2,
        centerForce: 0.9,
        hideOrphans: true,
      ),
    );

    // Одинокая запись t3 без связей должна скрыться при hideOrphans = true
    expect(graph.nodeMap.containsKey('entry:t3'), isFalse);
    expect(graph.nodes.length, equals(4)); // t1, t2 + [[Нейрограф]] + #космос

    // Проверка закрепления точки на холсте
    final lockedNode = graph.nodeMap['entry:t1']!;
    final origX = lockedNode.x;
    final origY = lockedNode.y;
    graph.toggleLockNode('entry:t1');
    expect(lockedNode.lockedOnCanvas, isTrue);

    for (int i = 0; i < 30; i++) {
      graph.step(0.016);
    }
    expect(lockedNode.x, equals(origX));
    expect(lockedNode.y, equals(origY));

    for (final n in graph.nodes) {
      expect(n.x.isFinite, isTrue);
      expect(n.y.isFinite, isTrue);
    }
  });
}
