import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF06080F),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  await DiaryStore.instance.init();
  runApp(const ThoughtDiaryApp());
}

// ==================== ПАЛИТРА И ТОКЕНЫ ДИЗАЙНА ====================

Color cAlpha(Color color, double opacity) {
  final a = (opacity.clamp(0.0, 1.0) * 255).round();
  return color.withAlpha(a);
}

String ruConnectionsWord(int count) {
  final mod100 = count % 100;
  final mod10 = count % 10;
  if (mod100 >= 11 && mod100 <= 14) return '$count связей';
  if (mod10 == 1) return '$count связь';
  if (mod10 >= 2 && mod10 <= 4) return '$count связи';
  return '$count связей';
}

class ColorValue {
  static const Color abyss = Color(0xFF06080F);
  static const Color deepSpace = Color(0xFF0A0E1A);
  static const Color nebula = Color(0xFF0F1526);
  static const Color glass = Color(0xFF141C30);
  static const Color glassElevated = Color(0xFF1B2540);
  static const Color border = Color(0xFF283659);
  static const Color starlight = Color(0xFFECF1FF);
  static const Color softText = Color(0xFFC8D4EE);
  static const Color mist = Color(0xFF7E8FA8);
  static const Color dim = Color(0xFF4B5A75);

  static const Color cyan = Color(0xFF5CE1E6);
  static const Color violet = Color(0xFF9B7BFF);
  static const Color amber = Color(0xFFFFB86C);
  static const Color mint = Color(0xFF5AF7B0);
  static const Color rose = Color(0xFFFF6B9D);
  static const Color aurora = Color(0xFFD8BEFF);
}

class CosmicAtmosphere {
  final String id;
  final String name;
  final Color primary;
  final Color secondary;

  const CosmicAtmosphere({
    required this.id,
    required this.name,
    required this.primary,
    required this.secondary,
  });

  static const List<CosmicAtmosphere> presets = [
    CosmicAtmosphere(
      id: 'ether',
      name: 'Циановый эфир',
      primary: ColorValue.cyan,
      secondary: ColorValue.violet,
    ),
    CosmicAtmosphere(
      id: 'nebula',
      name: 'Ирисовая туманность',
      primary: Color(0xFFA98BFF),
      secondary: Color(0xFF5CE1E6),
    ),
    CosmicAtmosphere(
      id: 'pulsar',
      name: 'Янтарный пульсар',
      primary: ColorValue.amber,
      secondary: ColorValue.violet,
    ),
    CosmicAtmosphere(
      id: 'signal',
      name: 'Мятный сигнал',
      primary: ColorValue.mint,
      secondary: Color(0xFF56B4FF),
    ),
    CosmicAtmosphere(
      id: 'horizon',
      name: 'Алый горизонт',
      primary: ColorValue.rose,
      secondary: ColorValue.amber,
    ),
    CosmicAtmosphere(
      id: 'monochrome',
      name: 'Холодный монохром',
      primary: Color(0xFFDCE7FF),
      secondary: Color(0xFF7E95C4),
    ),
  ];

  static CosmicAtmosphere byId(String id) {
    for (final p in presets) {
      if (p.id == id) return p;
    }
    return presets.first;
  }
}

/// Настройки оформления, цветокоррекции и анимаций всего приложения
class AppVisualConfig {
  final String inputAnimation; // 'pulse', 'sparks', 'wave', 'minimal'
  final double animationSpeed; // 0.6 .. 1.6
  final bool hapticEnabled;
  final double hueShift; // -180.0 .. 180.0
  final double saturation; // 0.40 .. 1.60
  final double contrast; // 0.85 .. 1.35
  final bool pureAmoledBlack;
  final double glowIntensity; // 0.0 .. 1.80
  final double textScale; // 0.88 .. 1.20
  final double cardRadius; // 12.0 .. 26.0

  const AppVisualConfig({
    this.inputAnimation = 'pulse',
    this.animationSpeed = 1.0,
    this.hapticEnabled = true,
    this.hueShift = 0.0,
    this.saturation = 1.0,
    this.contrast = 1.0,
    this.pureAmoledBlack = false,
    this.glowIntensity = 1.0,
    this.textScale = 1.0,
    this.cardRadius = 19.0,
  });

  Color get abyssBg => pureAmoledBlack ? const Color(0xFF000000) : ColorValue.abyss;

  Color get deepBg => pureAmoledBlack ? const Color(0xFF050608) : ColorValue.deepSpace;

  Color get nebulaBg {
    if (pureAmoledBlack) {
      final v = (14 * contrast).round().clamp(10, 24);
      return Color.fromARGB(255, v, v + 2, v + 7);
    }
    final t = ((contrast - 1.0) * 0.45).clamp(-0.18, 0.22);
    if (t >= 0) return Color.lerp(ColorValue.nebula, const Color(0xFF070A12), t)!;
    return Color.lerp(ColorValue.nebula, const Color(0xFF1A2440), -t)!;
  }

  Color get glassBg {
    if (pureAmoledBlack) {
      final v = (18 * (2.0 - contrast * 0.7)).round().clamp(10, 28);
      return Color.fromARGB(255, v, v + 2, v + 8);
    }
    final t = ((contrast - 1.0) * 0.55).clamp(-0.22, 0.28);
    if (t >= 0) return Color.lerp(ColorValue.glass, const Color(0xFF0B101C), t)!;
    return Color.lerp(ColorValue.glass, const Color(0xFF212E4D), -t)!;
  }

  Color gradeColor(Color base) {
    if (hueShift.abs() < 0.5 && (saturation - 1.0).abs() < 0.01 && (contrast - 1.0).abs() < 0.01) {
      return base;
    }
    final hsv = HSVColor.fromColor(base);
    final newHue = (hsv.hue + hueShift) % 360.0;
    final normHue = newHue < 0 ? newHue + 360.0 : newHue;
    final newSat = (hsv.saturation * saturation).clamp(0.0, 1.0);
    final valBoost = (contrast - 1.0) * 0.14;
    final newVal = (hsv.value + valBoost).clamp(0.22, 1.0);
    return HSVColor.fromAHSV(hsv.alpha, normHue, newSat, newVal).toColor();
  }

  Duration scaledDuration(int baseMs) {
    final ms = (baseMs / animationSpeed.clamp(0.6, 1.6)).round().clamp(90, 900);
    return Duration(milliseconds: ms);
  }

  AppVisualConfig copyWith({
    String? inputAnimation,
    double? animationSpeed,
    bool? hapticEnabled,
    double? hueShift,
    double? saturation,
    double? contrast,
    bool? pureAmoledBlack,
    double? glowIntensity,
    double? textScale,
    double? cardRadius,
  }) {
    return AppVisualConfig(
      inputAnimation: inputAnimation ?? this.inputAnimation,
      animationSpeed: animationSpeed ?? this.animationSpeed,
      hapticEnabled: hapticEnabled ?? this.hapticEnabled,
      hueShift: hueShift ?? this.hueShift,
      saturation: saturation ?? this.saturation,
      contrast: contrast ?? this.contrast,
      pureAmoledBlack: pureAmoledBlack ?? this.pureAmoledBlack,
      glowIntensity: glowIntensity ?? this.glowIntensity,
      textScale: textScale ?? this.textScale,
      cardRadius: cardRadius ?? this.cardRadius,
    );
  }

  Map<String, dynamic> toJson() => {
        'inputAnimation': inputAnimation,
        'animationSpeed': animationSpeed,
        'hapticEnabled': hapticEnabled,
        'hueShift': hueShift,
        'saturation': saturation,
        'contrast': contrast,
        'pureAmoledBlack': pureAmoledBlack,
        'glowIntensity': glowIntensity,
        'textScale': textScale,
        'cardRadius': cardRadius,
      };

  factory AppVisualConfig.fromJson(Map<String, dynamic> m) {
    return AppVisualConfig(
      inputAnimation: (m['inputAnimation'] ?? 'pulse').toString(),
      animationSpeed: ((m['animationSpeed'] as num?)?.toDouble() ?? 1.0).clamp(0.6, 1.6),
      hapticEnabled: (m['hapticEnabled'] as bool?) ?? true,
      hueShift: ((m['hueShift'] as num?)?.toDouble() ?? 0.0).clamp(-180.0, 180.0),
      saturation: ((m['saturation'] as num?)?.toDouble() ?? 1.0).clamp(0.4, 1.6),
      contrast: ((m['contrast'] as num?)?.toDouble() ?? 1.0).clamp(0.85, 1.35),
      pureAmoledBlack: (m['pureAmoledBlack'] as bool?) ?? false,
      glowIntensity: ((m['glowIntensity'] as num?)?.toDouble() ?? 1.0).clamp(0.0, 1.8),
      textScale: ((m['textScale'] as num?)?.toDouble() ?? 1.0).clamp(0.88, 1.20),
      cardRadius: ((m['cardRadius'] as num?)?.toDouble() ?? 19.0).clamp(12.0, 26.0),
    );
  }
}

class ThoughtKind {
  static const String thought = 'thought';
  static const String idea = 'idea';
  static const String insight = 'insight';
  static const String info = 'info';
  static const String mood = 'mood';
  static const String summary = 'summary';

  static const List<String> all = [
    thought,
    idea,
    insight,
    info,
    mood,
    summary,
  ];

  static String label(String kind) {
    switch (kind) {
      case idea:
        return 'Идея';
      case insight:
        return 'Инсайт';
      case info:
        return 'Инфо';
      case mood:
        return 'Состояние';
      case summary:
        return 'Итог дня';
      default:
        return 'Мысль';
    }
  }

  static String symbol(String kind) {
    switch (kind) {
      case idea:
        return '✦';
      case insight:
        return '◈';
      case info:
        return '↗';
      case mood:
        return '♡';
      case summary:
        return '★';
      default:
        return '●';
    }
  }

  /// Короткая полная подсказка над полем ввода (без обрезки «...»)
  static String shortHint(String kind) {
    switch (kind) {
      case idea:
        return 'Задумка или план — что хочется сделать или попробовать';
      case insight:
        return 'Личный вывод или озарение, к которому ты пришёл сам';
      case info:
        return 'Внешний материал: ссылка, цитата или факт на память';
      case mood:
        return 'Эмоции, самочувствие и уровень энергии сейчас';
      case summary:
        return 'Общее резюме дня — закрепится карточкой сверху';
      default:
        return 'Обычная быстрая запись о том, что сейчас в голове';
    }
  }

  /// Живой пример для интерактивной книжки-гайда
  static String exampleText(String kind) {
    switch (kind) {
      case idea:
        return 'Сделать вечерний ритуал без экранов за час до сна и проверить через неделю [[Режим]] #эксперимент';
      case insight:
        return 'Понял важную вещь: усталость чаще идёт не от объёма дел, а от переключения внимания каждые 5 минут #фокус';
      case info:
        return 'Крутая статья про ведение заметок и граф знаний https://obsidian.md — сохранить идею про короткие карточки #чтение';
      case mood:
        return 'Спокойный вечер после тренировки, голова ясная и ничего не тревожит #энергия';
      case summary:
        return 'Плотный и продуктивный день: закрыл главные задачи по учёбе и наконец-то выспался [[Режим]]';
      default:
        return 'Иду домой пешком, погода отличная — хорошо иногда просто пройтись в тишине без наушников';
    }
  }

  static Color color(String kind, CosmicAtmosphere atmosphere) {
    final visual = DiaryStore.instance.visualConfig;
    switch (kind) {
      case idea:
        return visual.gradeColor(ColorValue.amber);
      case insight:
        return visual.gradeColor(ColorValue.violet);
      case info:
        return visual.gradeColor(ColorValue.mint);
      case mood:
        return visual.gradeColor(ColorValue.rose);
      case summary:
        return visual.gradeColor(ColorValue.aurora);
      default:
        return atmosphere.primary;
    }
  }

  static IconData icon(String kind) {
    switch (kind) {
      case idea:
        return Icons.auto_awesome_rounded;
      case insight:
        return Icons.diamond_outlined;
      case info:
        return Icons.north_east_rounded;
      case mood:
        return Icons.favorite_border_rounded;
      case summary:
        return Icons.nights_stay_rounded;
      default:
        return Icons.blur_circular_rounded;
    }
  }
}

// ==================== КОНФИГУРАЦИЯ ГРАФА (В СТИЛЕ OBSIDIAN) ====================

class GraphConfig {
  // Режим подписей: 'zoom' (при приближении), 'selected' (только выбранная), 'always' (всегда)
  final String labelMode;
  final double labelZoomThreshold; // Порог зума (0.55 .. 2.20), при котором проявляется текст
  final bool showHubLabelsEarly; // Показывать ли [[Темы]] чуть раньше обычных точек
  final double nodeSizeScale; // 0.55 .. 1.80
  final double edgeThicknessScale; // 0.45 .. 2.20
  final bool showPulses; // Световые импульсы по нитям
  final bool ambientDrift; // Лёгкое парение в невесомости

  // Физические силы (как в Obsidian Forces)
  final double repelForce; // Отталкивание точек (0.25 .. 2.50)
  final double linkDistance; // Длина нитей связей (50 .. 220)
  final double linkForce; // Сила притяжения связей (0.20 .. 2.20)
  final double centerForce; // Притяжение к центру (0.05 .. 2.50)

  // Слои и фильтры
  final bool includeWikiHubs; // Узлы тем [[...]]
  final bool includeTags; // Узлы тегов #...
  final bool includeSemantic; // Авто-связи по общим словам
  final bool includeTemporal; // Хронологическая нить одного дня
  final bool hideOrphans; // Скрыть одиночные точки без связей
  final Set<String> hiddenKinds; // Скрытые типы записей

  const GraphConfig({
    this.labelMode = 'zoom',
    this.labelZoomThreshold = 1.22,
    this.showHubLabelsEarly = true,
    this.nodeSizeScale = 1.0,
    this.edgeThicknessScale = 1.0,
    this.showPulses = true,
    this.ambientDrift = false,
    this.repelForce = 1.15,
    this.linkDistance = 112.0,
    this.linkForce = 1.0,
    this.centerForce = 0.85,
    this.includeWikiHubs = true,
    this.includeTags = true,
    this.includeSemantic = true,
    this.includeTemporal = false,
    this.hideOrphans = false,
    this.hiddenKinds = const {},
  });

  GraphConfig copyWith({
    String? labelMode,
    double? labelZoomThreshold,
    bool? showHubLabelsEarly,
    double? nodeSizeScale,
    double? edgeThicknessScale,
    bool? showPulses,
    bool? ambientDrift,
    double? repelForce,
    double? linkDistance,
    double? linkForce,
    double? centerForce,
    bool? includeWikiHubs,
    bool? includeTags,
    bool? includeSemantic,
    bool? includeTemporal,
    bool? hideOrphans,
    Set<String>? hiddenKinds,
  }) {
    return GraphConfig(
      labelMode: labelMode ?? this.labelMode,
      labelZoomThreshold: labelZoomThreshold ?? this.labelZoomThreshold,
      showHubLabelsEarly: showHubLabelsEarly ?? this.showHubLabelsEarly,
      nodeSizeScale: nodeSizeScale ?? this.nodeSizeScale,
      edgeThicknessScale: edgeThicknessScale ?? this.edgeThicknessScale,
      showPulses: showPulses ?? this.showPulses,
      ambientDrift: ambientDrift ?? this.ambientDrift,
      repelForce: repelForce ?? this.repelForce,
      linkDistance: linkDistance ?? this.linkDistance,
      linkForce: linkForce ?? this.linkForce,
      centerForce: centerForce ?? this.centerForce,
      includeWikiHubs: includeWikiHubs ?? this.includeWikiHubs,
      includeTags: includeTags ?? this.includeTags,
      includeSemantic: includeSemantic ?? this.includeSemantic,
      includeTemporal: includeTemporal ?? this.includeTemporal,
      hideOrphans: hideOrphans ?? this.hideOrphans,
      hiddenKinds: hiddenKinds ?? this.hiddenKinds,
    );
  }

  Map<String, dynamic> toJson() => {
        'labelMode': labelMode,
        'labelZoomThreshold': labelZoomThreshold,
        'showHubLabelsEarly': showHubLabelsEarly,
        'nodeSizeScale': nodeSizeScale,
        'edgeThicknessScale': edgeThicknessScale,
        'showPulses': showPulses,
        'ambientDrift': ambientDrift,
        'repelForce': repelForce,
        'linkDistance': linkDistance,
        'linkForce': linkForce,
        'centerForce': centerForce,
        'includeWikiHubs': includeWikiHubs,
        'includeTags': includeTags,
        'includeSemantic': includeSemantic,
        'includeTemporal': includeTemporal,
        'hideOrphans': hideOrphans,
        'hiddenKinds': hiddenKinds.toList(),
      };

  factory GraphConfig.fromJson(Map<String, dynamic> m) {
    return GraphConfig(
      labelMode: (m['labelMode'] ?? 'zoom').toString(),
      labelZoomThreshold: ((m['labelZoomThreshold'] as num?)?.toDouble() ?? 1.22).clamp(0.55, 2.20),
      showHubLabelsEarly: (m['showHubLabelsEarly'] as bool?) ?? true,
      nodeSizeScale: ((m['nodeSizeScale'] as num?)?.toDouble() ?? 1.0).clamp(0.55, 1.80),
      edgeThicknessScale: ((m['edgeThicknessScale'] as num?)?.toDouble() ?? 1.0).clamp(0.45, 2.20),
      showPulses: (m['showPulses'] as bool?) ?? true,
      ambientDrift: (m['ambientDrift'] as bool?) ?? false,
      repelForce: ((m['repelForce'] as num?)?.toDouble() ?? 1.15).clamp(0.25, 2.50),
      linkDistance: ((m['linkDistance'] as num?)?.toDouble() ?? 112.0).clamp(50.0, 220.0),
      linkForce: ((m['linkForce'] as num?)?.toDouble() ?? 1.0).clamp(0.20, 2.20),
      centerForce: ((m['centerForce'] as num?)?.toDouble() ?? 0.85).clamp(0.05, 2.50),
      includeWikiHubs: (m['includeWikiHubs'] as bool?) ?? true,
      includeTags: (m['includeTags'] as bool?) ?? true,
      includeSemantic: (m['includeSemantic'] as bool?) ?? true,
      includeTemporal: (m['includeTemporal'] as bool?) ?? false,
      hideOrphans: (m['hideOrphans'] as bool?) ?? false,
      hiddenKinds: (m['hiddenKinds'] is List)
          ? (m['hiddenKinds'] as List).map((e) => e.toString()).toSet()
          : const {},
    );
  }
}

// ==================== ПАРСЕР ТЕГОВ, СВЯЗЕЙ И СМЫСЛА ====================

enum InlineTokenType { plain, tag, wiki, url }

class InlineToken {
  final InlineTokenType type;
  final String raw;
  final String value;

  const InlineToken({
    required this.type,
    required this.raw,
    required this.value,
  });
}

class ThoughtParser {
  static final RegExp _tagRegex = RegExp(
    r'(?:^|(?<=\s))#([a-zA-Zа-яА-ЯёЁ0-9_]{2,32})',
    multiLine: true,
  );
  static final RegExp _wikiRegex = RegExp(r'\[\[([^\[\]\n]{1,48})\]\]');
  static final RegExp _urlRegex = RegExp(r'https?://[^\s<>")\]]+');
  static final RegExp _inlineCombined = RegExp(
    r'(\[\[[^\[\]\n]{1,48}\]\])|(https?://[^\s<>")\]]+)|((?:^|(?<=\s))#[a-zA-Zа-яА-ЯёЁ0-9_]{2,32})',
    multiLine: true,
  );

  static const Set<String> _stopWords = {
    'это', 'как', 'что', 'для', 'или', 'все', 'всё', 'еще', 'ещё', 'уже',
    'так', 'вот', 'тут', 'там', 'где', 'когда', 'чтобы', 'если', 'было',
    'будет', 'есть', 'быть', 'меня', 'мне', 'мой', 'моя', 'мои', 'свой',
    'свои', 'себя', 'себе', 'очень', 'просто', 'нужно', 'надо', 'можно',
    'хочу', 'хочется', 'думаю', 'сегодня', 'вчера', 'завтра', 'день', 'дня',
    'после', 'перед', 'через', 'между', 'потом', 'сейчас', 'тоже', 'только',
    'даже', 'лишь', 'пока', 'него', 'неё', 'них', 'этом', 'этого', 'этой',
    'такой', 'такая', 'такое', 'какой', 'какая', 'какие', 'более', 'менее',
    'всегда', 'иногда', 'вообще', 'кажется', 'которые', 'который', 'которая',
    'делать', 'сделать', 'сделал', 'будто', 'вроде', 'запись', 'мысль', 'мысли',
    'this', 'that', 'with', 'from', 'have', 'will', 'what', 'when', 'where',
    'your', 'into', 'about', 'just', 'like', 'some', 'more', 'than', 'then',
  };

  static List<String> extractTags(String text) {
    final seen = <String>{};
    final result = <String>[];
    for (final m in _tagRegex.allMatches(text)) {
      final tag = (m.group(1) ?? '').trim().toLowerCase();
      if (tag.length >= 2 && seen.add(tag)) {
        result.add(tag);
      }
    }
    return result;
  }

  static List<String> extractWikiLinks(String text) {
    final seen = <String>{};
    final result = <String>[];
    for (final m in _wikiRegex.allMatches(text)) {
      final link = (m.group(1) ?? '').trim();
      final key = link.toLowerCase();
      if (link.isNotEmpty && seen.add(key)) {
        result.add(link);
      }
    }
    return result;
  }

  static List<String> extractUrls(String text) {
    final seen = <String>{};
    final result = <String>[];
    for (final m in _urlRegex.allMatches(text)) {
      final url = (m.group(0) ?? '').trim();
      if (url.isNotEmpty && seen.add(url)) {
        result.add(url);
      }
    }
    return result;
  }

  static Set<String> extractKeywords(String text) {
    var cleaned = text
        .replaceAll(_urlRegex, ' ')
        .replaceAll(_wikiRegex, ' ')
        .replaceAll(_tagRegex, ' ')
        .toLowerCase();
    cleaned = cleaned.replaceAll(RegExp(r'[^a-zа-яё0-9\s]'), ' ');
    final words = cleaned.split(RegExp(r'\s+'));
    final stems = <String>{};
    for (final w in words) {
      if (w.length < 4) continue;
      if (_stopWords.contains(w)) continue;
      if (RegExp(r'^\d+$').hasMatch(w)) continue;
      final stem = w.length > 6 ? w.substring(0, 5) : (w.length == 6 ? w.substring(0, 5) : w);
      if (stem.length >= 4 && !_stopWords.contains(stem)) {
        stems.add(stem);
      }
    }
    return stems;
  }

  static List<InlineToken> tokenizeInline(String text) {
    final tokens = <InlineToken>[];
    int cursor = 0;
    for (final m in _inlineCombined.allMatches(text)) {
      if (m.start > cursor) {
        tokens.add(
          InlineToken(
            type: InlineTokenType.plain,
            raw: text.substring(cursor, m.start),
            value: text.substring(cursor, m.start),
          ),
        );
      }
      final full = m.group(0) ?? '';
      if (full.startsWith('[[') && full.endsWith(']]')) {
        final val = full.substring(2, full.length - 2).trim();
        tokens.add(InlineToken(type: InlineTokenType.wiki, raw: full, value: val));
      } else if (full.startsWith('http://') || full.startsWith('https://')) {
        tokens.add(InlineToken(type: InlineTokenType.url, raw: full, value: full));
      } else if (full.startsWith('#')) {
        final val = full.substring(1).trim().toLowerCase();
        tokens.add(InlineToken(type: InlineTokenType.tag, raw: full, value: val));
      } else {
        tokens.add(InlineToken(type: InlineTokenType.plain, raw: full, value: full));
      }
      cursor = m.end;
    }
    if (cursor < text.length) {
      final tail = text.substring(cursor);
      tokens.add(InlineToken(type: InlineTokenType.plain, raw: tail, value: tail));
    }
    return tokens;
  }

  static String shortTitle(String text, {int maxChars = 28}) {
    final clean = text
        .replaceAll(_urlRegex, 'ссылка')
        .replaceAll('[[', '')
        .replaceAll(']]', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (clean.isEmpty) return 'Мысль';
    if (clean.length <= maxChars) return clean;
    return '${clean.substring(0, maxChars - 1).trimRight()}…';
  }
}

// ==================== МОДЕЛЬ ЗАПИСИ И ПРИЧИНЫ СВЯЗИ ====================

class ThoughtConnectionMatch {
  final ThoughtEntry other;
  final List<String> reasons;
  final int weight;

  const ThoughtConnectionMatch({
    required this.other,
    required this.reasons,
    required this.weight,
  });
}

class ThoughtEntry {
  final String id;
  final String date; // YYYY-MM-DD
  final String time; // HH:mm
  final int createdAt;
  final int updatedAt;
  final String text;
  final String kind;
  final bool isPinned;
  final List<String> manualLinks;

  ThoughtEntry({
    required this.id,
    required this.date,
    required this.time,
    required this.createdAt,
    required this.updatedAt,
    required this.text,
    this.kind = ThoughtKind.thought,
    this.isPinned = false,
    this.manualLinks = const [],
  });

  List<String> get tags => ThoughtParser.extractTags(text);
  List<String> get wikiLinks => ThoughtParser.extractWikiLinks(text);
  List<String> get urls => ThoughtParser.extractUrls(text);
  Set<String> get keywords => ThoughtParser.extractKeywords(text);

  ThoughtEntry copyWith({
    String? date,
    String? time,
    int? updatedAt,
    String? text,
    String? kind,
    bool? isPinned,
    List<String>? manualLinks,
  }) {
    return ThoughtEntry(
      id: id,
      date: date ?? this.date,
      time: time ?? this.time,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      text: text ?? this.text,
      kind: kind ?? this.kind,
      isPinned: isPinned ?? this.isPinned,
      manualLinks: manualLinks ?? this.manualLinks,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'time': time,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'text': text,
        'kind': kind,
        'isPinned': isPinned,
        'manualLinks': manualLinks,
      };

  factory ThoughtEntry.fromJson(Map<String, dynamic> m) {
    return ThoughtEntry(
      id: (m['id'] ?? '').toString(),
      date: (m['date'] ?? DateHelper.todayIso()).toString(),
      time: (m['time'] ?? '12:00').toString(),
      createdAt: (m['createdAt'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
      updatedAt: (m['updatedAt'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
      text: (m['text'] ?? '').toString(),
      kind: (m['kind'] ?? ThoughtKind.thought).toString(),
      isPinned: (m['isPinned'] as bool?) ?? false,
      manualLinks: (m['manualLinks'] is List)
          ? (m['manualLinks'] as List).map((e) => e.toString()).toList()
          : const [],
    );
  }
}

// ==================== ПОМОЩНИК ДАТ ====================

class DateHelper {
  static const List<String> monthsGenitive = [
    'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
    'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря',
  ];

  static const List<String> monthsShort = [
    'янв', 'фев', 'мар', 'апр', 'мая', 'июн',
    'июл', 'авг', 'сен', 'окт', 'ноя', 'дек',
  ];

  static const List<String> weekdaysShort = [
    'пн', 'вт', 'ср', 'чт', 'пт', 'сб', 'вс',
  ];

  static const List<String> weekdaysFull = [
    'понедельник', 'вторник', 'среда', 'четверг', 'пятница', 'суббота', 'воскресенье',
  ];

  static String toIso(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String todayIso() => toIso(DateTime.now());

  static String nowHm() {
    final n = DateTime.now();
    return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
  }

  static DateTime parseIso(String iso) {
    try {
      final parts = iso.split('-');
      if (parts.length == 3) {
        return DateTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
        );
      }
    } catch (_) {}
    return DateTime.now();
  }

  static String humanDateTitle(String iso) {
    final today = todayIso();
    if (iso == today) return 'Сегодня';
    final yesterday = toIso(DateTime.now().subtract(const Duration(days: 1)));
    if (iso == yesterday) return 'Вчера';
    final dt = parseIso(iso);
    return '${dt.day} ${monthsGenitive[dt.month - 1]}';
  }

  static String humanDateSubtitle(String iso) {
    final dt = parseIso(iso);
    final wd = weekdaysFull[dt.weekday - 1];
    return '${dt.day} ${monthsGenitive[dt.month - 1]} · $wd';
  }

  static String shortBadge(String iso) {
    final dt = parseIso(iso);
    return '${dt.day} ${monthsShort[dt.month - 1]}';
  }
}

// ==================== НАТИВНЫЙ МОСТ ANDROID ====================

class NativeSystemService {
  static const MethodChannel _channel = MethodChannel('com.ruoioo.diary/system');

  static void listenSharedText(void Function(String shared) onShared) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onSharedText') {
        final text = (call.arguments ?? '').toString().trim();
        if (text.isNotEmpty) {
          onShared(text);
        }
      }
      return null;
    });
  }

  static Future<String?> getStoragePath() async {
    try {
      return await _channel.invokeMethod<String>('getStoragePath');
    } catch (_) {
      return null;
    }
  }

  static Future<String?> consumeInitialShare() async {
    try {
      final res = await _channel.invokeMethod<String>('consumeInitialShare');
      if (res != null && res.trim().isNotEmpty) return res.trim();
    } catch (_) {}
    return null;
  }

  static Future<String?> saveToDownloads({
    required String content,
    required String fileName,
    String mimeType = 'application/json',
  }) async {
    try {
      return await _channel.invokeMethod<String>('saveToDownloads', {
        'content': content,
        'fileName': fileName,
        'mimeType': mimeType,
      });
    } catch (_) {
      return null;
    }
  }

  static Future<String?> readFromDownloads(String fileName) async {
    try {
      return await _channel.invokeMethod<String>('readFromDownloads', {
        'fileName': fileName,
      });
    } catch (_) {
      return null;
    }
  }

  static Future<String?> pickFile() async {
    try {
      return await _channel.invokeMethod<String>('pickFile');
    } catch (_) {
      return null;
    }
  }
}

// ==================== ХРАНИЛИЩЕ ДНЕВНИКА ====================

class DiaryStore extends ChangeNotifier {
  static final DiaryStore instance = DiaryStore._();
  DiaryStore._();

  String? _baseDirPath;
  String atmosphereId = 'ether';
  bool hasSeenGuide = false;
  GraphConfig graphConfig = const GraphConfig();
  AppVisualConfig visualConfig = const AppVisualConfig();
  List<ThoughtEntry> entries = [];

  CosmicAtmosphere get rawAtmosphere => CosmicAtmosphere.byId(atmosphereId);

  CosmicAtmosphere get atmosphere {
    final raw = rawAtmosphere;
    return CosmicAtmosphere(
      id: raw.id,
      name: raw.name,
      primary: visualConfig.gradeColor(raw.primary),
      secondary: visualConfig.gradeColor(raw.secondary),
    );
  }

  void triggerHaptic([bool light = false]) {
    if (!visualConfig.hapticEnabled) return;
    if (light) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  Future<Directory> _resolveDir() async {
    if (_baseDirPath != null) {
      final d = Directory(_baseDirPath!);
      if (!await d.exists()) await d.create(recursive: true);
      return d;
    }
    final nativePath = await NativeSystemService.getStoragePath();
    if (nativePath != null && nativePath.isNotEmpty) {
      final dir = Directory('$nativePath/diary_store');
      if (!await dir.exists()) await dir.create(recursive: true);
      _baseDirPath = dir.path;
      return dir;
    }
    try {
      final dir = Directory('${Directory.systemTemp.parent.path}/diary_store');
      if (!await dir.exists()) await dir.create(recursive: true);
      _baseDirPath = dir.path;
      return dir;
    } catch (_) {
      final dir = Directory('${Directory.systemTemp.path}/diary_store');
      if (!await dir.exists()) await dir.create(recursive: true);
      _baseDirPath = dir.path;
      return dir;
    }
  }

  Future<void> init() async {
    try {
      final dir = await _resolveDir();
      final dbFile = File('${dir.path}/diary_db.json');
      final autoFile = File('${dir.path}/diary_autobackup.json');
      if (await dbFile.exists()) {
        final raw = await dbFile.readAsString();
        applyJsonString(raw, persist: false);
      } else if (await autoFile.exists()) {
        final raw = await autoFile.readAsString();
        applyJsonString(raw, persist: false);
      } else {
        entries = [];
        await save();
      }
    } catch (_) {
      entries = [];
    }
  }

  Future<void> save() async {
    try {
      final dir = await _resolveDir();
      final payload = exportJsonString();
      final dbFile = File('${dir.path}/diary_db.json');
      final autoFile = File('${dir.path}/diary_autobackup.json');
      await dbFile.writeAsString(payload, flush: true);
      await autoFile.writeAsString(payload, flush: true);
    } catch (_) {}
  }

  Future<void> createRollbackSnapshot() async {
    try {
      final dir = await _resolveDir();
      final snap = exportJsonString();
      await File('${dir.path}/diary_rollback.json').writeAsString(snap, flush: true);
    } catch (_) {}
  }

  Future<bool> hasRollbackSnapshot() async {
    try {
      final dir = await _resolveDir();
      final f = File('${dir.path}/diary_rollback.json');
      return await f.exists() && await f.length() > 15;
    } catch (_) {
      return false;
    }
  }

  Future<bool> restoreRollbackSnapshot() async {
    try {
      final dir = await _resolveDir();
      final f = File('${dir.path}/diary_rollback.json');
      if (await f.exists()) {
        final raw = await f.readAsString();
        applyJsonString(raw, persist: true);
        return true;
      }
    } catch (_) {}
    return false;
  }

  String exportJsonString() {
    final map = {
      'version': 3,
      'exportedAt': DateTime.now().toIso8601String(),
      'atmosphereId': atmosphereId,
      'hasSeenGuide': hasSeenGuide,
      'graphConfig': graphConfig.toJson(),
      'visualConfig': visualConfig.toJson(),
      'entries': entries.map((e) => e.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  String exportObsidianMarkdown() {
    final sb = StringBuffer();
    sb.writeln('# Дневник мыслей');
    sb.writeln();
    final sorted = [...entries]
      ..sort((a, b) {
        final c = b.date.compareTo(a.date);
        if (c != 0) return c;
        return a.createdAt.compareTo(b.createdAt);
      });

    String? currentDay;
    for (final e in sorted) {
      if (e.date != currentDay) {
        currentDay = e.date;
        sb.writeln('## ${e.date} (${DateHelper.humanDateSubtitle(e.date)})');
        sb.writeln();
      }
      final pin = e.isPinned ? ' ★' : '';
      if (e.kind == ThoughtKind.summary) {
        sb.writeln('> **[Итог дня · ${e.time}]$pin**');
        for (final line in e.text.split('\n')) {
          sb.writeln('> $line');
        }
        sb.writeln();
      } else {
        sb.writeln('- **${e.time}** · *${ThoughtKind.label(e.kind)}*$pin — ${e.text}');
      }
    }
    return sb.toString();
  }

  void applyJsonString(String raw, {bool persist = true}) {
    final decoded = json.decode(raw) as Map<String, dynamic>;
    atmosphereId = (decoded['atmosphereId'] ?? 'ether').toString();
    hasSeenGuide = (decoded['hasSeenGuide'] as bool?) ?? false;

    if (decoded['graphConfig'] is Map) {
      graphConfig = GraphConfig.fromJson(Map<String, dynamic>.from(decoded['graphConfig'] as Map));
    } else {
      graphConfig = GraphConfig(
        includeTags: (decoded['graphIncludeTags'] as bool?) ?? true,
        includeSemantic: (decoded['graphIncludeSemantic'] as bool?) ?? true,
        includeTemporal: (decoded['graphIncludeTemporal'] as bool?) ?? false,
      );
    }

    if (decoded['visualConfig'] is Map) {
      visualConfig =
          AppVisualConfig.fromJson(Map<String, dynamic>.from(decoded['visualConfig'] as Map));
    }

    bool hadLegacyDemo = false;
    if (decoded['entries'] is List) {
      final rawList = (decoded['entries'] as List).whereType<Map>().toList();
      final filtered = rawList.where((m) {
        final isDemoFlag = m['isDemo'] == true;
        final isDemoId = (m['id'] ?? '').toString().startsWith('demo_');
        if (isDemoFlag || isDemoId) {
          hadLegacyDemo = true;
          return false;
        }
        return true;
      });
      entries = filtered
          .map((m) => ThoughtEntry.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    }
    notifyListeners();
    if (persist || hadLegacyDemo) {
      save();
    }
  }

  void markGuideSeen() {
    if (hasSeenGuide) return;
    hasSeenGuide = true;
    notifyListeners();
    save();
  }

  void setAtmosphere(String id) {
    atmosphereId = id;
    notifyListeners();
    save();
  }

  void updateVisualConfig(AppVisualConfig updated) {
    visualConfig = updated;
    notifyListeners();
    save();
  }

  void resetVisualConfig() {
    visualConfig = const AppVisualConfig();
    atmosphereId = 'ether';
    notifyListeners();
    save();
  }

  void updateGraphConfig(GraphConfig updated) {
    graphConfig = updated;
    notifyListeners();
    save();
  }

  void resetGraphConfig() {
    graphConfig = const GraphConfig();
    notifyListeners();
    save();
  }

  ThoughtEntry addEntry({
    required String text,
    required String date,
    String kind = ThoughtKind.thought,
    List<String> manualLinks = const [],
  }) {
    final now = DateTime.now();
    final ms = now.millisecondsSinceEpoch;
    final id = 'th_${ms}_${entries.length}';

    if (kind == ThoughtKind.summary) {
      final existingIdx = entries.indexWhere((e) => e.date == date && e.kind == ThoughtKind.summary);
      if (existingIdx != -1) {
        final existing = entries[existingIdx];
        final merged = existing.copyWith(
          text: '${existing.text}\n\n${text.trim()}',
          updatedAt: ms,
        );
        entries[existingIdx] = merged;
        notifyListeners();
        save();
        return merged;
      }
    }

    final item = ThoughtEntry(
      id: id,
      date: date,
      time: DateHelper.nowHm(),
      createdAt: ms,
      updatedAt: ms,
      text: text.trim(),
      kind: kind,
      manualLinks: manualLinks,
    );
    entries.add(item);
    notifyListeners();
    save();
    return item;
  }

  void updateEntry(
    String id, {
    String? text,
    String? kind,
    bool? isPinned,
    List<String>? manualLinks,
  }) {
    final idx = entries.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    final old = entries[idx];
    entries[idx] = old.copyWith(
      text: text ?? old.text,
      kind: kind ?? old.kind,
      isPinned: isPinned ?? old.isPinned,
      manualLinks: manualLinks ?? old.manualLinks,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    notifyListeners();
    save();
  }

  void toggleManualLink(String idA, String idB) {
    if (idA == idB) return;
    final idxA = entries.indexWhere((e) => e.id == idA);
    final idxB = entries.indexWhere((e) => e.id == idB);
    if (idxA == -1 || idxB == -1) return;

    final a = entries[idxA];
    final b = entries[idxB];
    final linksA = [...a.manualLinks];
    final linksB = [...b.manualLinks];

    if (linksA.contains(idB)) {
      linksA.remove(idB);
      linksB.remove(idA);
    } else {
      linksA.add(idB);
      if (!linksB.contains(idA)) linksB.add(idA);
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    entries[idxA] = a.copyWith(manualLinks: linksA, updatedAt: now);
    entries[idxB] = b.copyWith(manualLinks: linksB, updatedAt: now);
    notifyListeners();
    save();
  }

  void deleteEntry(String id) {
    entries.removeWhere((e) => e.id == id);
    for (int i = 0; i < entries.length; i++) {
      if (entries[i].manualLinks.contains(id)) {
        final cleaned = entries[i].manualLinks.where((x) => x != id).toList();
        entries[i] = entries[i].copyWith(manualLinks: cleaned);
      }
    }
    notifyListeners();
    save();
  }

  List<String> allKnownTags() {
    final counts = <String, int>{};
    for (final e in entries) {
      for (final t in e.tags) {
        counts[t] = (counts[t] ?? 0) + 1;
      }
    }
    final list = counts.keys.toList()
      ..sort((a, b) => (counts[b] ?? 0).compareTo(counts[a] ?? 0));
    return list;
  }

  List<String> allKnownWikiTopics() {
    final counts = <String, int>{};
    final display = <String, String>{};
    for (final e in entries) {
      for (final w in e.wikiLinks) {
        final k = w.toLowerCase();
        display.putIfAbsent(k, () => w);
        counts[k] = (counts[k] ?? 0) + 1;
      }
    }
    final keys = counts.keys.toList()
      ..sort((a, b) => (counts[b] ?? 0).compareTo(counts[a] ?? 0));
    return keys.map((k) => display[k]!).toList();
  }

  /// Детальный разбор всех связей записи с понятными причинами для человека
  List<ThoughtConnectionMatch> analyzeConnectionsFor(ThoughtEntry target) {
    final tTags = target.tags.toSet();
    final tWikis = {for (final w in target.wikiLinks) w.toLowerCase(): w};
    final tStems = target.keywords;

    final matches = <ThoughtConnectionMatch>[];
    for (final other in entries) {
      if (other.id == target.id) continue;
      final reasons = <String>[];
      int weight = 0;

      if (target.manualLinks.contains(other.id) || other.manualLinks.contains(target.id)) {
        reasons.add('Прямая связь вручную');
        weight += 6;
      }

      for (final ow in other.wikiLinks) {
        final key = ow.toLowerCase();
        if (tWikis.containsKey(key)) {
          reasons.add('Тема [[${tWikis[key]}]]');
          weight += 4;
        }
      }

      for (final ot in other.tags) {
        if (tTags.contains(ot)) {
          reasons.add('Тег #$ot');
          weight += 3;
        }
      }

      final commonStems = other.keywords.intersection(tStems);
      if (commonStems.isNotEmpty) {
        reasons.add('Общий смысл (${commonStems.take(2).join(', ')}…)');
        weight += commonStems.length * 2;
      }

      if (reasons.isNotEmpty) {
        matches.add(ThoughtConnectionMatch(other: other, reasons: reasons, weight: weight));
      }
    }

    matches.sort((a, b) {
      final cmp = b.weight.compareTo(a.weight);
      if (cmp != 0) return cmp;
      return b.other.createdAt.compareTo(a.other.createdAt);
    });
    return matches;
  }

  int connectionScore(ThoughtEntry target) => analyzeConnectionsFor(target).length;
}

// ==================== ДВИЖОК НЕЙРОГРАФА (120 FPS FORCE PHYSICS) ====================

enum GraphNodeType { thought, wiki, tag }

enum GraphEdgeType { explicit, wiki, tag, semantic, temporal }

class GraphNode {
  final String id;
  final GraphNodeType type;
  final String label;
  final String subtitle;
  final Color color;
  final ThoughtEntry? entry;
  final int timestamp;

  double x;
  double y;
  double vx = 0;
  double vy = 0;
  double baseRadius;
  int degree = 0;
  bool isPinned = false;
  bool lockedOnCanvas = false;

  GraphNode({
    required this.id,
    required this.type,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.timestamp,
    required this.x,
    required this.y,
    this.entry,
    this.baseRadius = 8.0,
    this.isPinned = false,
    this.lockedOnCanvas = false,
  });

  double radiusScaled(double scale) =>
      ((baseRadius + math.min(degree * 1.25, 8.5)) * scale).clamp(4.5, 32.0);

  double get radius => radiusScaled(1.0);
}

class GraphEdge {
  final String sourceId;
  final String targetId;
  final GraphEdgeType type;
  final double strength;
  final String? reason;

  const GraphEdge({
    required this.sourceId,
    required this.targetId,
    required this.type,
    required this.strength,
    this.reason,
  });
}

class BackgroundStar {
  final double nx;
  final double ny;
  final double size;
  final double alpha;
  final double depth;

  const BackgroundStar(this.nx, this.ny, this.size, this.alpha, this.depth);
}

class ConstellationGraph {
  final List<GraphNode> nodes = [];
  final List<GraphEdge> edges = [];
  final Map<String, GraphNode> nodeMap = {};
  final List<BackgroundStar> starfield = [];
  final Set<String> lockedNodeIds = {};

  GraphConfig config = const GraphConfig();
  double temperature = 1.0;
  double pulseClock = 0.0;
  String? draggedNodeId;

  ConstellationGraph() {
    final rng = math.Random(42);
    for (int i = 0; i < 72; i++) {
      starfield.add(
        BackgroundStar(
          rng.nextDouble() * 2 - 1,
          rng.nextDouble() * 2 - 1,
          0.7 + rng.nextDouble() * 1.6,
          0.10 + rng.nextDouble() * 0.30,
          0.15 + rng.nextDouble() * 0.65,
        ),
      );
    }
  }

  void toggleLockNode(String nodeId) {
    final n = nodeMap[nodeId];
    if (n == null) return;
    if (lockedNodeIds.contains(nodeId)) {
      lockedNodeIds.remove(nodeId);
      n.lockedOnCanvas = false;
      wake(0.6);
    } else {
      lockedNodeIds.add(nodeId);
      n.lockedOnCanvas = true;
      n.vx = 0;
      n.vy = 0;
    }
  }

  void rebuild({
    required List<ThoughtEntry> entries,
    required CosmicAtmosphere accent,
    GraphConfig? graphConfig,
    bool? includeTags,
    bool? includeSemantic,
    bool? includeTemporal,
  }) {
    final cfg = (graphConfig ?? config).copyWith(
      includeTags: includeTags,
      includeSemantic: includeSemantic,
      includeTemporal: includeTemporal,
    );
    config = cfg;

    final prevPositions = <String, Offset>{
      for (final n in nodes) n.id: Offset(n.x, n.y),
    };

    nodes.clear();
    edges.clear();
    nodeMap.clear();

    final visibleEntries = entries
        .where((e) => !cfg.hiddenKinds.contains(e.kind))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    // 1. Узлы мыслей
    for (int i = 0; i < visibleEntries.length; i++) {
      final e = visibleEntries[i];
      final nodeId = 'entry:${e.id}';
      final prev = prevPositions[nodeId];
      final angle = i * 2.399963;
      final dist = 48.0 + 32.0 * math.sqrt(i + 1);
      final pos = prev ?? Offset(math.cos(angle) * dist, math.sin(angle) * dist);

      final node = GraphNode(
        id: nodeId,
        type: GraphNodeType.thought,
        label: ThoughtParser.shortTitle(e.text, maxChars: 28),
        subtitle: '${DateHelper.shortBadge(e.date)} · ${ThoughtKind.label(e.kind)}',
        color: ThoughtKind.color(e.kind, accent),
        timestamp: e.createdAt,
        x: pos.dx,
        y: pos.dy,
        entry: e,
        baseRadius: e.kind == ThoughtKind.summary ? 11.2 : (e.isPinned ? 9.6 : 7.6),
        isPinned: e.isPinned,
        lockedOnCanvas: lockedNodeIds.contains(nodeId),
      );
      nodes.add(node);
      nodeMap[node.id] = node;
    }

    final edgeKeys = <String>{};
    void addEdge(String a, String b, GraphEdgeType type, double strength, [String? reason]) {
      if (a == b) return;
      if (!nodeMap.containsKey(a) || !nodeMap.containsKey(b)) return;
      final key = a.compareTo(b) < 0 ? '$a|$b' : '$b|$a';
      if (!edgeKeys.add(key)) return;
      edges.add(
        GraphEdge(
          sourceId: a,
          targetId: b,
          type: type,
          strength: strength,
          reason: reason,
        ),
      );
      nodeMap[a]!.degree++;
      nodeMap[b]!.degree++;
    }

    // 2. Прямые ручные связи
    for (final e in visibleEntries) {
      for (final targetEntryId in e.manualLinks) {
        addEdge('entry:${e.id}', 'entry:$targetEntryId', GraphEdgeType.explicit, 1.0, 'Прямая связь');
      }
    }

    // 3. Центры тем [[Тема]]
    if (cfg.includeWikiHubs) {
      final wikiBuckets = <String, List<ThoughtEntry>>{};
      final wikiTitles = <String, String>{};
      for (final e in visibleEntries) {
        for (final w in e.wikiLinks) {
          final key = w.toLowerCase();
          wikiTitles.putIfAbsent(key, () => w);
          wikiBuckets.putIfAbsent(key, () => []).add(e);
        }
      }

      int wikiIndex = 0;
      wikiBuckets.forEach((key, linkedEntries) {
        final hubId = 'wiki:$key';
        final prev = prevPositions[hubId];
        final angle = wikiIndex * 1.9 + 0.7;
        final dist = 36.0 + (wikiIndex % 4) * 34.0;
        final pos = prev ?? Offset(math.cos(angle) * dist, math.sin(angle) * dist);
        wikiIndex++;

        final minTs = linkedEntries.map((e) => e.createdAt).reduce((a, b) => a < b ? a : b);

        final hub = GraphNode(
          id: hubId,
          type: GraphNodeType.wiki,
          label: wikiTitles[key]!,
          subtitle: 'Тема · ${linkedEntries.length} зап.',
          color: accent.primary,
          timestamp: minTs,
          x: pos.dx,
          y: pos.dy,
          baseRadius: 10.4,
          lockedOnCanvas: lockedNodeIds.contains(hubId),
        );
        nodes.add(hub);
        nodeMap[hubId] = hub;

        for (final e in linkedEntries) {
          addEdge('entry:${e.id}', hubId, GraphEdgeType.wiki, 0.94, '[[${wikiTitles[key]}]]');
        }
      });
    } else {
      // Если узлы [[Тем]] скрыты, напрямую соединяем записи с одинаковой [[Темой]]
      for (int i = 0; i < visibleEntries.length; i++) {
        final setA = visibleEntries[i].wikiLinks.map((w) => w.toLowerCase()).toSet();
        if (setA.isEmpty) continue;
        for (int j = i + 1; j < visibleEntries.length; j++) {
          final setB = visibleEntries[j].wikiLinks.map((w) => w.toLowerCase()).toSet();
          final inter = setA.intersection(setB);
          if (inter.isNotEmpty) {
            addEdge(
              'entry:${visibleEntries[i].id}',
              'entry:${visibleEntries[j].id}',
              GraphEdgeType.wiki,
              0.9,
              '[[${inter.first}]]',
            );
          }
        }
      }
    }

    // 4. Рубрики #тегов
    if (cfg.includeTags) {
      final tagBuckets = <String, List<ThoughtEntry>>{};
      for (final e in visibleEntries) {
        for (final t in e.tags) {
          tagBuckets.putIfAbsent(t, () => []).add(e);
        }
      }
      int tagIdx = 0;
      tagBuckets.forEach((tag, linkedEntries) {
        final hubId = 'tag:$tag';
        final prev = prevPositions[hubId];
        final angle = tagIdx * 2.1 + 1.4;
        final dist = 74.0 + (tagIdx % 5) * 30.0;
        final pos = prev ?? Offset(math.cos(angle) * dist, math.sin(angle) * dist);
        tagIdx++;

        final minTs = linkedEntries.map((e) => e.createdAt).reduce((a, b) => a < b ? a : b);

        final hub = GraphNode(
          id: hubId,
          type: GraphNodeType.tag,
          label: '#$tag',
          subtitle: 'Тег · ${linkedEntries.length} зап.',
          color: accent.secondary,
          timestamp: minTs,
          x: pos.dx,
          y: pos.dy,
          baseRadius: 8.5,
          lockedOnCanvas: lockedNodeIds.contains(hubId),
        );
        nodes.add(hub);
        nodeMap[hubId] = hub;

        for (final e in linkedEntries) {
          addEdge('entry:${e.id}', hubId, GraphEdgeType.tag, 0.72, '#$tag');
        }
      });
    }

    // 5. Смысловой резонанс по общим корням слов
    if (cfg.includeSemantic && visibleEntries.length >= 2) {
      final stemList = [for (final e in visibleEntries) e.keywords];
      for (int i = 0; i < visibleEntries.length; i++) {
        if (stemList[i].isEmpty) continue;
        int addedForNode = 0;
        for (int j = i + 1; j < visibleEntries.length; j++) {
          if (addedForNode >= 3) break;
          final common = stemList[i].intersection(stemList[j]);
          if (common.isNotEmpty) {
            final strength = (0.35 + common.length * 0.14).clamp(0.35, 0.75);
            addEdge(
              'entry:${visibleEntries[i].id}',
              'entry:${visibleEntries[j].id}',
              GraphEdgeType.semantic,
              strength,
              'общие слова: ${common.first}…',
            );
            addedForNode++;
          }
        }
      }
    }

    // 6. Хронологическая нить внутри одного дня
    if (cfg.includeTemporal && visibleEntries.length >= 2) {
      for (int i = 0; i < visibleEntries.length - 1; i++) {
        final a = visibleEntries[i];
        final b = visibleEntries[i + 1];
        if (a.date == b.date) {
          addEdge('entry:${a.id}', 'entry:${b.id}', GraphEdgeType.temporal, 0.35, a.date);
        }
      }
    }

    // 7. Опция «Скрыть одиночные точки без связей» (как Orphans в Obsidian)
    if (cfg.hideOrphans) {
      nodes.removeWhere((n) {
        if (n.degree == 0) {
          nodeMap.remove(n.id);
          return true;
        }
        return false;
      });
    }

    temperature = prevPositions.isEmpty ? 1.0 : 0.62;
  }

  void wake([double heat = 0.78]) {
    if (heat > temperature) {
      temperature = heat;
    }
  }

  void step(double dt) {
    final clampedDt = dt.clamp(0.004, 0.035);
    pulseClock = (pulseClock + clampedDt * 0.45) % 1.0;

    if (nodes.isEmpty) return;

    final minTemp = config.ambientDrift ? 0.04 : 0.001;
    temperature = math.max(minTemp, temperature * 0.982);

    if (temperature <= 0.002 && draggedNodeId == null && !config.ambientDrift) {
      return; // Полный покой после укладки созвездий (как в Obsidian)
    }

    final nCount = nodes.length;
    final repulsionK = 6800.0 * config.repelForce;
    final gravityK = 0.018 * config.centerForce;

    // 1. Отталкивание точек друг от друга
    for (int i = 0; i < nCount; i++) {
      final a = nodes[i];
      for (int j = i + 1; j < nCount; j++) {
        final b = nodes[j];
        double dx = b.x - a.x;
        double dy = b.y - a.y;
        double distSq = dx * dx + dy * dy;
        if (distSq < 12.0) {
          dx = (i.isEven ? 1.0 : -1.0) * 3.5;
          dy = (j.isEven ? 1.0 : -1.0) * 3.5;
          distSq = 24.5;
        }
        if (distSq > 340000.0) continue;
        final dist = math.sqrt(distSq);
        final force = repulsionK / distSq;
        final fx = (dx / dist) * force;
        final fy = (dy / dist) * force;

        if (a.id != draggedNodeId && !a.lockedOnCanvas) {
          a.vx -= fx * clampedDt;
          a.vy -= fy * clampedDt;
        }
        if (b.id != draggedNodeId && !b.lockedOnCanvas) {
          b.vx += fx * clampedDt;
          b.vy += fy * clampedDt;
        }
      }
    }

    // 2. Пружинное притяжение по линиям связей
    final baseDist = config.linkDistance;
    for (final edge in edges) {
      final a = nodeMap[edge.sourceId];
      final b = nodeMap[edge.targetId];
      if (a == null || b == null) continue;

      final dx = b.x - a.x;
      final dy = b.y - a.y;
      final dist = math.sqrt(dx * dx + dy * dy) + 0.01;
      final targetLen = edge.type == GraphEdgeType.wiki
          ? baseDist * 0.82
          : (edge.type == GraphEdgeType.tag
              ? baseDist * 0.96
              : (edge.type == GraphEdgeType.explicit ? baseDist * 0.78 : baseDist * 1.16));
      final displacement = dist - targetLen;
      final k = 0.21 * edge.strength * config.linkForce;
      final fx = (dx / dist) * displacement * k;
      final fy = (dy / dist) * displacement * k;

      if (a.id != draggedNodeId && !a.lockedOnCanvas) {
        a.vx += fx;
        a.vy += fy;
      }
      if (b.id != draggedNodeId && !b.lockedOnCanvas) {
        b.vx -= fx;
        b.vy -= fy;
      }
    }

    // 3. Тяга к центру + опциональное дыхание + затухание
    const damping = 0.80;
    for (int i = 0; i < nCount; i++) {
      final n = nodes[i];
      if (n.id == draggedNodeId || n.lockedOnCanvas) {
        n.vx = 0;
        n.vy = 0;
        continue;
      }
      n.vx -= n.x * gravityK;
      n.vy -= n.y * gravityK;

      if (config.ambientDrift) {
        final driftPhase = pulseClock * math.pi * 2 + i * 1.37;
        n.vx += math.cos(driftPhase) * 0.05;
        n.vy += math.sin(driftPhase) * 0.05;
      }

      n.vx *= damping;
      n.vy *= damping;

      final speedScale = 0.25 + 0.75 * temperature;
      const maxStep = 14.0;
      n.x += (n.vx * speedScale).clamp(-maxStep, maxStep);
      n.y += (n.vy * speedScale).clamp(-maxStep, maxStep);
    }
  }

  Set<String> neighborsOf(String nodeId) {
    final res = <String>{};
    for (final e in edges) {
      if (e.sourceId == nodeId) res.add(e.targetId);
      if (e.targetId == nodeId) res.add(e.sourceId);
    }
    return res;
  }
}

// ==================== КОРНЕВОЕ ПРИЛОЖЕНИЕ ====================

class ThoughtDiaryApp extends StatelessWidget {
  const ThoughtDiaryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: DiaryStore.instance,
      builder: (context, _) {
        final store = DiaryStore.instance;
        final atm = store.atmosphere;
        final visual = store.visualConfig;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Дневник',
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            scaffoldBackgroundColor: visual.abyssBg,
            colorScheme: ColorScheme.dark(
              primary: atm.primary,
              secondary: atm.secondary,
              surface: visual.nebulaBg,
            ),
            splashFactory: InkSparkle.splashFactory,
            textSelectionTheme: TextSelectionThemeData(
              cursorColor: atm.primary,
              selectionColor: cAlpha(atm.primary, 0.28),
              selectionHandleColor: atm.primary,
            ),
          ),
          home: const DiaryShellScreen(),
        );
      },
    );
  }
}

// ==================== ГЛАВНАЯ ОБОЛОЧКА (3 ОТДЕЛЬНЫХ ПРОСТРАНСТВА) ====================

class DiaryShellScreen extends StatefulWidget {
  const DiaryShellScreen({super.key});

  @override
  State<DiaryShellScreen> createState() => _DiaryShellScreenState();
}

class _DiaryShellScreenState extends State<DiaryShellScreen> {
  int _tabIndex = 0; // 0: Поток, 1: Граф, 2: Память
  String _selectedDate = DateHelper.todayIso();
  String? _graphFocusNodeId;
  String? _pendingSharedDraft;
  String? _memoryFilterQuery;
  bool _guideAutoTriggered = false;

  @override
  void initState() {
    super.initState();
    NativeSystemService.listenSharedText(_handleIncomingShare);
    _checkInitialShare();

    // Автоматический показ интерактивной книжки-гайда ровно 1 раз при первом запуске
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _guideAutoTriggered) return;
      if (!DiaryStore.instance.hasSeenGuide) {
        _guideAutoTriggered = true;
        DiaryStore.instance.markGuideSeen();
        _openInteractiveGuide(initialChapter: 0, isFirstLaunch: true);
      }
    });
  }

  Future<void> _checkInitialShare() async {
    final shared = await NativeSystemService.consumeInitialShare();
    if (shared != null && mounted) {
      _handleIncomingShare(shared);
    }
  }

  void _handleIncomingShare(String sharedText) {
    setState(() {
      _selectedDate = DateHelper.todayIso();
      _tabIndex = 0;
      _pendingSharedDraft = sharedText;
    });
    _showToast('Текст принят из «Поделиться»');
  }

  void _showToast(String message) {
    if (!mounted) return;
    final atm = DiaryStore.instance.atmosphere;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: ColorValue.glassElevated,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 84),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: cAlpha(atm.primary, 0.45)),
          ),
          duration: const Duration(seconds: 2),
          content: Text(
            message,
            style: const TextStyle(color: ColorValue.starlight, fontSize: 13.5),
          ),
        ),
      );
  }

  void _openInteractiveGuide({int initialChapter = 0, bool isFirstLaunch = false}) {
    HapticFeedback.selectionClick();
    FocusManager.instance.primaryFocus?.unfocus();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return InteractiveGuideBookSheet(
          initialChapter: initialChapter,
          isFirstLaunch: isFirstLaunch,
          onJumpToTab: (tabIdx) {
            DiaryStore.instance.markGuideSeen();
            Navigator.pop(ctx);
            setState(() => _tabIndex = tabIdx);
          },
          onFinish: () {
            DiaryStore.instance.markGuideSeen();
            Navigator.pop(ctx);
          },
        );
      },
    ).whenComplete(() {
      DiaryStore.instance.markGuideSeen();
    });
  }

  void _openInGraph(String nodeId) {
    HapticFeedback.lightImpact();
    setState(() {
      _graphFocusNodeId = nodeId;
      _tabIndex = 1;
    });
  }

  void _openDayInStream(String dateIso) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedDate = dateIso;
      _tabIndex = 0;
    });
  }

  void _openFilterInMemory(String query) {
    HapticFeedback.selectionClick();
    setState(() {
      _memoryFilterQuery = query;
      _tabIndex = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = DiaryStore.instance;
    final atm = store.atmosphere;
    final visual = store.visualConfig;
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 90;

    Widget activeScreen;
    switch (_tabIndex) {
      case 1:
        activeScreen = NeuralGraphView(
          key: const ValueKey('space_graph'),
          initialFocusNodeId: _graphFocusNodeId,
          onConsumedFocus: () => _graphFocusNodeId = null,
          onOpenEntryDay: _openDayInStream,
          onShowLinkSheet: (entry) => _showManualLinkSheet(context, entry),
        );
        break;
      case 2:
        activeScreen = MemoryArchiveView(
          key: const ValueKey('space_memory'),
          externalQuery: _memoryFilterQuery,
          onConsumedExternalQuery: () => _memoryFilterQuery = null,
          onOpenInGraph: _openInGraph,
          onOpenDayInStream: _openDayInStream,
          onOpenTokenSheet: (type, val) => _showTokenConnectionsSheet(context, type, val),
          onShowConnectionsBreakdown: (entry) => _showEntryConnectionsSheet(context, entry),
        );
        break;
      default:
        activeScreen = StreamDayView(
          key: const ValueKey('space_stream'),
          selectedDate: _selectedDate,
          pendingSharedDraft: _pendingSharedDraft,
          onConsumedSharedDraft: () => _pendingSharedDraft = null,
          onDateChanged: (d) => setState(() => _selectedDate = d),
          onOpenInGraph: _openInGraph,
          onOpenTokenSheet: (type, val) => _showTokenConnectionsSheet(context, type, val),
          onShowConnectionsBreakdown: (entry) => _showEntryConnectionsSheet(context, entry),
          onShowLinkSheet: (entry) => _showManualLinkSheet(context, entry),
          onOpenSettings: () => _showStudioSettingsSheet(context),
          onToast: _showToast,
        );
    }

    return Scaffold(
      backgroundColor: visual.abyssBg,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _AmbientNebulaPainter(
                  primary: atm.primary,
                  secondary: atm.secondary,
                  glowIntensity: visual.glowIntensity,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: visual.inputAnimation == 'minimal'
                  ? Duration.zero
                  : visual.scaledDuration(220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: activeScreen,
            ),
          ),
          if (!keyboardOpen)
            Positioned(
              left: 0,
              right: 0,
              bottom: MediaQuery.of(context).padding.bottom + 12,
              child: Center(
                child: _FloatingSpaceDock(
                  currentIndex: _tabIndex,
                  atmosphere: atm,
                  onChanged: (idx) {
                    if (_tabIndex == idx) return;
                    store.triggerHaptic();
                    FocusManager.instance.primaryFocus?.unfocus();
                    setState(() => _tabIndex = idx);
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Понятный лист объяснения связей конкретной записи («почему эти мысли связаны»)
  void _showEntryConnectionsSheet(BuildContext context, ThoughtEntry entry) {
    HapticFeedback.selectionClick();
    final store = DiaryStore.instance;
    final atm = store.atmosphere;
    final matches = store.analyzeConnectionsFor(entry);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.74,
          ),
          decoration: BoxDecoration(
            color: ColorValue.nebula,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: Border.all(color: cAlpha(atm.primary, 0.38)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: cAlpha(ColorValue.mist, 0.35),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Связи этой записи (${matches.length})',
                            style: const TextStyle(
                              color: ColorValue.starlight,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'Показывает, какие мысли притягиваются к ней и почему',
                            style: TextStyle(color: ColorValue.mist, fontSize: 12.2),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openInGraph('entry:${entry.id}');
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: atm.primary,
                        backgroundColor: cAlpha(atm.primary, 0.13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                      ),
                      icon: const Icon(Icons.hub_outlined, size: 16),
                      label: const Text('На графе', style: TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (matches.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: ColorValue.glass,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Пока нет связанных записей',
                          style: TextStyle(
                            color: ColorValue.starlight,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Добавь общую [[Тему]] в двойных скобках, поставь #тег или свяжи её с другой записью вручную.',
                          style: TextStyle(color: ColorValue.mist, fontSize: 13, height: 1.45),
                        ),
                        const SizedBox(height: 10),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showManualLinkSheet(context, entry);
                          },
                          icon: const Icon(Icons.add_link_rounded, size: 17),
                          label: const Text('Связать с другой записью вручную'),
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: matches.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, idx) {
                        final m = matches[idx];
                        final other = m.other;
                        final kCol = ThoughtKind.color(other.kind, atm);
                        return InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            Navigator.pop(ctx);
                            _openDayInStream(other.date);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: ColorValue.glass,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: cAlpha(ColorValue.border, 0.55)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(color: kCol, shape: BoxShape.circle),
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      '${DateHelper.shortBadge(other.date)} · ${other.time} · ${ThoughtKind.label(other.kind)}',
                                      style: const TextStyle(color: ColorValue.mist, fontSize: 11.8),
                                    ),
                                    const Spacer(),
                                    const Text(
                                      'К записи →',
                                      style: TextStyle(color: ColorValue.softText, fontSize: 11.5),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 7),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 5,
                                  children: m.reasons.map((r) {
                                    return Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: cAlpha(atm.primary, 0.12),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        r,
                                        style: TextStyle(
                                          color: atm.primary,
                                          fontSize: 11.2,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  other.text,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: ColorValue.starlight,
                                    fontSize: 13.8,
                                    height: 1.44,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showTokenConnectionsSheet(BuildContext context, InlineTokenType type, String value) {
    HapticFeedback.selectionClick();
    if (type == InlineTokenType.url) {
      Clipboard.setData(ClipboardData(text: value));
      _showToast('Ссылка скопирована в буфер обмена');
      return;
    }

    final store = DiaryStore.instance;
    final atm = store.atmosphere;
    final isWiki = type == InlineTokenType.wiki;
    final norm = value.toLowerCase();

    final matched = store.entries.where((e) {
      if (isWiki) {
        return e.wikiLinks.any((w) => w.toLowerCase() == norm);
      } else {
        return e.tags.contains(norm);
      }
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final graphNodeId = isWiki ? 'wiki:$norm' : 'tag:$norm';
    final displayTitle = isWiki ? '◆ Тема: $value' : '◎ Тег: #$value';
    final accent = isWiki ? atm.primary : atm.secondary;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.72,
          ),
          decoration: BoxDecoration(
            color: ColorValue.nebula,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: Border.all(color: cAlpha(accent, 0.35)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: cAlpha(ColorValue.mist, 0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayTitle,
                          style: TextStyle(
                            color: accent,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isWiki
                              ? 'Объединяет ${matched.length} зап. вокруг общего центра в графе'
                              : 'Рубрика объединяет ${matched.length} зап.',
                          style: const TextStyle(color: ColorValue.mist, fontSize: 12.2),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      if (isWiki && !store.graphConfig.includeWikiHubs) {
                        store.updateGraphConfig(store.graphConfig.copyWith(includeWikiHubs: true));
                      } else if (!isWiki && !store.graphConfig.includeTags) {
                        store.updateGraphConfig(store.graphConfig.copyWith(includeTags: true));
                      }
                      _openInGraph(graphNodeId);
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: accent,
                      backgroundColor: cAlpha(accent, 0.12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.hub_outlined, size: 17),
                    label: const Text('В графе', style: TextStyle(fontSize: 13)),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openFilterInMemory(isWiki ? value : '#$value');
                    },
                    tooltip: 'Найти все в Памяти',
                    icon: const Icon(Icons.manage_search_rounded, color: ColorValue.softText),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: matched.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final item = matched[i];
                    final kColor = ThoughtKind.color(item.kind, atm);
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        Navigator.pop(ctx);
                        _openDayInStream(item.date);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: ColorValue.glass,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: cAlpha(ColorValue.border, 0.55)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(color: kColor, shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  '${DateHelper.shortBadge(item.date)} · ${item.time} · ${ThoughtKind.label(item.kind)}',
                                  style: const TextStyle(color: ColorValue.mist, fontSize: 12),
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            Text(
                              item.text,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: ColorValue.starlight,
                                fontSize: 14,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showManualLinkSheet(BuildContext context, ThoughtEntry source) {
    final store = DiaryStore.instance;
    final atm = store.atmosphere;
    String filter = '';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final currentSource = store.entries.firstWhere(
              (x) => x.id == source.id,
              orElse: () => source,
            );
            final candidates = store.entries.where((e) {
              if (e.id == source.id) return false;
              if (filter.trim().isEmpty) return true;
              return e.text.toLowerCase().contains(filter.trim().toLowerCase());
            }).toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.75,
                ),
                decoration: BoxDecoration(
                  color: ColorValue.nebula,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
                  border: Border.all(color: cAlpha(atm.primary, 0.35)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: cAlpha(ColorValue.mist, 0.35),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Связать две записи напрямую',
                      style: TextStyle(
                        color: ColorValue.starlight,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Нажми на любую запись ниже — между ними появится прямая линия в Графе',
                      style: TextStyle(color: ColorValue.mist, fontSize: 12.2),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (v) => setModalState(() => filter = v),
                      style: const TextStyle(color: ColorValue.starlight, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Поиск по тексту записей…',
                        hintStyle: const TextStyle(color: ColorValue.mist, fontSize: 13.5),
                        prefixIcon: const Icon(Icons.search_rounded, size: 19, color: ColorValue.mist),
                        filled: true,
                        fillColor: ColorValue.glass,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: candidates.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 28),
                              child: Center(
                                child: Text(
                                  'Подходящих записей не найдено',
                                  style: TextStyle(color: ColorValue.mist),
                                ),
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              itemCount: candidates.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 8),
                              itemBuilder: (_, idx) {
                                final other = candidates[idx];
                                final isLinked = currentSource.manualLinks.contains(other.id);
                                return InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    store.toggleManualLink(source.id, other.id);
                                    setModalState(() {});
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                                    decoration: BoxDecoration(
                                      color: isLinked ? cAlpha(atm.primary, 0.14) : ColorValue.glass,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isLinked
                                            ? cAlpha(atm.primary, 0.65)
                                            : cAlpha(ColorValue.border, 0.45),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          isLinked
                                              ? Icons.check_circle_rounded
                                              : Icons.add_circle_outline_rounded,
                                          color: isLinked ? atm.primary : ColorValue.mist,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${DateHelper.shortBadge(other.date)} · ${ThoughtKind.label(other.kind)}',
                                                style: const TextStyle(
                                                  color: ColorValue.mist,
                                                  fontSize: 11.5,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                other.text,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: ColorValue.starlight,
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showStudioSettingsSheet(BuildContext context) async {
    final store = DiaryStore.instance;
    final hasRollback = await store.hasRollbackSnapshot();
    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return AnimatedBuilder(
          animation: store,
          builder: (ctx, _) {
            final atm = store.atmosphere;
            final visual = store.visualConfig;
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.88,
              ),
              decoration: BoxDecoration(
                color: visual.nebulaBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
                border: Border.all(color: cAlpha(ColorValue.border, 0.7)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: cAlpha(ColorValue.mist, 0.35),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Настройки',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: ColorValue.starlight,
                                fontSize: 19.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              store.triggerHaptic();
                              store.resetVisualConfig();
                              _showToast('Оформление сброшено по умолчанию');
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: visual.glassBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: cAlpha(ColorValue.border, 0.5)),
                              ),
                              child: const Text(
                                'Сбросить вид',
                                style: TextStyle(color: ColorValue.mist, fontSize: 11.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        '100% оффлайн · без интернета · все записи только на телефоне',
                        style: TextStyle(color: ColorValue.mist, fontSize: 12),
                      ),
                      const SizedBox(height: 14),

                      // Единственное место постоянного вызова книжки-гайда
                      InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          Navigator.pop(ctx);
                          _openInteractiveGuide(initialChapter: 0);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                cAlpha(atm.primary, 0.18),
                                cAlpha(atm.secondary, 0.12),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: cAlpha(atm.primary, 0.5)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: cAlpha(atm.primary, 0.18),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(Icons.menu_book_rounded, color: atm.primary, size: 21),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Книжка-гайд по приложению',
                                      style: TextStyle(
                                        color: ColorValue.starlight,
                                        fontSize: 14.2,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Типы записей, связи и настройка графа',
                                      style: TextStyle(color: ColorValue.softText, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.chevron_right_rounded, color: atm.primary),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),
                      const Text(
                        'Атмосфера и цветокоррекция',
                        style: TextStyle(
                          color: ColorValue.softText,
                          fontSize: 13.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: CosmicAtmosphere.presets.map((preset) {
                          final selected = preset.id == atm.id;
                          final gradedDot = visual.gradeColor(preset.primary);
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              store.triggerHaptic();
                              store.setAtmosphere(preset.id);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                              decoration: BoxDecoration(
                                color: selected ? cAlpha(gradedDot, 0.16) : visual.glassBg,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selected
                                      ? gradedDot
                                      : cAlpha(ColorValue.border, 0.55),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: gradedDot,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: cAlpha(
                                              gradedDot, 0.6 * visual.glowIntensity.clamp(0.0, 1.0)),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    preset.name,
                                    style: TextStyle(
                                      color: selected ? ColorValue.starlight : ColorValue.softText,
                                      fontSize: 12.6,
                                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                        decoration: BoxDecoration(
                          color: visual.glassBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: cAlpha(ColorValue.border, 0.45)),
                        ),
                        child: Column(
                          children: [
                            _CompactSliderRow(
                              label: 'Сдвиг оттенка (Тон)',
                              valueText: '${visual.hueShift.round()}°',
                              value: visual.hueShift,
                              min: -180.0,
                              max: 180.0,
                              accent: atm.primary,
                              onChanged: (v) =>
                                  store.updateVisualConfig(visual.copyWith(hueShift: v)),
                            ),
                            _CompactSliderRow(
                              label: 'Насыщенность цветов',
                              valueText: '${(visual.saturation * 100).round()}%',
                              value: visual.saturation,
                              min: 0.40,
                              max: 1.60,
                              accent: atm.secondary,
                              onChanged: (v) =>
                                  store.updateVisualConfig(visual.copyWith(saturation: v)),
                            ),
                            _CompactSliderRow(
                              label: 'Контраст фона и карточек',
                              valueText: '${(visual.contrast * 100).round()}%',
                              value: visual.contrast,
                              min: 0.85,
                              max: 1.35,
                              accent: atm.primary,
                              onChanged: (v) =>
                                  store.updateVisualConfig(visual.copyWith(contrast: v)),
                            ),
                            _CompactSliderRow(
                              label: 'Свечение неона и звёзд',
                              valueText: '${(visual.glowIntensity * 100).round()}%',
                              value: visual.glowIntensity,
                              min: 0.0,
                              max: 1.80,
                              accent: ColorValue.mint,
                              onChanged: (v) =>
                                  store.updateVisualConfig(visual.copyWith(glowIntensity: v)),
                            ),
                            const SizedBox(height: 2),
                            _CompactToggleRow(
                              label: 'Чистый чёрный фон (AMOLED)',
                              subtitle: 'Идеально глубокий чёрный #000000',
                              value: visual.pureAmoledBlack,
                              accent: atm.primary,
                              onChanged: (val) {
                                store.triggerHaptic();
                                store.updateVisualConfig(visual.copyWith(pureAmoledBlack: val));
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),
                      const Text(
                        'Анимации и интерфейс',
                        style: TextStyle(
                          color: ColorValue.softText,
                          fontSize: 13.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                        decoration: BoxDecoration(
                          color: visual.glassBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: cAlpha(ColorValue.border, 0.45)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Анимация при вводе и отправке текста',
                              style: TextStyle(color: ColorValue.softText, fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: [
                                for (final (id, title) in [
                                  ('pulse', 'Импульс'),
                                  ('sparks', 'Искры'),
                                  ('wave', 'Волна'),
                                  ('minimal', 'Минимум'),
                                ])
                                  _GraphFilterPill(
                                    label: title,
                                    active: visual.inputAnimation == id,
                                    color: atm.primary,
                                    onTap: () {
                                      store.triggerHaptic();
                                      store.updateVisualConfig(
                                          visual.copyWith(inputAnimation: id));
                                    },
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _CompactSliderRow(
                              label: 'Скорость анимаций',
                              valueText: '${(visual.animationSpeed * 100).round()}%',
                              value: visual.animationSpeed,
                              min: 0.60,
                              max: 1.60,
                              accent: atm.primary,
                              onChanged: (v) =>
                                  store.updateVisualConfig(visual.copyWith(animationSpeed: v)),
                            ),
                            _CompactSliderRow(
                              label: 'Размер шрифта записей',
                              valueText: '${(visual.textScale * 100).round()}%',
                              value: visual.textScale,
                              min: 0.88,
                              max: 1.20,
                              accent: atm.secondary,
                              onChanged: (v) =>
                                  store.updateVisualConfig(visual.copyWith(textScale: v)),
                            ),
                            _CompactSliderRow(
                              label: 'Скругление карточек',
                              valueText: '${visual.cardRadius.round()} px',
                              value: visual.cardRadius,
                              min: 12.0,
                              max: 26.0,
                              accent: atm.primary,
                              onChanged: (v) =>
                                  store.updateVisualConfig(visual.copyWith(cardRadius: v)),
                            ),
                            _CompactToggleRow(
                              label: 'Виброотклик',
                              subtitle: 'Мягкая тактильность при нажатиях и отправке',
                              value: visual.hapticEnabled,
                              accent: atm.primary,
                              onChanged: (val) {
                                store.updateVisualConfig(visual.copyWith(hapticEnabled: val));
                                if (val) HapticFeedback.selectionClick();
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),
                      const Text(
                        'Резервные копии и данные',
                        style: TextStyle(
                          color: ColorValue.softText,
                          fontSize: 13.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _SettingsActionTile(
                        icon: Icons.download_rounded,
                        color: atm.primary,
                        title: 'Сохранить резервную копию (JSON)',
                        subtitle: 'В папку Загрузки · dnevnik_backup.json',
                        onTap: () async {
                          final path = await NativeSystemService.saveToDownloads(
                            content: store.exportJsonString(),
                            fileName: 'dnevnik_backup.json',
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          _showToast(
                            path != null
                                ? 'Бэкап сохранён в Загрузки (dnevnik_backup.json)'
                                : 'Не удалось записать файл в Загрузки',
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      _SettingsActionTile(
                        icon: Icons.hub_outlined,
                        color: atm.secondary,
                        title: 'Экспортировать для Obsidian (.md)',
                        subtitle: 'Готовый Markdown со всеми #тегами и [[темами]]',
                        onTap: () async {
                          final path = await NativeSystemService.saveToDownloads(
                            content: store.exportObsidianMarkdown(),
                            fileName: 'dnevnik_obsidian.md',
                            mimeType: 'text/markdown',
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          _showToast(
                            path != null
                                ? 'Экспортировано в Загрузки (dnevnik_obsidian.md)'
                                : 'Ошибка экспорта Markdown',
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      _SettingsActionTile(
                        icon: Icons.upload_file_rounded,
                        color: ColorValue.mint,
                        title: 'Восстановить из JSON-файла',
                        subtitle: 'Выбрать сохранённый бэкап через проводник',
                        onTap: () async {
                          final raw = await NativeSystemService.pickFile() ??
                              await NativeSystemService.readFromDownloads('dnevnik_backup.json');
                          if (raw == null || raw.trim().isEmpty) return;
                          try {
                            await store.createRollbackSnapshot();
                            store.applyJsonString(raw, persist: true);
                            if (ctx.mounted) Navigator.pop(ctx);
                            _showToast('Дневник успешно восстановлен');
                          } catch (_) {
                            _showToast('Файл не похож на корректный JSON-бэкап');
                          }
                        },
                      ),
                      if (hasRollback) ...[
                        const SizedBox(height: 8),
                        _SettingsActionTile(
                          icon: Icons.history_rounded,
                          color: ColorValue.amber,
                          title: 'Откатить последнее восстановление',
                          subtitle: 'Вернуть записи, которые были до импорта',
                          onTap: () async {
                            final ok = await store.restoreRollbackSnapshot();
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (ok) _showToast('Возвращена предыдущая версия записей');
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ==================== ИНТЕРАКТИВНАЯ КНИЖКА-ГАЙД (5 КЛИКАБЕЛЬНЫХ ГЛАВ) ====================

class InteractiveGuideBookSheet extends StatefulWidget {
  final int initialChapter;
  final bool isFirstLaunch;
  final ValueChanged<int> onJumpToTab;
  final VoidCallback onFinish;

  const InteractiveGuideBookSheet({
    super.key,
    required this.initialChapter,
    required this.isFirstLaunch,
    required this.onJumpToTab,
    required this.onFinish,
  });

  @override
  State<InteractiveGuideBookSheet> createState() => _InteractiveGuideBookSheetState();
}

class _InteractiveGuideBookSheetState extends State<InteractiveGuideBookSheet> {
  late int _chapter;
  String _previewKind = ThoughtKind.insight;
  int _selectedLinkDemo = 0;

  static const List<(IconData, String)> _chapters = [
    (Icons.explore_outlined, '1. Три экрана'),
    (Icons.palette_outlined, '2. Типы записей'),
    (Icons.hub_outlined, '3. Как работают связи'),
    (Icons.tune_rounded, '4. Граф и физика'),
    (Icons.touch_app_outlined, '5. Кнопки и фишки'),
  ];

  @override
  void initState() {
    super.initState();
    _chapter = widget.initialChapter.clamp(0, _chapters.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    final atm = DiaryStore.instance.atmosphere;

    return Container(
      height: MediaQuery.of(context).size.height * 0.86,
      decoration: BoxDecoration(
        color: ColorValue.nebula,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: cAlpha(atm.primary, 0.42)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: cAlpha(ColorValue.mist, 0.35),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 14, 10),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: cAlpha(atm.primary, 0.14),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(Icons.menu_book_rounded, color: atm.primary, size: 19),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.isFirstLaunch
                              ? 'Добро пожаловать в Дневник'
                              : 'Путеводитель по Дневнику',
                          style: const TextStyle(
                            color: ColorValue.starlight,
                            fontSize: 17.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Text(
                          'Нажимай на разделы и карточки ниже — всё интерактивно',
                          style: TextStyle(color: ColorValue.mist, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onFinish,
                    icon: const Icon(Icons.close_rounded, color: ColorValue.mist),
                  ),
                ],
              ),
            ),

            // Кликабельное оглавление книжки
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: _chapters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 7),
                itemBuilder: (_, idx) {
                  final active = _chapter == idx;
                  final (icon, title) = _chapters[idx];
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _chapter = idx);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: active ? cAlpha(atm.primary, 0.18) : ColorValue.glass,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: active ? atm.primary : cAlpha(ColorValue.border, 0.5),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icon,
                            size: 15,
                            color: active ? atm.primary : ColorValue.mist,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            title,
                            style: TextStyle(
                              color: active ? ColorValue.starlight : ColorValue.mist,
                              fontSize: 12.3,
                              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),

            // Содержимое выбранной главы
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: _buildChapterContent(atm),
              ),
            ),

            // Нижняя панель листания книжки
            Container(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
              decoration: BoxDecoration(
                color: ColorValue.deepSpace,
                border: Border(top: BorderSide(color: cAlpha(ColorValue.border, 0.45))),
              ),
              child: Row(
                children: [
                  if (_chapter > 0)
                    TextButton.icon(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => _chapter--);
                      },
                      style: TextButton.styleFrom(foregroundColor: ColorValue.softText),
                      icon: const Icon(Icons.arrow_back_rounded, size: 17),
                      label: const Text('Назад'),
                    )
                  else
                    const SizedBox(width: 80),
                  const Spacer(),
                  Row(
                    children: List.generate(_chapters.length, (i) {
                      final active = i == _chapter;
                      return Container(
                        width: active ? 18 : 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        decoration: BoxDecoration(
                          color: active ? atm.primary : cAlpha(ColorValue.mist, 0.3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const Spacer(),
                  if (_chapter < _chapters.length - 1)
                    FilledButton.icon(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => _chapter++);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: atm.primary,
                        foregroundColor: ColorValue.abyss,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                      label: const Text(
                        'Далее',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    )
                  else
                    FilledButton.icon(
                      onPressed: widget.onFinish,
                      style: FilledButton.styleFrom(
                        backgroundColor: atm.primary,
                        foregroundColor: ColorValue.abyss,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 17),
                      label: const Text(
                        'Понятно!',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChapterContent(CosmicAtmosphere atm) {
    switch (_chapter) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Как устроено приложение',
              style: TextStyle(
                color: ColorValue.starlight,
                fontSize: 16.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Чтобы ничего не нагромождалось на одном экране, дневник разделён на 3 чистых пространства. Переключаться между ними можно нижней панелью:',
              style: TextStyle(color: ColorValue.softText, fontSize: 13.5, height: 1.46),
            ),
            const SizedBox(height: 14),
            _GuideSpaceCard(
              icon: Icons.chat_bubble_outline_rounded,
              color: atm.primary,
              title: '1. Поток — твой чат с самим собой',
              body: 'Сюда ты заходишь каждый день, чтобы быстро скинуть мысль, идею, ссылку или написать вечерний «Итог дня». Работает так же легко, как избранное в мессенджере.',
              actionLabel: 'Открыть Поток →',
              onTapAction: () => widget.onJumpToTab(0),
            ),
            const SizedBox(height: 10),
            _GuideSpaceCard(
              icon: Icons.hub_outlined,
              color: atm.secondary,
              title: '2. Граф — живое созвездие мыслей',
              body: 'Каждая твоя запись превращается в звезду, а общие темы и смыслы соединяют их нитями. Издалека видны чистые созвездия, а при приближении плавно проявляются подписи.',
              actionLabel: 'Посмотреть Граф →',
              onTapAction: () => widget.onJumpToTab(1),
            ),
            const SizedBox(height: 10),
            _GuideSpaceCard(
              icon: Icons.auto_stories_outlined,
              color: ColorValue.mint,
              title: '3. Память — умный поиск и архив',
              body: 'Здесь удобно искать записи по словам и тегам, фильтровать только Идеи или Инсайты, смотреть календарь своей активности за 70 дней и перечитывать старые мысли.',
              actionLabel: 'Открыть Память →',
              onTapAction: () => widget.onJumpToTab(2),
            ),
          ],
        );

      case 1:
        final pCol = ThoughtKind.color(_previewKind, atm);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Чем отличаются типы записей?',
              style: TextStyle(
                color: ColorValue.starlight,
                fontSize: 16.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Над полем ввода есть цветные кнопки. Они задают смысл записи и цвет её звезды в Графе. Нажми на любой тип ниже, чтобы увидеть живой пример:',
              style: TextStyle(color: ColorValue.softText, fontSize: 13.4, height: 1.45),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: ThoughtKind.all.map((k) {
                final selected = _previewKind == k;
                final col = ThoughtKind.color(k, atm);
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _previewKind = k);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? cAlpha(col, 0.20) : ColorValue.glass,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: selected ? col : cAlpha(ColorValue.border, 0.5),
                      ),
                    ),
                    child: Text(
                      '${ThoughtKind.symbol(k)} ${ThoughtKind.label(k)}',
                      style: TextStyle(
                        color: selected ? ColorValue.starlight : ColorValue.softText,
                        fontSize: 13,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: ColorValue.glass,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: cAlpha(pCol, 0.55)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(ThoughtKind.icon(_previewKind), color: pCol, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        ThoughtKind.label(_previewKind),
                        style: TextStyle(
                          color: pCol,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    ThoughtKind.shortHint(_previewKind),
                    style: const TextStyle(color: ColorValue.softText, fontSize: 13.2, height: 1.4),
                  ),
                  const SizedBox(height: 11),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ColorValue.abyss,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Пример записи:',
                          style: TextStyle(color: ColorValue.mist, fontSize: 11.5),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ThoughtKind.exampleText(_previewKind),
                          style: const TextStyle(
                            color: ColorValue.starlight,
                            fontSize: 13.5,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: cAlpha(atm.primary, 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'Коротко про главную разницу:\n'
                '• Инсайт — это твоя собственная важная мысль или вывод («я понял, что…»).\n'
                '• Инфо — это полезный материал извне: ссылка, статья, цитата или репост из другого приложения.\n'
                '• Мысль — любая повседневная запись без особой категории.',
                style: TextStyle(color: ColorValue.softText, fontSize: 12.6, height: 1.48),
              ),
            ),
          ],
        );

      case 2:
        final demos = [
          (
            '◆ Темы в скобках [[...]]',
            atm.primary,
            'Главный способ из Obsidian! Напиши слово или фразу в двойных скобках — например [[Сон]] или [[Проект]].\n\nНа Графе появится крупный светящийся ромб «Сон», который притянет к себе все мысли разных дней, где упоминается [[Сон]]. Внизу над клавиатурой есть кнопка «+ [[тема]]», чтобы не искать скобки.',
          ),
          (
            '◎ Хэштеги #тег',
            atm.secondary,
            'Быстрая рубрика или полка — например #книги, #учёба, #тренировки.\n\nНа Графе тег выглядит как фиолетовое кольцо-орбита вокруг записей этой рубрики. Если колец станет слишком много, их можно скрыть одной кнопкой в настройках Графа.',
          ),
          (
            '⟷ Прямая связь вручную',
            ColorValue.amber,
            'Если две конкретные мысли связаны по смыслу, но в них нет общих тегов: нажми «⋯» на карточке записи → «Связать с мыслью» и выбери вторую запись. Между ними протянется прямая яркая нить.',
          ),
          (
            '≈ Умная связь по смыслу',
            ColorValue.mint,
            'Работает полностью автоматически! Дневник сам сравнивает ключевые слова в твоих записях за разные дни и рисует тонкую мятную линию, когда две мысли говорят об одном и том же.',
          ),
        ];

        final current = demos[_selectedLinkDemo];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Как мысли связываются между собой',
              style: TextStyle(
                color: ColorValue.starlight,
                fontSize: 16.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'В дневнике есть 4 вида связей. Выбери любой способ ниже, чтобы посмотреть, как он работает:',
              style: TextStyle(color: ColorValue.softText, fontSize: 13.4, height: 1.45),
            ),
            const SizedBox(height: 12),
            for (int i = 0; i < demos.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedLinkDemo = i);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: _selectedLinkDemo == i
                          ? cAlpha(demos[i].$2, 0.14)
                          : ColorValue.glass,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _selectedLinkDemo == i
                            ? demos[i].$2
                            : cAlpha(ColorValue.border, 0.5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                demos[i].$1,
                                style: TextStyle(
                                  color: demos[i].$2,
                                  fontSize: 14.2,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Icon(
                              _selectedLinkDemo == i
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              color: ColorValue.mist,
                              size: 19,
                            ),
                          ],
                        ),
                        if (_selectedLinkDemo == i) ...[
                          const SizedBox(height: 8),
                          Text(
                            current.$3,
                            style: const TextStyle(
                              color: ColorValue.starlight,
                              fontSize: 13.2,
                              height: 1.46,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 6),
            const Text(
              'Совет: если на карточке записи видишь плашку «3 связи» — нажми прямо на неё! Откроется понятный список, с какими мыслями и почему она соединена.',
              style: TextStyle(color: ColorValue.mist, fontSize: 12.4, height: 1.45),
            ),
          ],
        );

      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Управление Графом и настройка под себя',
              style: TextStyle(
                color: ColorValue.starlight,
                fontSize: 16.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            const _GuideBulletRow(
              icon: Icons.zoom_in_rounded,
              title: 'Подписи появляются при приближении',
              body: 'Чтобы текст никогда не превращался в кашу и не закрывал точки, на общем плане видны только чистые звёзды. Разведи два пальца (приблизь участок графа) — и названия плавно проявятся сами!',
            ),
            const _GuideBulletRow(
              icon: Icons.pan_tool_alt_outlined,
              title: 'Живая физика под пальцем',
              body: 'Потяни любую звезду одним пальцем — вся цепочка связанных с ней мыслей мягко потянется следом. Нажми на звезду, чтобы прочитать запись и закрепить её на месте.',
            ),
            const _GuideBulletRow(
              icon: Icons.tune_rounded,
              title: 'Кнопка «Настроить» в Графе (как в Obsidian)',
              body: 'Открывает полупрозрачную панель прямо поверх живого графа: можно двигать ползунки силы отталкивания точек, длины и натяжения связей, тяги к центру, размера точек и порога появления текста.',
            ),
            const _GuideBulletRow(
              icon: Icons.play_arrow_rounded,
              title: 'Кнопка «Эволюция»',
              body: 'Запускает красивую анимацию во времени: твои мысли и связи зажигаются одна за другой от самой первой записи до сегодняшнего дня.',
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonalIcon(
                onPressed: () => widget.onJumpToTab(1),
                icon: const Icon(Icons.hub_outlined, size: 17),
                label: const Text('Перейти в Граф и покрутить настройки'),
              ),
            ),
          ],
        );

      default:
        return const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Шпаргалка по кнопкам и полезным фишкам',
              style: TextStyle(
                color: ColorValue.starlight,
                fontSize: 16.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 10),
            _GuideBulletRow(
              icon: Icons.share_outlined,
              title: 'Отправка из других приложений («Поделиться»)',
              body: 'Читаешь статью в браузере или пост в Telegram? Нажми системную кнопку Android «Поделиться» → выбери «Дневник». Текст или ссылка сразу откроются в поле ввода с типом «Инфо».',
            ),
            _GuideBulletRow(
              icon: Icons.calendar_month_outlined,
              title: 'Переключение дней в Потоке',
              body: 'Нажми на заголовок «Сегодня ▾» сверху, чтобы развернуть быструю ленту за 14 дней с цветными точками записей, либо на иконку календаря для выбора любой даты.',
            ),
            _GuideBulletRow(
              icon: Icons.star_border_rounded,
              title: 'Избранное («★ Отметить важным»)',
              body: 'Нажми «⋯» у любой записи → «Отметить важным». Такие мысли получают золотую звезду, крупнее светятся в Графе и собираются в фильтре «★ Важное» на вкладке Память.',
            ),
            _GuideBulletRow(
              icon: Icons.security_rounded,
              title: 'Бэкапы и экспорт в настольный Obsidian',
              body: 'В настройках (шестерёнка в Потоке) можно сохранить резервную копию всего дневника в папку Загрузки или выгрузить готовый Markdown-файл (.md) со всеми #тегами и [[связями]].',
            ),
          ],
        );
    }
  }
}

class _GuideSpaceCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final String actionLabel;
  final VoidCallback onTapAction;

  const _GuideSpaceCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onTapAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ColorValue.glass,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cAlpha(color, 0.38)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: ColorValue.starlight,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(color: ColorValue.softText, fontSize: 13, height: 1.44),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: onTapAction,
            child: Text(
              actionLabel,
              style: TextStyle(
                color: color,
                fontSize: 12.6,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideBulletRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _GuideBulletRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final atm = DiaryStore.instance.atmosphere;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: ColorValue.glass,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cAlpha(ColorValue.border, 0.5)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: cAlpha(atm.primary, 0.13),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: atm.primary, size: 18),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: ColorValue.starlight,
                      fontSize: 13.8,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: const TextStyle(
                      color: ColorValue.softText,
                      fontSize: 12.8,
                      height: 1.44,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: ColorValue.glass,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: cAlpha(ColorValue.border, 0.5)),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: cAlpha(color, 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: ColorValue.starlight,
                      fontSize: 13.8,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(color: ColorValue.mist, fontSize: 11.8),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingSpaceDock extends StatelessWidget {
  final int currentIndex;
  final CosmicAtmosphere atmosphere;
  final ValueChanged<int> onChanged;

  const _FloatingSpaceDock({
    required this.currentIndex,
    required this.atmosphere,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.chat_bubble_outline_rounded, 'Поток'),
      (Icons.hub_outlined, 'Граф'),
      (Icons.auto_stories_outlined, 'Память'),
    ];

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: cAlpha(ColorValue.nebula, 0.94),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: cAlpha(ColorValue.border, 0.72)),
        boxShadow: [
          BoxShadow(
            color: cAlpha(Colors.black, 0.48),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(items.length, (i) {
          final active = currentIndex == i;
          final (icon, label) = items[i];
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 210),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(
                horizontal: active ? 18 : 14,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: active ? cAlpha(atmosphere.primary, 0.16) : Colors.transparent,
                borderRadius: BorderRadius.circular(21),
                border: Border.all(
                  color: active ? cAlpha(atmosphere.primary, 0.48) : Colors.transparent,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: active ? atmosphere.primary : ColorValue.mist,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    label,
                    style: TextStyle(
                      color: active ? ColorValue.starlight : ColorValue.mist,
                      fontSize: 13.2,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _CompactToggleRow extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool value;
  final Color accent;
  final ValueChanged<bool> onChanged;

  const _CompactToggleRow({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.accent,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: ColorValue.starlight, fontSize: 12.6),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: ColorValue.mist, fontSize: 11.2),
              ),
            ],
          ),
        ),
        Switch.adaptive(
          value: value,
          activeColor: accent,
          activeTrackColor: cAlpha(accent, 0.35),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _AmbientNebulaPainter extends CustomPainter {
  final Color primary;
  final Color secondary;
  final double glowIntensity;

  const _AmbientNebulaPainter({
    required this.primary,
    required this.secondary,
    this.glowIntensity = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (glowIntensity <= 0.02) return;
    final topAlpha = (0.08 * glowIntensity).clamp(0.0, 0.22);
    final bottomAlpha = (0.07 * glowIntensity).clamp(0.0, 0.20);

    final topGlow = Paint()
      ..shader = RadialGradient(
        colors: [cAlpha(primary, topAlpha), Colors.transparent],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.85, size.height * 0.08),
          radius: size.width * 0.72,
        ),
      );
    canvas.drawRect(Offset.zero & size, topGlow);

    final bottomGlow = Paint()
      ..shader = RadialGradient(
        colors: [cAlpha(secondary, bottomAlpha), Colors.transparent],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.12, size.height * 0.82),
          radius: size.width * 0.78,
        ),
      );
    canvas.drawRect(Offset.zero & size, bottomGlow);
  }

  @override
  bool shouldRepaint(covariant _AmbientNebulaPainter oldDelegate) {
    return oldDelegate.primary != primary ||
        oldDelegate.secondary != secondary ||
        oldDelegate.glowIntensity != glowIntensity;
  }
}

// ==================== ПРОСТРАНСТВО 1: ПОТОК (ЧАТ С СОБОЙ + ИТОГ ДНЯ) ====================

class _TypingSpark {
  double x; // 0..1 normalized across composer width
  double y; // px relative to bottom of composer spark layer
  double vx;
  double vy;
  double life; // 1.0 -> 0.0
  double size;
  final Color color;

  _TypingSpark({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
  }) : life = 1.0;
}

class _TypingSparksPainter extends CustomPainter {
  final List<_TypingSpark> sparks;
  final double glowIntensity;

  _TypingSparksPainter({required this.sparks, required this.glowIntensity});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..style = PaintingStyle.fill;
    for (final s in sparks) {
      if (s.life <= 0) continue;
      final px = s.x * size.width;
      final py = size.height - s.y;
      final a = (s.life * s.life).clamp(0.0, 1.0);
      if (glowIntensity > 0.1) {
        p.color = cAlpha(s.color, a * 0.35 * glowIntensity.clamp(0.0, 1.4));
        canvas.drawCircle(Offset(px, py), s.size * 2.4, p);
      }
      p.color = cAlpha(Color.lerp(s.color, ColorValue.starlight, 0.4)!, a);
      canvas.drawCircle(Offset(px, py), s.size * (0.45 + 0.55 * s.life), p);
    }
  }

  @override
  bool shouldRepaint(covariant _TypingSparksPainter oldDelegate) => true;
}

class _AnimatedWaveBorderPainter extends CustomPainter {
  final double phase;
  final double radius;
  final Color color;
  final double strength;

  _AnimatedWaveBorderPainter({
    required this.phase,
    required this.radius,
    required this.color,
    required this.strength,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (strength <= 0.01) return;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(0.8), Radius.circular(radius));
    final shader = SweepGradient(
      center: Alignment.center,
      startAngle: 0,
      endAngle: math.pi * 2,
      transform: GradientRotation(phase * math.pi * 2),
      colors: [
        cAlpha(color, 0.0),
        cAlpha(color, 0.85 * strength),
        cAlpha(ColorValue.starlight, 0.65 * strength),
        cAlpha(color, 0.0),
      ],
      stops: const [0.0, 0.18, 0.28, 0.45],
    ).createShader(rect);

    final paint = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9;
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _AnimatedWaveBorderPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.strength != strength ||
        oldDelegate.color != color;
  }
}

class StreamDayView extends StatefulWidget {
  final String selectedDate;
  final String? pendingSharedDraft;
  final VoidCallback onConsumedSharedDraft;
  final ValueChanged<String> onDateChanged;
  final ValueChanged<String> onOpenInGraph;
  final void Function(InlineTokenType type, String value) onOpenTokenSheet;
  final ValueChanged<ThoughtEntry> onShowConnectionsBreakdown;
  final ValueChanged<ThoughtEntry> onShowLinkSheet;
  final VoidCallback onOpenSettings;
  final ValueChanged<String> onToast;

  const StreamDayView({
    super.key,
    required this.selectedDate,
    required this.pendingSharedDraft,
    required this.onConsumedSharedDraft,
    required this.onDateChanged,
    required this.onOpenInGraph,
    required this.onOpenTokenSheet,
    required this.onShowConnectionsBreakdown,
    required this.onShowLinkSheet,
    required this.onOpenSettings,
    required this.onToast,
  });

  @override
  State<StreamDayView> createState() => _StreamDayViewState();
}

class _StreamDayViewState extends State<StreamDayView>
    with SingleTickerProviderStateMixin {
  final TextEditingController _inputCtrl = TextEditingController();
  final FocusNode _inputFocus = FocusNode();
  final ScrollController _scrollCtrl = ScrollController();
  final math.Random _rng = math.Random();

  late final Ticker _fxTicker;
  Duration _lastFxTick = Duration.zero;
  final List<_TypingSpark> _sparks = [];
  double _pulseValue = 0.0;
  double _wavePhase = 0.0;
  double _sendBounce = 0.0;
  int _lastTextLen = 0;

  String _selectedKind = ThoughtKind.thought;
  bool _orbitalStripOpen = false;
  String? _editingEntryId;
  final Set<String> _freshEntryIds = {};

  @override
  void initState() {
    super.initState();
    _inputCtrl.addListener(_onTextChanged);
    _inputFocus.addListener(_onFocusChanged);
    _fxTicker = createTicker(_onFxTick);
    _consumeSharedIfNeeded();
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  void _ensureFxRunning() {
    if (!_fxTicker.isActive) {
      _lastFxTick = Duration.zero;
      _fxTicker.start();
    }
  }

  void _onFxTick(Duration elapsed) {
    final dt = _lastFxTick == Duration.zero
        ? 0.016
        : ((elapsed - _lastFxTick).inMicroseconds / 1000000.0).clamp(0.004, 0.05);
    _lastFxTick = elapsed;

    final speed = DiaryStore.instance.visualConfig.animationSpeed;
    bool active = false;

    if (_pulseValue > 0.002) {
      _pulseValue = math.max(0.0, _pulseValue - dt * 2.4 * speed);
      active = true;
    }
    if (_sendBounce > 0.002) {
      _sendBounce = math.max(0.0, _sendBounce - dt * 3.8 * speed);
      active = true;
    }
    if (DiaryStore.instance.visualConfig.inputAnimation == 'wave' &&
        (_inputFocus.hasFocus || _pulseValue > 0.02)) {
      _wavePhase = (_wavePhase + dt * 0.55 * speed) % 1.0;
      active = true;
    }
    if (_sparks.isNotEmpty) {
      for (final s in _sparks) {
        s.x += s.vx * dt * speed;
        s.y += s.vy * dt * speed;
        s.vy -= 55.0 * dt * speed;
        s.life -= dt * 1.45 * speed;
      }
      _sparks.removeWhere((s) => s.life <= 0);
      if (_sparks.isNotEmpty) active = true;
    }

    if (mounted) {
      setState(() {});
    }
    if (!active && _fxTicker.isActive) {
      _fxTicker.stop();
    }
  }

  void _spawnTypingSparks({required int count, bool fromSendOrb = false}) {
    final store = DiaryStore.instance;
    final col = ThoughtKind.color(_selectedKind, store.atmosphere);
    for (int i = 0; i < count; i++) {
      final startX = fromSendOrb ? (0.86 + _rng.nextDouble() * 0.09) : (0.14 + _rng.nextDouble() * 0.66);
      final startY = fromSendOrb ? 26.0 : (14.0 + _rng.nextDouble() * 14.0);
      _sparks.add(
        _TypingSpark(
          x: startX,
          y: startY,
          vx: (_rng.nextDouble() - 0.5) * (fromSendOrb ? 0.55 : 0.24),
          vy: fromSendOrb ? (55.0 + _rng.nextDouble() * 68.0) : (26.0 + _rng.nextDouble() * 38.0),
          size: fromSendOrb ? (2.2 + _rng.nextDouble() * 2.2) : (1.5 + _rng.nextDouble() * 1.6),
          color: col,
        ),
      );
    }
    if (_sparks.length > 48) {
      _sparks.removeRange(0, _sparks.length - 48);
    }
  }

  @override
  void didUpdateWidget(covariant StreamDayView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _consumeSharedIfNeeded();
  }

  void _consumeSharedIfNeeded() {
    if (widget.pendingSharedDraft != null && widget.pendingSharedDraft!.isNotEmpty) {
      final draft = widget.pendingSharedDraft!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _inputCtrl.text = draft;
        _inputCtrl.selection = TextSelection.collapsed(offset: draft.length);
        setState(() => _selectedKind = ThoughtKind.info);
        widget.onConsumedSharedDraft();
        _inputFocus.requestFocus();
      });
    }
  }

  void _onTextChanged() {
    final curLen = _inputCtrl.text.length;
    final grew = curLen > _lastTextLen;
    _lastTextLen = curLen;

    final anim = DiaryStore.instance.visualConfig.inputAnimation;
    if (grew && anim != 'minimal') {
      _pulseValue = 1.0;
      if (anim == 'sparks') {
        _spawnTypingSparks(count: 3);
      }
      _ensureFxRunning();
    } else if (anim == 'wave' && _inputFocus.hasFocus) {
      _ensureFxRunning();
    }

    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _fxTicker.dispose();
    _inputCtrl.removeListener(_onTextChanged);
    _inputFocus.removeListener(_onFocusChanged);
    _inputCtrl.dispose();
    _inputFocus.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _submitMessage() {
    final raw = _inputCtrl.text.trim();
    if (raw.isEmpty) return;

    final store = DiaryStore.instance;
    final anim = store.visualConfig.inputAnimation;
    store.triggerHaptic(true);

    if (anim != 'minimal') {
      _pulseValue = 1.0;
      _sendBounce = 1.0;
      if (anim == 'sparks' || anim == 'pulse') {
        _spawnTypingSparks(count: anim == 'sparks' ? 12 : 6, fromSendOrb: true);
      }
      _ensureFxRunning();
    }

    if (_editingEntryId != null) {
      store.updateEntry(
        _editingEntryId!,
        text: raw,
        kind: _selectedKind,
      );
      setState(() {
        _editingEntryId = null;
        _selectedKind = ThoughtKind.thought;
      });
      _inputCtrl.clear();
      _lastTextLen = 0;
      widget.onToast('Запись обновлена');
      return;
    }

    final created = store.addEntry(
      text: raw,
      date: widget.selectedDate,
      kind: _selectedKind,
    );
    _freshEntryIds.add(created.id);

    _inputCtrl.clear();
    _lastTextLen = 0;
    if (_selectedKind == ThoughtKind.summary) {
      setState(() => _selectedKind = ThoughtKind.thought);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 140,
          duration: store.visualConfig.scaledDuration(260),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _startEditing(ThoughtEntry entry) {
    HapticFeedback.selectionClick();
    setState(() {
      _editingEntryId = entry.id;
      _selectedKind = entry.kind;
    });
    _inputCtrl.text = entry.text;
    _inputCtrl.selection = TextSelection.collapsed(offset: entry.text.length);
    _inputFocus.requestFocus();
  }

  void _insertSyntaxHelper(String token) {
    HapticFeedback.selectionClick();
    final text = _inputCtrl.text;
    final sel = _inputCtrl.selection;
    final pos = sel.isValid ? sel.start : text.length;
    final prefix = (pos > 0 && text[pos - 1] != ' ' && text[pos - 1] != '\n') ? ' ' : '';

    if (token == '[[]]') {
      final ins = '$prefix[[]]';
      final updated = text.replaceRange(pos, sel.isValid ? sel.end : pos, ins);
      final cursorOffset = pos + ins.length - 2;
      _inputCtrl.value = TextEditingValue(
        text: updated,
        selection: TextSelection.collapsed(offset: cursorOffset),
      );
    } else {
      final ins = '$prefix#';
      final updated = text.replaceRange(pos, sel.isValid ? sel.end : pos, ins);
      _inputCtrl.value = TextEditingValue(
        text: updated,
        selection: TextSelection.collapsed(offset: pos + ins.length),
      );
    }
    _inputFocus.requestFocus();
  }

  ({String mode, String query, int replaceStart, int replaceEnd})? _detectAutocomplete() {
    final text = _inputCtrl.text;
    final sel = _inputCtrl.selection;
    if (!sel.isValid || !sel.isCollapsed) return null;
    final cursor = sel.start;
    if (cursor <= 0 || cursor > text.length) return null;
    final before = text.substring(0, cursor);

    final wikiIdx = before.lastIndexOf('[[');
    if (wikiIdx != -1) {
      final afterOpen = before.substring(wikiIdx + 2);
      if (!afterOpen.contains(']]') && !afterOpen.contains('\n') && afterOpen.length <= 32) {
        int end = cursor;
        if (cursor + 2 <= text.length && text.substring(cursor, cursor + 2) == ']]') {
          end = cursor + 2;
        }
        return (mode: 'wiki', query: afterOpen.toLowerCase(), replaceStart: wikiIdx, replaceEnd: end);
      }
    }

    final hashMatch = RegExp(r'(?:^|\s)#([a-zA-Zа-яА-ЯёЁ0-9_]{0,24})$').firstMatch(before);
    if (hashMatch != null) {
      final q = (hashMatch.group(1) ?? '').toLowerCase();
      final hashPos = before.lastIndexOf('#');
      return (mode: 'tag', query: q, replaceStart: hashPos, replaceEnd: cursor);
    }
    return null;
  }

  void _applyAutocompleteSuggestion(
    ({String mode, String query, int replaceStart, int replaceEnd}) ctx,
    String value,
  ) {
    HapticFeedback.selectionClick();
    final replacement = ctx.mode == 'wiki' ? '[[$value]] ' : '#$value ';
    final text = _inputCtrl.text;
    final updated = text.replaceRange(ctx.replaceStart, ctx.replaceEnd, replacement);
    _inputCtrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: ctx.replaceStart + replacement.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = DiaryStore.instance;
    final atm = store.atmosphere;
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 90;

    final dayAll = store.entries.where((e) => e.date == widget.selectedDate).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final daySummaries = dayAll.where((e) => e.kind == ThoughtKind.summary).toList();
    final dayMoments = dayAll.where((e) => e.kind != ThoughtKind.summary).toList();

    final autoCtx = _detectAutocomplete();
    List<String> suggestions = const [];
    if (autoCtx != null) {
      if (autoCtx.mode == 'tag') {
        suggestions = store
            .allKnownTags()
            .where((t) => autoCtx.query.isEmpty || t.contains(autoCtx.query))
            .take(8)
            .toList();
      } else {
        suggestions = store
            .allKnownWikiTopics()
            .where((w) => autoCtx.query.isEmpty || w.toLowerCase().contains(autoCtx.query))
            .take(8)
            .toList();
      }
    }

    final activeKindColor = ThoughtKind.color(_selectedKind, atm);
    final visual = store.visualConfig;
    final showOrbital = _orbitalStripOpen && !keyboardOpen;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          // 1. Чистая шапка без лишних кнопок гайда
          Padding(
            padding: EdgeInsets.fromLTRB(18, keyboardOpen ? 6 : 10, 12, keyboardOpen ? 4 : 6),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      store.triggerHaptic();
                      setState(() => _orbitalStripOpen = !_orbitalStripOpen);
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                DateHelper.humanDateTitle(widget.selectedDate),
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: ColorValue.starlight,
                                  fontSize: 23,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              showOrbital
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              color: ColorValue.mist,
                              size: 21,
                            ),
                          ],
                        ),
                        if (!keyboardOpen)
                          Text(
                            DateHelper.humanDateSubtitle(widget.selectedDate),
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: ColorValue.mist,
                              fontSize: 12.4,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (widget.selectedDate != DateHelper.todayIso())
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: TextButton(
                      onPressed: () => widget.onDateChanged(DateHelper.todayIso()),
                      style: TextButton.styleFrom(
                        foregroundColor: atm.primary,
                        backgroundColor: cAlpha(atm.primary, 0.12),
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Сегодня', style: TextStyle(fontSize: 12.3)),
                    ),
                  ),
                IconButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateHelper.parseIso(widget.selectedDate),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      widget.onDateChanged(DateHelper.toIso(picked));
                    }
                  },
                  tooltip: 'Выбрать дату в календаре',
                  icon: const Icon(Icons.calendar_month_outlined, color: ColorValue.softText, size: 20),
                ),
                IconButton(
                  onPressed: widget.onOpenSettings,
                  tooltip: 'Настройки',
                  icon: const Icon(Icons.settings_outlined, color: ColorValue.softText, size: 20),
                ),
              ],
            ),
          ),

          // Лента за 14 дней (сворачивается автоматически при открытии клавиатуры)
          AnimatedCrossFade(
            duration: visual.scaledDuration(190),
            crossFadeState: showOrbital ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: _OrbitalDaysStrip(
              selectedDate: widget.selectedDate,
              atmosphere: atm,
              onSelectDate: widget.onDateChanged,
            ),
          ),

          // 2. Лента записей выбранного дня (обёрнута в ClipRect — текст никогда не наедет на клавиатуру)
          Expanded(
            child: ClipRect(
              child: dayAll.isEmpty
                  ? _EmptyDayInvitation(
                      isToday: widget.selectedDate == DateHelper.todayIso(),
                      atmosphere: atm,
                      onQuickSummary: () {
                        setState(() => _selectedKind = ThoughtKind.summary);
                        _inputFocus.requestFocus();
                      },
                    )
                  : ListView(
                      controller: _scrollCtrl,
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                      children: [
                        for (final summary in daySummaries)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _DaySummaryCapsule(
                              entry: summary,
                              atmosphere: atm,
                              connectionCount: store.connectionScore(summary),
                              onTapToken: widget.onOpenTokenSheet,
                              onTapConnections: () => widget.onShowConnectionsBreakdown(summary),
                              onAction: () => _showEntryActionsSheet(context, summary),
                            ),
                          ),
                        if (daySummaries.isEmpty && !keyboardOpen)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  store.triggerHaptic();
                                  setState(() => _selectedKind = ThoughtKind.summary);
                                  _inputFocus.requestFocus();
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: cAlpha(ThoughtKind.color(ThoughtKind.summary, atm), 0.08),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: cAlpha(ThoughtKind.color(ThoughtKind.summary, atm), 0.28),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.nights_stay_outlined,
                                        size: 14,
                                        color: ThoughtKind.color(ThoughtKind.summary, atm),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Подвести общий итог дня',
                                        style: TextStyle(
                                          color: ThoughtKind.color(ThoughtKind.summary, atm),
                                          fontSize: 12.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        for (int i = 0; i < dayMoments.length; i++)
                          _AnimatedEntryEntrance(
                            key: ValueKey('anim_${dayMoments[i].id}'),
                            animate: _freshEntryIds.contains(dayMoments[i].id) &&
                                visual.inputAnimation != 'minimal',
                            duration: visual.scaledDuration(320),
                            child: _MomentTimelineBubble(
                              entry: dayMoments[i],
                              isLast: i == dayMoments.length - 1,
                              atmosphere: atm,
                              connectionCount: store.connectionScore(dayMoments[i]),
                              onTapToken: widget.onOpenTokenSheet,
                              onTapConnections: () =>
                                  widget.onShowConnectionsBreakdown(dayMoments[i]),
                              onLongPressOrMenu: () =>
                                  _showEntryActionsSheet(context, dayMoments[i]),
                            ),
                          ),
                      ],
                    ),
            ),
          ),

          // 3. Непрозрачная нижняя панель ввода + настраиваемые анимации набора
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: EdgeInsets.fromLTRB(
                  12,
                  8,
                  12,
                  keyboardOpen ? 10 : (MediaQuery.of(context).padding.bottom + 76),
                ),
                decoration: BoxDecoration(
                  color: visual.abyssBg,
                  border: Border(
                    top: BorderSide(
                      color: cAlpha(
                        _pulseValue > 0.05 ? activeKindColor : ColorValue.border,
                        _pulseValue > 0.05 ? (0.35 + 0.35 * _pulseValue) : 0.35,
                      ),
                    ),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_editingEntryId != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: cAlpha(atm.primary, 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 15, color: atm.primary),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Редактирование записи',
                                style: TextStyle(color: ColorValue.starlight, fontSize: 12.5),
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _editingEntryId = null;
                                  _selectedKind = ThoughtKind.thought;
                                });
                                _inputCtrl.clear();
                                _lastTextLen = 0;
                              },
                              child: const Icon(Icons.close_rounded, size: 17, color: ColorValue.mist),
                            ),
                          ],
                        ),
                      ),

                    // Автодополнение при наборе # или [[
                    if (autoCtx != null)
                      Container(
                        height: 34,
                        margin: const EdgeInsets.only(bottom: 7),
                        child: suggestions.isEmpty
                            ? Align(
                                alignment: Alignment.centerLeft,
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Text(
                                    autoCtx.mode == 'wiki'
                                        ? '◆ Напиши название темы внутри [[...]] — создастся новый центр связей'
                                        : '◎ Напиши слово после # — создастся тег-рубрика',
                                    style: TextStyle(
                                      color: autoCtx.mode == 'wiki' ? atm.primary : atm.secondary,
                                      fontSize: 11.8,
                                    ),
                                  ),
                                ),
                              )
                            : ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: suggestions.length,
                                separatorBuilder: (_, __) => const SizedBox(width: 6),
                                itemBuilder: (_, idx) {
                                  final val = suggestions[idx];
                                  final isWiki = autoCtx.mode == 'wiki';
                                  final col = isWiki ? atm.primary : atm.secondary;
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => _applyAutocompleteSuggestion(autoCtx, val),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: cAlpha(col, 0.15),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: cAlpha(col, 0.45)),
                                      ),
                                      child: Text(
                                        isWiki ? '◆ $val' : '#$val',
                                        style: TextStyle(
                                          color: col,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),

                    // Полная читаемая подсказка текущего типа записи (без обрезки «...», можно листать)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: AnimatedSwitcher(
                          duration: visual.scaledDuration(180),
                          child: Row(
                            key: ValueKey('hint_$_selectedKind'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(color: activeKindColor, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                '${ThoughtKind.label(_selectedKind)} — ${ThoughtKind.shortHint(_selectedKind)}',
                                maxLines: 1,
                                softWrap: false,
                                style: const TextStyle(color: ColorValue.softText, fontSize: 11.9),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Кнопки быстрой вставки связей и выбора типа записи
                    SizedBox(
                      height: 30,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _SyntaxQuickButton(
                            label: '+ [[тема]]',
                            color: atm.primary,
                            onTap: () => _insertSyntaxHelper('[[]]'),
                          ),
                          const SizedBox(width: 6),
                          _SyntaxQuickButton(
                            label: '+ #тег',
                            color: atm.secondary,
                            onTap: () => _insertSyntaxHelper('#'),
                          ),
                          const SizedBox(width: 10),
                          for (final k in ThoughtKind.all)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: GestureDetector(
                                onTap: () {
                                  store.triggerHaptic();
                                  setState(() => _selectedKind = k);
                                  if (visual.inputAnimation != 'minimal') {
                                    _pulseValue = 0.7;
                                    _ensureFxRunning();
                                  }
                                },
                                child: AnimatedContainer(
                                  duration: visual.scaledDuration(160),
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: _selectedKind == k
                                        ? cAlpha(ThoughtKind.color(k, atm), 0.18)
                                        : cAlpha(visual.glassBg, 0.8),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _selectedKind == k
                                          ? cAlpha(ThoughtKind.color(k, atm), 0.7)
                                          : cAlpha(ColorValue.border, 0.42),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        ThoughtKind.symbol(k),
                                        style: TextStyle(
                                          color: ThoughtKind.color(k, atm),
                                          fontSize: 11,
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        ThoughtKind.label(k),
                                        style: TextStyle(
                                          color: _selectedKind == k
                                              ? ColorValue.starlight
                                              : ColorValue.mist,
                                          fontSize: 12,
                                          fontWeight: _selectedKind == k
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Поле ввода с живой настраиваемой подсветкой + кнопка отправки
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: CustomPaint(
                            foregroundPainter: visual.inputAnimation == 'wave' &&
                                    (_inputFocus.hasFocus || _pulseValue > 0.02)
                                ? _AnimatedWaveBorderPainter(
                                    phase: _wavePhase,
                                    radius: 22,
                                    color: activeKindColor,
                                    strength: (0.45 + 0.55 * _pulseValue) *
                                        visual.glowIntensity.clamp(0.3, 1.4),
                                  )
                                : null,
                            child: Container(
                              decoration: BoxDecoration(
                                color: visual.glassBg,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: cAlpha(
                                    activeKindColor,
                                    visual.inputAnimation == 'pulse'
                                        ? (0.28 + 0.55 * _pulseValue)
                                        : (_inputFocus.hasFocus ? 0.55 : 0.28),
                                  ),
                                  width: visual.inputAnimation == 'pulse'
                                      ? (1.0 + 0.8 * _pulseValue)
                                      : 1.0,
                                ),
                                boxShadow: visual.inputAnimation == 'pulse' &&
                                        _pulseValue > 0.03 &&
                                        visual.glowIntensity > 0.05
                                    ? [
                                        BoxShadow(
                                          color: cAlpha(
                                            activeKindColor,
                                            0.32 *
                                                _pulseValue *
                                                visual.glowIntensity.clamp(0.0, 1.5),
                                          ),
                                          blurRadius: 12 + 12 * _pulseValue,
                                          spreadRadius: 1.2 * _pulseValue,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: TextField(
                                controller: _inputCtrl,
                                focusNode: _inputFocus,
                                minLines: 1,
                                maxLines: 5,
                                textCapitalization: TextCapitalization.sentences,
                                style: TextStyle(
                                  color: ColorValue.starlight,
                                  fontSize: 14.8 * visual.textScale,
                                  height: 1.42,
                                ),
                                decoration: InputDecoration(
                                  hintText: _selectedKind == ThoughtKind.summary
                                      ? 'Подведи спокойный итог дня…'
                                      : (_selectedKind == ThoughtKind.info
                                          ? 'Вставь ссылку, цитату или заметку…'
                                          : 'Напиши мысль (можно с #тегом или [[темой]])…'),
                                  hintStyle: const TextStyle(
                                    color: ColorValue.mist,
                                    fontSize: 13.8,
                                  ),
                                  contentPadding: const EdgeInsets.fromLTRB(16, 11, 14, 11),
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Transform.scale(
                          scale: 1.0 +
                              (visual.inputAnimation == 'minimal'
                                  ? 0.0
                                  : (0.06 * _pulseValue + 0.12 * _sendBounce)),
                          child: GestureDetector(
                            onTap: _inputCtrl.text.trim().isEmpty ? null : _submitMessage,
                            child: AnimatedContainer(
                              duration: visual.scaledDuration(180),
                              width: 45,
                              height: 45,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _inputCtrl.text.trim().isEmpty
                                    ? visual.glassBg
                                    : activeKindColor,
                                border: Border.all(
                                  color: _inputCtrl.text.trim().isEmpty
                                      ? cAlpha(ColorValue.border, 0.5)
                                      : Colors.transparent,
                                ),
                                boxShadow: _inputCtrl.text.trim().isEmpty ||
                                        visual.glowIntensity <= 0.05
                                    ? null
                                    : [
                                        BoxShadow(
                                          color: cAlpha(
                                            activeKindColor,
                                            (0.42 + 0.25 * _pulseValue) *
                                                visual.glowIntensity.clamp(0.0, 1.5),
                                          ),
                                          blurRadius: 14 + 8 * _sendBounce,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                              ),
                              child: Icon(
                                _editingEntryId != null
                                    ? Icons.check_rounded
                                    : Icons.arrow_upward_rounded,
                                size: 21,
                                color: _inputCtrl.text.trim().isEmpty
                                    ? ColorValue.dim
                                    : visual.abyssBg,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Слой звёздных искр поверх панели ввода (не перехватывает касания)
              if (_sparks.isNotEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  top: -90,
                  bottom: 0,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _TypingSparksPainter(
                        sparks: _sparks,
                        glowIntensity: visual.glowIntensity,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showEntryActionsSheet(BuildContext context, ThoughtEntry entry) {
    HapticFeedback.selectionClick();
    final store = DiaryStore.instance;
    final atm = store.atmosphere;
    final connectionsCount = store.connectionScore(entry);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: ColorValue.nebula,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: cAlpha(ColorValue.border, 0.7)),
          ),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: cAlpha(ColorValue.mist, 0.35),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  entry.text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: ColorValue.softText, fontSize: 13.5),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _QuickActionChip(
                      icon: Icons.hub_outlined,
                      label: 'Показать на Графе',
                      color: atm.primary,
                      onTap: () {
                        Navigator.pop(ctx);
                        widget.onOpenInGraph('entry:${entry.id}');
                      },
                    ),
                    _QuickActionChip(
                      icon: Icons.account_tree_outlined,
                      label: 'Связи записи ($connectionsCount)',
                      color: ColorValue.mint,
                      onTap: () {
                        Navigator.pop(ctx);
                        widget.onShowConnectionsBreakdown(entry);
                      },
                    ),
                    _QuickActionChip(
                      icon: Icons.add_link_rounded,
                      label: 'Связать с другой мыслью',
                      color: atm.secondary,
                      onTap: () {
                        Navigator.pop(ctx);
                        widget.onShowLinkSheet(entry);
                      },
                    ),
                    _QuickActionChip(
                      icon: entry.isPinned ? Icons.star_rounded : Icons.star_border_rounded,
                      label: entry.isPinned ? 'Убрать из важного' : 'Отметить важным ★',
                      color: ColorValue.amber,
                      onTap: () {
                        store.updateEntry(entry.id, isPinned: !entry.isPinned);
                        Navigator.pop(ctx);
                      },
                    ),
                    _QuickActionChip(
                      icon: Icons.edit_outlined,
                      label: 'Изменить текст',
                      color: ColorValue.softText,
                      onTap: () {
                        Navigator.pop(ctx);
                        _startEditing(entry);
                      },
                    ),
                    _QuickActionChip(
                      icon: Icons.copy_rounded,
                      label: 'Копировать',
                      color: ColorValue.softText,
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: entry.text));
                        Navigator.pop(ctx);
                        widget.onToast('Скопировано в буфер');
                      },
                    ),
                    _QuickActionChip(
                      icon: Icons.delete_outline_rounded,
                      label: 'Удалить',
                      color: ColorValue.rose,
                      onTap: () {
                        store.deleteEntry(entry.id);
                        Navigator.pop(ctx);
                        widget.onToast('Запись удалена');
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SyntaxQuickButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _SyntaxQuickButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: cAlpha(color, 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: cAlpha(color, 0.38)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 11.8,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(13),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: ColorValue.glass,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: cAlpha(color, 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(color: color, fontSize: 12.8, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrbitalDaysStrip extends StatelessWidget {
  final String selectedDate;
  final CosmicAtmosphere atmosphere;
  final ValueChanged<String> onSelectDate;

  const _OrbitalDaysStrip({
    required this.selectedDate,
    required this.atmosphere,
    required this.onSelectDate,
  });

  @override
  Widget build(BuildContext context) {
    final store = DiaryStore.instance;
    final today = DateTime.now();
    final days = List.generate(14, (i) => today.subtract(Duration(days: 13 - i)));

    return Container(
      height: 68,
      margin: const EdgeInsets.only(bottom: 6),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: days.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, idx) {
          final dt = days[idx];
          final iso = DateHelper.toIso(dt);
          final isSelected = iso == selectedDate;
          final dayEntries = store.entries.where((e) => e.date == iso).toList();

          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onSelectDate(iso);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 48,
              padding: const EdgeInsets.symmetric(vertical: 7),
              decoration: BoxDecoration(
                color: isSelected ? cAlpha(atmosphere.primary, 0.16) : ColorValue.glass,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? atmosphere.primary : cAlpha(ColorValue.border, 0.45),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateHelper.weekdaysShort[dt.weekday - 1],
                    style: TextStyle(
                      color: isSelected ? atmosphere.primary : ColorValue.mist,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${dt.day}',
                    style: TextStyle(
                      color: ColorValue.starlight,
                      fontSize: 15,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: dayEntries.isEmpty
                        ? [
                            Container(
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                color: cAlpha(ColorValue.dim, 0.4),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ]
                        : dayEntries.take(3).map((e) {
                            return Container(
                              width: 4.5,
                              height: 4.5,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                color: ThoughtKind.color(e.kind, atmosphere),
                                shape: BoxShape.circle,
                              ),
                            );
                          }).toList(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AnimatedEntryEntrance extends StatelessWidget {
  final bool animate;
  final Duration duration;
  final Widget child;

  const _AnimatedEntryEntrance({
    super.key,
    required this.animate,
    required this.duration,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (!animate) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, t, w) {
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * 14.0),
            child: Transform.scale(
              scale: 0.96 + 0.04 * t,
              child: w,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

class _EmptyDayInvitation extends StatelessWidget {
  final bool isToday;
  final CosmicAtmosphere atmosphere;
  final VoidCallback onQuickSummary;

  const _EmptyDayInvitation({
    required this.isToday,
    required this.atmosphere,
    required this.onQuickSummary,
  });

  @override
  Widget build(BuildContext context) {
    final summaryColor = ThoughtKind.color(ThoughtKind.summary, atmosphere);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 220;
        return Center(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: 28,
              vertical: compact ? 8 : 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!compact) ...[
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: cAlpha(atmosphere.primary, 0.1),
                      border: Border.all(color: cAlpha(atmosphere.primary, 0.3)),
                    ),
                    child: Icon(Icons.auto_awesome_outlined, color: atmosphere.primary, size: 24),
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  isToday ? 'Чистый лист на сегодня' : 'В этот день записей не было',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: ColorValue.starlight,
                    fontSize: compact ? 15.5 : 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: compact ? 4 : 7),
                Text(
                  'Напиши любую мысль внизу. Чтобы соединять мысли по темам, используй [[Двойные скобки]] или #теги.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: ColorValue.mist,
                    fontSize: compact ? 12.2 : 13.3,
                    height: 1.44,
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: onQuickSummary,
                    style: TextButton.styleFrom(
                      foregroundColor: summaryColor,
                      backgroundColor: cAlpha(summaryColor, 0.1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.nights_stay_outlined, size: 16),
                    label: const Text('Написать итог дня', style: TextStyle(fontSize: 12.8)),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DaySummaryCapsule extends StatelessWidget {
  final ThoughtEntry entry;
  final CosmicAtmosphere atmosphere;
  final int connectionCount;
  final void Function(InlineTokenType, String) onTapToken;
  final VoidCallback onTapConnections;
  final VoidCallback onAction;

  const _DaySummaryCapsule({
    required this.entry,
    required this.atmosphere,
    required this.connectionCount,
    required this.onTapToken,
    required this.onTapConnections,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final visual = DiaryStore.instance.visualConfig;
    final sumColor = ThoughtKind.color(ThoughtKind.summary, atmosphere);
    return GestureDetector(
      onLongPress: onAction,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              cAlpha(sumColor, 0.13),
              cAlpha(atmosphere.primary, 0.06),
            ],
          ),
          borderRadius: BorderRadius.circular(visual.cardRadius + 1),
          border: Border.all(color: cAlpha(sumColor, 0.42)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.nights_stay_rounded, size: 16, color: ColorValue.aurora),
                const SizedBox(width: 7),
                const Text(
                  'Итог дня',
                  style: TextStyle(
                    color: ColorValue.aurora,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  entry.time,
                  style: const TextStyle(color: ColorValue.mist, fontSize: 12),
                ),
                if (entry.isPinned) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.star_rounded, size: 14, color: ColorValue.amber),
                ],
                const Spacer(),
                if (connectionCount > 0)
                  GestureDetector(
                    onTap: onTapConnections,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: cAlpha(ColorValue.aurora, 0.13),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        ruConnectionsWord(connectionCount),
                        style: const TextStyle(
                          color: ColorValue.aurora,
                          fontSize: 11.2,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: onAction,
                  child: const Icon(Icons.more_horiz_rounded, size: 18, color: ColorValue.mist),
                ),
              ],
            ),
            const SizedBox(height: 10),
            RichThoughtText(
              text: entry.text,
              atmosphere: atmosphere,
              onTapToken: onTapToken,
            ),
          ],
        ),
      ),
    );
  }
}

class _MomentTimelineBubble extends StatelessWidget {
  final ThoughtEntry entry;
  final bool isLast;
  final CosmicAtmosphere atmosphere;
  final int connectionCount;
  final void Function(InlineTokenType, String) onTapToken;
  final VoidCallback onTapConnections;
  final VoidCallback onLongPressOrMenu;

  const _MomentTimelineBubble({
    required this.entry,
    required this.isLast,
    required this.atmosphere,
    required this.connectionCount,
    required this.onTapToken,
    required this.onTapConnections,
    required this.onLongPressOrMenu,
  });

  @override
  Widget build(BuildContext context) {
    final accent = ThoughtKind.color(entry.kind, atmosphere);
    final visual = DiaryStore.instance.visualConfig;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 50,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 4),
                Text(
                  entry.time,
                  style: const TextStyle(
                    color: ColorValue.mist,
                    fontSize: 11.5,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                    boxShadow: [
                      if (visual.glowIntensity > 0.05)
                        BoxShadow(
                          color: cAlpha(accent, 0.55 * visual.glowIntensity.clamp(0.0, 1.4)),
                          blurRadius: 7 * visual.glowIntensity.clamp(0.3, 1.5),
                        ),
                    ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: cAlpha(ColorValue.border, 0.55),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onLongPress: onLongPressOrMenu,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(15, 12, 13, 12),
                  decoration: BoxDecoration(
                    color: cAlpha(visual.glassBg, 0.90),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(6),
                      topRight: Radius.circular(visual.cardRadius),
                      bottomLeft: Radius.circular(visual.cardRadius),
                      bottomRight: Radius.circular(visual.cardRadius),
                    ),
                    border: Border.all(
                      color: entry.isPinned
                          ? cAlpha(ColorValue.amber, 0.45)
                          : cAlpha(ColorValue.border, 0.52),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${ThoughtKind.symbol(entry.kind)} ${ThoughtKind.label(entry.kind)}',
                            style: TextStyle(
                              color: accent,
                              fontSize: 11.8,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (entry.isPinned) ...[
                            const SizedBox(width: 6),
                            const Icon(Icons.star_rounded, size: 14, color: ColorValue.amber),
                          ],
                          const Spacer(),
                          if (connectionCount > 0)
                            GestureDetector(
                              onTap: onTapConnections,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: cAlpha(atmosphere.primary, 0.11),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Text(
                                  ruConnectionsWord(connectionCount),
                                  style: TextStyle(
                                    color: atmosphere.primary,
                                    fontSize: 11.1,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: onLongPressOrMenu,
                            child: const Icon(
                              Icons.more_horiz_rounded,
                              size: 18,
                              color: ColorValue.mist,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      RichThoughtText(
                        text: entry.text,
                        atmosphere: atmosphere,
                        onTapToken: onTapToken,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RichThoughtText extends StatelessWidget {
  final String text;
  final CosmicAtmosphere atmosphere;
  final void Function(InlineTokenType type, String value) onTapToken;
  final String? highlightQuery;

  const RichThoughtText({
    super.key,
    required this.text,
    required this.atmosphere,
    required this.onTapToken,
    this.highlightQuery,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThoughtParser.tokenizeInline(text);
    final spans = <InlineSpan>[];

    for (final tk in tokens) {
      switch (tk.type) {
        case InlineTokenType.wiki:
          spans.add(
            TextSpan(
              text: '◆ ${tk.value}',
              style: TextStyle(
                color: atmosphere.primary,
                fontWeight: FontWeight.w600,
                backgroundColor: cAlpha(atmosphere.primary, 0.12),
              ),
              recognizer: TapGestureRecognizer()
                ..onTap = () => onTapToken(InlineTokenType.wiki, tk.value),
            ),
          );
          break;
        case InlineTokenType.tag:
          spans.add(
            TextSpan(
              text: '#${tk.value}',
              style: TextStyle(
                color: atmosphere.secondary,
                fontWeight: FontWeight.w500,
              ),
              recognizer: TapGestureRecognizer()
                ..onTap = () => onTapToken(InlineTokenType.tag, tk.value),
            ),
          );
          break;
        case InlineTokenType.url:
          final shortUrl = tk.value.length > 36 ? '${tk.value.substring(0, 35)}…' : tk.value;
          spans.add(
            TextSpan(
              text: '↗ $shortUrl',
              style: const TextStyle(
                color: ColorValue.mint,
                decoration: TextDecoration.underline,
                decorationColor: ColorValue.mint,
              ),
              recognizer: TapGestureRecognizer()
                ..onTap = () => onTapToken(InlineTokenType.url, tk.value),
            ),
          );
          break;
        case InlineTokenType.plain:
          if (highlightQuery != null && highlightQuery!.trim().isNotEmpty) {
            spans.addAll(_highlightPlain(tk.raw, highlightQuery!.trim(), atmosphere.primary));
          } else {
            spans.add(TextSpan(text: tk.raw));
          }
          break;
      }
    }

    return RichText(
      text: TextSpan(
        style: TextStyle(
          color: ColorValue.starlight,
          fontSize: 14.8 * DiaryStore.instance.visualConfig.textScale,
          height: 1.50,
        ),
        children: spans,
      ),
    );
  }

  List<TextSpan> _highlightPlain(String source, String query, Color hlColor) {
    final lower = source.toLowerCase();
    final q = query.toLowerCase();
    final result = <TextSpan>[];
    int start = 0;
    while (true) {
      final idx = lower.indexOf(q, start);
      if (idx == -1) {
        if (start < source.length) {
          result.add(TextSpan(text: source.substring(start)));
        }
        break;
      }
      if (idx > start) {
        result.add(TextSpan(text: source.substring(start, idx)));
      }
      result.add(
        TextSpan(
          text: source.substring(idx, idx + q.length),
          style: TextStyle(
            color: ColorValue.abyss,
            backgroundColor: hlColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
      start = idx + q.length;
    }
    return result;
  }
}

// ==================== ПРОСТРАНСТВО 2: ИНТЕРАКТИВНЫЙ НЕЙРОГРАФ + OBSIDIAN STUDIO ====================

class NeuralGraphView extends StatefulWidget {
  final String? initialFocusNodeId;
  final VoidCallback onConsumedFocus;
  final ValueChanged<String> onOpenEntryDay;
  final ValueChanged<ThoughtEntry> onShowLinkSheet;

  const NeuralGraphView({
    super.key,
    required this.initialFocusNodeId,
    required this.onConsumedFocus,
    required this.onOpenEntryDay,
    required this.onShowLinkSheet,
  });

  @override
  State<NeuralGraphView> createState() => _NeuralGraphViewState();
}

class _NeuralGraphViewState extends State<NeuralGraphView>
    with SingleTickerProviderStateMixin {
  final ConstellationGraph _graph = ConstellationGraph();
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  Offset _cameraOffset = Offset.zero;
  double _zoom = 0.88;

  double _scaleStartZoom = 1.0;
  Offset _lastFocalPoint = Offset.zero;
  GraphNode? _draggedNode;

  int _daysWindow = 0; // 0 = все дни, 7 = 7 дней, 30 = 30 дней
  bool _studioOpen = false;
  int _studioTab = 0; // 0: Вид и текст, 1: Физика, 2: Слои и фильтр
  bool _legendOpen = false;
  String? _selectedNodeId;

  bool _isReplaying = false;
  double _replayProgress = 1.0;
  int _minTimestamp = 0;
  int _maxTimestamp = 0;

  @override
  void initState() {
    super.initState();
    DiaryStore.instance.addListener(_onStoreChanged);
    _rebuildGraph();

    if (widget.initialFocusNodeId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _focusOnNode(widget.initialFocusNodeId!);
        widget.onConsumedFocus();
      });
    }

    _ticker = createTicker((elapsed) {
      final dt = _lastTick == Duration.zero
          ? 0.016
          : (elapsed - _lastTick).inMicroseconds / 1000000.0;
      _lastTick = elapsed;

      _graph.step(dt);

      if (_isReplaying) {
        _replayProgress += dt * 0.13;
        if (_replayProgress >= 1.0) {
          _replayProgress = 1.0;
          _isReplaying = false;
        }
      }

      if (mounted) setState(() {});
    });
    _ticker.start();
  }

  @override
  void didUpdateWidget(covariant NeuralGraphView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialFocusNodeId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _focusOnNode(widget.initialFocusNodeId!);
        widget.onConsumedFocus();
      });
    }
  }

  void _onStoreChanged() {
    _rebuildGraph();
    _graph.wake(0.65);
  }

  void _rebuildGraph() {
    final store = DiaryStore.instance;
    var filtered = store.entries;
    if (_daysWindow > 0) {
      final cutoff = DateTime.now().subtract(Duration(days: _daysWindow));
      final cutoffIso = DateHelper.toIso(cutoff);
      filtered = filtered.where((e) => e.date.compareTo(cutoffIso) >= 0).toList();
    }

    _graph.rebuild(
      entries: filtered,
      graphConfig: store.graphConfig,
      accent: store.atmosphere,
    );

    if (_graph.nodes.isNotEmpty) {
      _minTimestamp = _graph.nodes.map((n) => n.timestamp).reduce(math.min);
      _maxTimestamp = _graph.nodes.map((n) => n.timestamp).reduce(math.max);
    }

    if (_selectedNodeId != null && !_graph.nodeMap.containsKey(_selectedNodeId)) {
      _selectedNodeId = null;
    }
  }

  void _focusOnNode(String nodeId) {
    final node = _graph.nodeMap[nodeId];
    if (node == null) return;
    setState(() {
      _selectedNodeId = nodeId;
      _studioOpen = false;
      _zoom = math.max(_zoom, 1.38);
      _cameraOffset = Offset(-node.x * _zoom, -node.y * _zoom);
    });
    _graph.wake(0.45);
  }

  void _resetCamera() {
    HapticFeedback.selectionClick();
    setState(() {
      _cameraOffset = Offset.zero;
      _zoom = 0.88;
    });
    _graph.wake(0.45);
  }

  void _toggleTimeLapse() {
    HapticFeedback.lightImpact();
    setState(() {
      _studioOpen = false;
      if (_isReplaying) {
        _isReplaying = false;
        _replayProgress = 1.0;
      } else {
        _selectedNodeId = null;
        _replayProgress = 0.02;
        _isReplaying = true;
        _graph.wake(0.85);
      }
    });
  }

  Offset _screenToWorld(Offset localPos, Size canvasSize) {
    final center = Offset(canvasSize.width / 2, canvasSize.height / 2);
    return (localPos - center - _cameraOffset) / _zoom;
  }

  GraphNode? _hitTestNode(Offset localPos, Size canvasSize) {
    final world = _screenToWorld(localPos, canvasSize);
    final scale = DiaryStore.instance.graphConfig.nodeSizeScale;
    GraphNode? closest;
    double bestDist = double.infinity;

    for (final n in _graph.nodes) {
      if (!_isNodeVisibleInReplay(n)) continue;
      final r = n.radiusScaled(scale);
      final hitRadius = math.max(r + 12.0 / _zoom, 20.0 / _zoom);
      final dx = n.x - world.dx;
      final dy = n.y - world.dy;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d <= hitRadius && d < bestDist) {
        bestDist = d;
        closest = n;
      }
    }
    return closest;
  }

  bool _isNodeVisibleInReplay(GraphNode n) {
    if (!_isReplaying && _replayProgress >= 1.0) return true;
    if (_maxTimestamp <= _minTimestamp) return true;
    final cutoff = _minTimestamp + ((_maxTimestamp - _minTimestamp) * _replayProgress).round();
    return n.timestamp <= cutoff;
  }

  @override
  void dispose() {
    DiaryStore.instance.removeListener(_onStoreChanged);
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = DiaryStore.instance;
    final atm = store.atmosphere;
    final cfg = store.graphConfig;
    final selectedNode = _selectedNodeId != null ? _graph.nodeMap[_selectedNodeId] : null;
    final activeNeighbors =
        selectedNode != null ? _graph.neighborsOf(selectedNode.id) : const <String>{};

    return LayoutBuilder(
      builder: (context, constraints) {
        final canvasSize = Size(constraints.maxWidth, constraints.maxHeight);

        return Stack(
          children: [
            // 1. Интерактивный 120 FPS холст созвездий
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  final hit = _hitTestNode(details.localPosition, canvasSize);
                  if (hit != null) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedNodeId = hit.id;
                      _studioOpen = false;
                      _legendOpen = false;
                    });
                  } else {
                    setState(() {
                      _selectedNodeId = null;
                      _legendOpen = false;
                    });
                  }
                },
                onDoubleTapDown: (details) {
                  final hit = _hitTestNode(details.localPosition, canvasSize);
                  if (hit != null) {
                    HapticFeedback.lightImpact();
                    _focusOnNode(hit.id);
                  } else {
                    _resetCamera();
                  }
                },
                onScaleStart: (details) {
                  _scaleStartZoom = _zoom;
                  _lastFocalPoint = details.localFocalPoint;
                  if (details.pointerCount == 1) {
                    final hit = _hitTestNode(details.localFocalPoint, canvasSize);
                    if (hit != null) {
                      HapticFeedback.selectionClick();
                      _draggedNode = hit;
                      _graph.draggedNodeId = hit.id;
                      _graph.wake(0.95);
                    }
                  } else {
                    _draggedNode = null;
                    _graph.draggedNodeId = null;
                  }
                },
                onScaleUpdate: (details) {
                  final focalDelta = details.localFocalPoint - _lastFocalPoint;
                  _lastFocalPoint = details.localFocalPoint;

                  if (_draggedNode != null && details.pointerCount == 1) {
                    _draggedNode!.x += focalDelta.dx / _zoom;
                    _draggedNode!.y += focalDelta.dy / _zoom;
                    _graph.wake(0.88);
                  } else {
                    _draggedNode = null;
                    _graph.draggedNodeId = null;

                    final newZoom = (_scaleStartZoom * details.scale).clamp(0.30, 3.60);
                    final center = Offset(canvasSize.width / 2, canvasSize.height / 2);
                    final focalRel = details.localFocalPoint - center;
                    final zoomRatio = newZoom / _zoom;

                    _cameraOffset = focalRel - (focalRel - _cameraOffset) * zoomRatio + focalDelta;
                    _zoom = newZoom;
                  }
                },
                onScaleEnd: (_) {
                  _draggedNode = null;
                  _graph.draggedNodeId = null;
                },
                child: CustomPaint(
                  painter: _ConstellationPainter(
                    graph: _graph,
                    config: cfg,
                    atmosphere: atm,
                    cameraOffset: _cameraOffset,
                    zoom: _zoom,
                    selectedNodeId: _selectedNodeId,
                    selectedNeighbors: activeNeighbors,
                    isReplaying: _isReplaying,
                    replayProgress: _replayProgress,
                    minTimestamp: _minTimestamp,
                    maxTimestamp: _maxTimestamp,
                  ),
                ),
              ),
            ),

            // 2. Пустое состояние
            if (_graph.nodes.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 36),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.hub_outlined, size: 42, color: cAlpha(atm.primary, 0.55)),
                      const SizedBox(height: 12),
                      const Text(
                        'На графе сейчас нет точек',
                        style: TextStyle(
                          color: ColorValue.starlight,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Добавь записи в Потоке или проверь фильтры в кнопке «Настроить» сверху.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: ColorValue.mist, fontSize: 13.2, height: 1.45),
                      ),
                    ],
                  ),
                ),
              ),

            // 3. Понятная верхняя панель управления Графом
            Positioned(
              top: MediaQuery.of(context).padding.top + 10,
              left: 12,
              right: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        // Кнопка «Настроить граф» (Obsidian Studio)
                        _GraphTopHudButton(
                          icon: Icons.tune_rounded,
                          label: 'Настроить',
                          active: _studioOpen,
                          accent: atm.primary,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _studioOpen = !_studioOpen;
                              if (_studioOpen) {
                                _selectedNodeId = null;
                                _legendOpen = false;
                              }
                            });
                          },
                        ),
                        const SizedBox(width: 7),

                        // Кнопка «Цвета и значки» (Легенда)
                        _GraphTopHudButton(
                          icon: Icons.palette_outlined,
                          label: 'Легенда',
                          active: _legendOpen,
                          accent: atm.secondary,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _legendOpen = !_legendOpen;
                              if (_legendOpen) _studioOpen = false;
                            });
                          },
                        ),
                        const SizedBox(width: 7),

                        // Таймлапс «Эволюция»
                        _GraphTopHudButton(
                          icon: _isReplaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
                          label: _isReplaying ? 'Стоп' : 'Эволюция',
                          active: _isReplaying,
                          accent: ColorValue.mint,
                          onTap: _graph.nodes.length < 2 ? () {} : _toggleTimeLapse,
                        ),
                        const SizedBox(width: 7),

                        // Центрирование камеры
                        _GraphTopHudButton(
                          icon: Icons.center_focus_strong_outlined,
                          label: 'Центр',
                          active: false,
                          accent: ColorValue.softText,
                          onTap: _resetCamera,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 7),
                  // Ненавязчивая информационная строка состояния зума и подсказки
                  if (!_studioOpen && !_legendOpen && selectedNode == null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(
                        color: cAlpha(ColorValue.nebula, 0.72),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        cfg.labelMode == 'zoom' && _zoom < cfg.labelZoomThreshold
                            ? '${_graph.nodes.length} точек · ${_graph.edges.length} связей · приблизь двумя пальцами для подписей (${_zoom.toStringAsFixed(1)}x)'
                            : '${_graph.nodes.length} точек · ${_graph.edges.length} связей · зум ${_zoom.toStringAsFixed(1)}x',
                        style: const TextStyle(color: ColorValue.mist, fontSize: 11.4),
                      ),
                    ),

                  // Раскрывающаяся шпаргалка «Легенда цветов и форм»
                  if (_legendOpen)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cAlpha(ColorValue.nebula, 0.95),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: cAlpha(ColorValue.border, 0.7)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Что означают точки и линии на графе',
                            style: TextStyle(
                              color: ColorValue.starlight,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 9),
                          Wrap(
                            spacing: 12,
                            runSpacing: 7,
                            children: [
                              for (final k in ThoughtKind.all)
                                _LegendDotItem(
                                  color: ThoughtKind.color(k, atm),
                                  label: ThoughtKind.label(k),
                                ),
                              _LegendDotItem(
                                color: atm.primary,
                                label: '◆ Тема [[...]]',
                              ),
                              _LegendDotItem(
                                color: atm.secondary,
                                label: '◎ Тег #...',
                              ),
                              const _LegendDotItem(
                                color: ColorValue.mint,
                                label: '─ Авто-связь по смыслу',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // 4. Индикатор прогресса таймлапса «Эволюция»
            if (_isReplaying && _maxTimestamp > _minTimestamp)
              Positioned(
                top: MediaQuery.of(context).padding.top + 82,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: cAlpha(ColorValue.glassElevated, 0.92),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: cAlpha(ColorValue.mint, 0.5)),
                    ),
                    child: Text(
                      'Рост созвездия во времени · ${(100 * _replayProgress).round()}%',
                      style: const TextStyle(
                        color: ColorValue.mint,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),

            // 5. Живая студия кастомизации Графа (как в Obsidian — граф виден сверху в реальном времени!)
            if (_studioOpen)
              Positioned(
                left: 12,
                right: 12,
                bottom: MediaQuery.of(context).padding.bottom + 74,
                child: _ObsidianGraphStudioPanel(
                  config: cfg,
                  currentZoom: _zoom,
                  daysWindow: _daysWindow,
                  activeTab: _studioTab,
                  atmosphere: atm,
                  onTabChanged: (t) => setState(() => _studioTab = t),
                  onDaysWindowChanged: (w) {
                    setState(() => _daysWindow = w);
                    _rebuildGraph();
                    _graph.wake(0.7);
                  },
                  onConfigChanged: (updated, {bool wakePhysics = true}) {
                    store.updateGraphConfig(updated);
                    if (wakePhysics) _graph.wake(0.85);
                  },
                  onResetDefaults: () {
                    HapticFeedback.mediumImpact();
                    setState(() => _daysWindow = 0);
                    _graph.lockedNodeIds.clear();
                    store.resetGraphConfig();
                    _graph.wake(0.95);
                  },
                  onClose: () => setState(() => _studioOpen = false),
                ),
              ),

            // 6. Карточка выбранной точки / звезды
            if (selectedNode != null && !_studioOpen)
              Positioned(
                left: 14,
                right: 14,
                bottom: MediaQuery.of(context).padding.bottom + 76,
                child: _GraphNodeInspectorCard(
                  node: selectedNode,
                  neighbors: activeNeighbors
                      .map((id) => _graph.nodeMap[id])
                      .whereType<GraphNode>()
                      .toList(),
                  atmosphere: atm,
                  onToggleLockPosition: () {
                    HapticFeedback.selectionClick();
                    setState(() => _graph.toggleLockNode(selectedNode.id));
                  },
                  onClose: () => setState(() => _selectedNodeId = null),
                  onJumpToNeighbor: _focusOnNode,
                  onOpenEntryDay: widget.onOpenEntryDay,
                  onLinkEntry: widget.onShowLinkSheet,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _GraphTopHudButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  const _GraphTopHudButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: active ? cAlpha(accent, 0.22) : cAlpha(ColorValue.nebula, 0.88),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active ? accent : cAlpha(ColorValue.border, 0.65),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: active ? accent : ColorValue.softText),
            if (label != '?') ...[
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: active ? ColorValue.starlight : ColorValue.softText,
                  fontSize: 12.2,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LegendDotItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDotItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(color: ColorValue.softText, fontSize: 11.8),
        ),
      ],
    );
  }
}

// ==================== СТУДИЯ КАСТОМИЗАЦИИ ГРАФА (КАК В OBSIDIAN) ====================

class _ObsidianGraphStudioPanel extends StatelessWidget {
  final GraphConfig config;
  final double currentZoom;
  final int daysWindow;
  final int activeTab;
  final CosmicAtmosphere atmosphere;
  final ValueChanged<int> onTabChanged;
  final ValueChanged<int> onDaysWindowChanged;
  final void Function(GraphConfig updated, {bool wakePhysics}) onConfigChanged;
  final VoidCallback onResetDefaults;
  final VoidCallback onClose;

  const _ObsidianGraphStudioPanel({
    required this.config,
    required this.currentZoom,
    required this.daysWindow,
    required this.activeTab,
    required this.atmosphere,
    required this.onTabChanged,
    required this.onDaysWindowChanged,
    required this.onConfigChanged,
    required this.onResetDefaults,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    const tabs = ['Вид и текст', 'Физика сил', 'Связи и фильтр'];

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.45,
      ),
      decoration: BoxDecoration(
        color: cAlpha(ColorValue.nebula, 0.95),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cAlpha(atmosphere.primary, 0.42)),
        boxShadow: [
          BoxShadow(
            color: cAlpha(Colors.black, 0.52),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Заголовок и кнопки Сброс / Закрыть
          Row(
            children: [
              Icon(Icons.tune_rounded, size: 17, color: atmosphere.primary),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Настройка графа',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ColorValue.starlight,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onResetDefaults,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: ColorValue.glass,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Text(
                    'Сбросить',
                    style: TextStyle(color: ColorValue.mist, fontSize: 11.5),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: onClose,
                child: const Icon(Icons.close_rounded, size: 20, color: ColorValue.mist),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Вкладки Вид / Физика / Слои
          Row(
            children: List.generate(tabs.length, (i) {
              final sel = activeTab == i;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i < tabs.length - 1 ? 6 : 0),
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onTabChanged(i);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: sel ? cAlpha(atmosphere.primary, 0.18) : ColorValue.glass,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: sel ? atmosphere.primary : cAlpha(ColorValue.border, 0.45),
                        ),
                      ),
                      child: Text(
                        tabs[i],
                        style: TextStyle(
                          color: sel ? ColorValue.starlight : ColorValue.mist,
                          fontSize: 11.8,
                          fontWeight: sel ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),

          Flexible(
            child: SingleChildScrollView(
              child: activeTab == 0
                  ? _buildDisplayTab()
                  : (activeTab == 1 ? _buildForcesTab() : _buildFiltersTab()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDisplayTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Когда показывать названия мыслей:',
          style: TextStyle(color: ColorValue.softText, fontSize: 12.2),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            for (final (mode, title) in [
              ('zoom', 'При приближении'),
              ('selected', 'Только нажатая'),
              ('always', 'Всегда'),
            ])
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: mode != 'always' ? 6 : 0),
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onConfigChanged(config.copyWith(labelMode: mode), wakePhysics: false);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: config.labelMode == mode
                            ? cAlpha(atmosphere.secondary, 0.2)
                            : ColorValue.glass,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: config.labelMode == mode
                              ? atmosphere.secondary
                              : cAlpha(ColorValue.border, 0.4),
                        ),
                      ),
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: config.labelMode == mode
                              ? ColorValue.starlight
                              : ColorValue.mist,
                          fontSize: 11.2,
                          fontWeight:
                              config.labelMode == mode ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (config.labelMode == 'zoom') ...[
          const SizedBox(height: 8),
          _CompactSliderRow(
            label: 'Порог зума для текста (сейчас ${currentZoom.toStringAsFixed(1)}x)',
            valueText: '${config.labelZoomThreshold.toStringAsFixed(2)}x',
            value: config.labelZoomThreshold,
            min: 0.55,
            max: 2.20,
            accent: atmosphere.primary,
            onChanged: (v) =>
                onConfigChanged(config.copyWith(labelZoomThreshold: v), wakePhysics: false),
          ),
        ],
        _CompactSliderRow(
          label: 'Размер звёзд (точек)',
          valueText: '${(config.nodeSizeScale * 100).round()}%',
          value: config.nodeSizeScale,
          min: 0.55,
          max: 1.80,
          accent: atmosphere.primary,
          onChanged: (v) =>
              onConfigChanged(config.copyWith(nodeSizeScale: v), wakePhysics: false),
        ),
        _CompactSliderRow(
          label: 'Толщина линий связей',
          valueText: '${(config.edgeThicknessScale * 100).round()}%',
          value: config.edgeThicknessScale,
          min: 0.45,
          max: 2.20,
          accent: atmosphere.primary,
          onChanged: (v) =>
              onConfigChanged(config.copyWith(edgeThicknessScale: v), wakePhysics: false),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            _GraphFilterPill(
              label: 'Темы [[...]] крупнее',
              active: config.showHubLabelsEarly,
              color: atmosphere.primary,
              onTap: () => onConfigChanged(
                config.copyWith(showHubLabelsEarly: !config.showHubLabelsEarly),
                wakePhysics: false,
              ),
            ),
            _GraphFilterPill(
              label: 'Бегущие импульсы',
              active: config.showPulses,
              color: ColorValue.mint,
              onTap: () => onConfigChanged(
                config.copyWith(showPulses: !config.showPulses),
                wakePhysics: false,
              ),
            ),
            _GraphFilterPill(
              label: 'Невесомость (парение)',
              active: config.ambientDrift,
              color: atmosphere.secondary,
              onTap: () => onConfigChanged(
                config.copyWith(ambientDrift: !config.ambientDrift),
                wakePhysics: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildForcesTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CompactSliderRow(
          label: 'Отталкивание точек друг от друга',
          valueText: '${(config.repelForce * 100).round()}%',
          value: config.repelForce,
          min: 0.25,
          max: 2.50,
          accent: atmosphere.primary,
          onChanged: (v) => onConfigChanged(config.copyWith(repelForce: v)),
        ),
        _CompactSliderRow(
          label: 'Длина нитей между связанными точками',
          valueText: '${config.linkDistance.round()}',
          value: config.linkDistance,
          min: 50.0,
          max: 220.0,
          accent: atmosphere.primary,
          onChanged: (v) => onConfigChanged(config.copyWith(linkDistance: v)),
        ),
        _CompactSliderRow(
          label: 'Сила притяжения связанных мыслей',
          valueText: '${(config.linkForce * 100).round()}%',
          value: config.linkForce,
          min: 0.20,
          max: 2.20,
          accent: atmosphere.secondary,
          onChanged: (v) => onConfigChanged(config.copyWith(linkForce: v)),
        ),
        _CompactSliderRow(
          label: 'Притяжение всех созвездий к центру',
          valueText: '${(config.centerForce * 100).round()}%',
          value: config.centerForce,
          min: 0.05,
          max: 2.50,
          accent: ColorValue.amber,
          onChanged: (v) => onConfigChanged(config.copyWith(centerForce: v)),
        ),
      ],
    );
  }

  Widget _buildFiltersTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Период записей:',
          style: TextStyle(color: ColorValue.softText, fontSize: 12),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final (win, title) in [(0, 'За всё время'), (7, 'За 7 дней'), (30, 'За 30 дней')])
              _GraphFilterPill(
                label: title,
                active: daysWindow == win,
                color: atmosphere.primary,
                onTap: () => onDaysWindowChanged(win),
              ),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          'Какие узлы и связи рисовать:',
          style: TextStyle(color: ColorValue.softText, fontSize: 12),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            _GraphFilterPill(
              label: '◆ Центры тем [[...]]',
              active: config.includeWikiHubs,
              color: atmosphere.primary,
              onTap: () =>
                  onConfigChanged(config.copyWith(includeWikiHubs: !config.includeWikiHubs)),
            ),
            _GraphFilterPill(
              label: '◎ Кольца #тегов',
              active: config.includeTags,
              color: atmosphere.secondary,
              onTap: () => onConfigChanged(config.copyWith(includeTags: !config.includeTags)),
            ),
            _GraphFilterPill(
              label: '≈ Авто-связи по смыслу',
              active: config.includeSemantic,
              color: ColorValue.mint,
              onTap: () =>
                  onConfigChanged(config.copyWith(includeSemantic: !config.includeSemantic)),
            ),
            _GraphFilterPill(
              label: '─ Нить одного дня',
              active: config.includeTemporal,
              color: ColorValue.amber,
              onTap: () =>
                  onConfigChanged(config.copyWith(includeTemporal: !config.includeTemporal)),
            ),
            _GraphFilterPill(
              label: 'Скрыть одиночные точки',
              active: config.hideOrphans,
              color: ColorValue.rose,
              onTap: () => onConfigChanged(config.copyWith(hideOrphans: !config.hideOrphans)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          'Типы записей на графе:',
          style: TextStyle(color: ColorValue.softText, fontSize: 12),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: ThoughtKind.all.map((k) {
            final visible = !config.hiddenKinds.contains(k);
            return _GraphFilterPill(
              label: '${ThoughtKind.symbol(k)} ${ThoughtKind.label(k)}',
              active: visible,
              color: ThoughtKind.color(k, atmosphere),
              onTap: () {
                final next = {...config.hiddenKinds};
                if (visible) {
                  next.add(k);
                } else {
                  next.remove(k);
                }
                onConfigChanged(config.copyWith(hiddenKinds: next));
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _CompactSliderRow extends StatelessWidget {
  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final Color accent;
  final ValueChanged<double> onChanged;

  const _CompactSliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.accent,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(color: ColorValue.softText, fontSize: 11.8),
                ),
              ),
              Text(
                valueText,
                style: TextStyle(
                  color: accent,
                  fontSize: 11.8,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3.0,
              activeTrackColor: accent,
              inactiveTrackColor: cAlpha(ColorValue.border, 0.7),
              thumbColor: ColorValue.starlight,
              overlayColor: cAlpha(accent, 0.16),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7.0),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14.0),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _GraphFilterPill extends StatelessWidget {
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  const _GraphFilterPill({
    required this.label,
    required this.active,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
        decoration: BoxDecoration(
          color: active ? cAlpha(color, 0.18) : ColorValue.glass,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: active ? cAlpha(color, 0.65) : cAlpha(ColorValue.border, 0.45),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? ColorValue.starlight : ColorValue.mist,
            fontSize: 11.6,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _GraphNodeInspectorCard extends StatelessWidget {
  final GraphNode node;
  final List<GraphNode> neighbors;
  final CosmicAtmosphere atmosphere;
  final VoidCallback onToggleLockPosition;
  final VoidCallback onClose;
  final ValueChanged<String> onJumpToNeighbor;
  final ValueChanged<String> onOpenEntryDay;
  final ValueChanged<ThoughtEntry> onLinkEntry;

  const _GraphNodeInspectorCard({
    required this.node,
    required this.neighbors,
    required this.atmosphere,
    required this.onToggleLockPosition,
    required this.onClose,
    required this.onJumpToNeighbor,
    required this.onOpenEntryDay,
    required this.onLinkEntry,
  });

  @override
  Widget build(BuildContext context) {
    final entry = node.entry;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 13, 14, 14),
      decoration: BoxDecoration(
        color: cAlpha(ColorValue.nebula, 0.95),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cAlpha(node.color, 0.48)),
        boxShadow: [
          BoxShadow(
            color: cAlpha(Colors.black, 0.52),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: node.color,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: cAlpha(node.color, 0.7), blurRadius: 8)],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  entry != null
                      ? '${DateHelper.humanDateTitle(entry.date)} · ${entry.time} · ${ThoughtKind.label(entry.kind)}'
                      : '${node.label} · ${node.subtitle}',
                  style: TextStyle(
                    color: node.color,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onToggleLockPosition,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: node.lockedOnCanvas
                        ? cAlpha(ColorValue.amber, 0.18)
                        : ColorValue.glass,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: node.lockedOnCanvas
                          ? ColorValue.amber
                          : cAlpha(ColorValue.border, 0.5),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        node.lockedOnCanvas ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                        size: 12.5,
                        color: node.lockedOnCanvas ? ColorValue.amber : ColorValue.mist,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        node.lockedOnCanvas ? 'Закреплена' : 'Закрепить',
                        style: TextStyle(
                          color: node.lockedOnCanvas ? ColorValue.amber : ColorValue.mist,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onClose,
                child: const Icon(Icons.close_rounded, size: 19, color: ColorValue.mist),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (entry != null)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 96),
              child: SingleChildScrollView(
                child: Text(
                  entry.text,
                  style: const TextStyle(
                    color: ColorValue.starlight,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
              ),
            )
          else
            Text(
              'Этот узел связывает ${neighbors.length} зап. Нажми на любую соседнюю точку ниже, чтобы перелететь к ней.',
              style: const TextStyle(color: ColorValue.softText, fontSize: 13.1, height: 1.4),
            ),
          if (neighbors.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 29,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: neighbors.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  final nb = neighbors[i];
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onJumpToNeighbor(nb.id);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: ColorValue.glass,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: cAlpha(nb.color, 0.38)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 5.5,
                            height: 5.5,
                            decoration: BoxDecoration(color: nb.color, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            nb.label,
                            style: const TextStyle(color: ColorValue.softText, fontSize: 11.8),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          if (entry != null) ...[
            const SizedBox(height: 11),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => onOpenEntryDay(entry.date),
                  style: TextButton.styleFrom(
                    foregroundColor: atmosphere.primary,
                    backgroundColor: cAlpha(atmosphere.primary, 0.12),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15),
                  label: const Text('Открыть день в Потоке', style: TextStyle(fontSize: 12.2)),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () => onLinkEntry(entry),
                  style: TextButton.styleFrom(
                    foregroundColor: ColorValue.softText,
                    backgroundColor: ColorValue.glass,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.add_link_rounded, size: 15),
                  label: const Text('Связать', style: TextStyle(fontSize: 12.2)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ==================== ОТРИСОВКА ГРАФА С ЗАЩИТОЙ ОТ ПЕРЕКРЫТИЯ ТЕКСТА И ТОЧЕК ====================

class _ConstellationPainter extends CustomPainter {
  final ConstellationGraph graph;
  final GraphConfig config;
  final CosmicAtmosphere atmosphere;
  final Offset cameraOffset;
  final double zoom;
  final String? selectedNodeId;
  final Set<String> selectedNeighbors;
  final bool isReplaying;
  final double replayProgress;
  final int minTimestamp;
  final int maxTimestamp;

  _ConstellationPainter({
    required this.graph,
    required this.config,
    required this.atmosphere,
    required this.cameraOffset,
    required this.zoom,
    required this.selectedNodeId,
    required this.selectedNeighbors,
    required this.isReplaying,
    required this.replayProgress,
    required this.minTimestamp,
    required this.maxTimestamp,
  });

  bool _visibleInReplay(GraphNode n) {
    if (!isReplaying && replayProgress >= 1.0) return true;
    if (maxTimestamp <= minTimestamp) return true;
    final cutoff = minTimestamp + ((maxTimestamp - minTimestamp) * replayProgress).round();
    return n.timestamp <= cutoff;
  }

  /// Вычисляет прозрачность подписи в зависимости от зума и настроек (как Text fade threshold в Obsidian)
  double _computeLabelAlpha(GraphNode n, bool isSelected, bool isNeighbor) {
    if (isSelected) return 1.0;
    if (config.labelMode == 'selected') {
      return isNeighbor ? 0.92 : 0.0;
    }
    if (config.labelMode == 'always') {
      return 0.92;
    }
    // Режим 'zoom' (по умолчанию): плавное проявление при приближении
    if (isNeighbor && zoom >= config.labelZoomThreshold * 0.72) {
      return 0.92;
    }
    final threshold = (config.showHubLabelsEarly && n.type == GraphNodeType.wiki)
        ? (config.labelZoomThreshold * 0.80)
        : (n.type == GraphNodeType.tag
            ? (config.labelZoomThreshold * 0.92)
            : config.labelZoomThreshold);

    if (zoom <= threshold) return 0.0;
    return ((zoom - threshold) / 0.34).clamp(0.0, 0.95);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // 1. Фоновая звёздная пыль с лёгким параллаксом
    final starPaint = Paint();
    for (final s in graph.starfield) {
      final sx =
          (center.dx + s.nx * size.width * 0.65 + cameraOffset.dx * s.depth * 0.25) % size.width;
      final sy =
          (center.dy + s.ny * size.height * 0.65 + cameraOffset.dy * s.depth * 0.25) % size.height;
      starPaint.color = cAlpha(ColorValue.starlight, s.alpha);
      canvas.drawCircle(
        Offset(sx < 0 ? sx + size.width : sx, sy < 0 ? sy + size.height : sy),
        s.size,
        starPaint,
      );
    }

    Offset toScreen(GraphNode n) => center + cameraOffset + Offset(n.x * zoom, n.y * zoom);

    final hasSelection = selectedNodeId != null;

    // 2. Линии связей и бегущие световые импульсы
    final edgePaint = Paint()..style = PaintingStyle.stroke;
    final pulsePaint = Paint()..style = PaintingStyle.fill;
    final wScale = config.edgeThicknessScale;

    for (int idx = 0; idx < graph.edges.length; idx++) {
      final e = graph.edges[idx];
      final a = graph.nodeMap[e.sourceId];
      final b = graph.nodeMap[e.targetId];
      if (a == null || b == null) continue;
      if (!_visibleInReplay(a) || !_visibleInReplay(b)) continue;

      final p1 = toScreen(a);
      final p2 = toScreen(b);

      final touchesSelected =
          hasSelection && (e.sourceId == selectedNodeId || e.targetId == selectedNodeId);
      final dimmed = hasSelection && !touchesSelected;

      Color edgeColor;
      switch (e.type) {
        case GraphEdgeType.wiki:
        case GraphEdgeType.explicit:
          edgeColor = atmosphere.primary;
          break;
        case GraphEdgeType.tag:
          edgeColor = atmosphere.secondary;
          break;
        case GraphEdgeType.semantic:
          edgeColor = ColorValue.mint;
          break;
        case GraphEdgeType.temporal:
          edgeColor = ColorValue.amber;
          break;
      }

      final baseAlpha = touchesSelected
          ? 0.80
          : (dimmed ? 0.05 : (e.type == GraphEdgeType.semantic ? 0.20 : 0.34));

      edgePaint
        ..color = cAlpha(edgeColor, baseAlpha)
        ..strokeWidth =
            (touchesSelected ? 2.1 : (e.type == GraphEdgeType.semantic ? 0.95 : 1.35)) * wScale;

      canvas.drawLine(p1, p2, edgePaint);

      if (config.showPulses &&
          (touchesSelected ||
              (!hasSelection && e.type != GraphEdgeType.temporal && idx % 2 == 0))) {
        final t = (graph.pulseClock + idx * 0.19) % 1.0;
        final px = p1.dx + (p2.dx - p1.dx) * t;
        final py = p1.dy + (p2.dy - p1.dy) * t;
        pulsePaint.color = cAlpha(edgeColor, touchesSelected ? 0.95 : 0.45);
        canvas.drawCircle(Offset(px, py), (touchesSelected ? 2.5 : 1.6) * math.sqrt(wScale), pulsePaint);
      }
    }

    // 3. Звёзды и узлы + сбор занятых областей точек, чтобы текст никогда не закрывал точки!
    final occupiedRects = <Rect>[];
    final visibleScreenNodes = <(GraphNode, Offset, double)>[];

    for (final n in graph.nodes) {
      if (!_visibleInReplay(n)) continue;
      final pos = toScreen(n);
      if (pos.dx < -90 ||
          pos.dx > size.width + 90 ||
          pos.dy < -90 ||
          pos.dy > size.height + 90) {
        continue;
      }

      final isSelected = n.id == selectedNodeId;
      final isNeighbor = selectedNeighbors.contains(n.id);
      final dimmed = hasSelection && !isSelected && !isNeighbor;

      final r = n.radiusScaled(config.nodeSizeScale) * zoom.clamp(0.60, 1.50);
      final opacityFactor = dimmed ? 0.18 : 1.0;

      // Регистрируем круг самой звезды как защищённую от чужого текста зону
      occupiedRects.add(Rect.fromCircle(center: pos, radius: r + 5.0));
      visibleScreenNodes.add((n, pos, r));

      // Свечение вокруг звезды
      final glowMult = DiaryStore.instance.visualConfig.glowIntensity.clamp(0.0, 1.8);
      if (glowMult > 0.03) {
        final haloRadius = r * (isSelected ? 3.3 : 2.15) * (0.7 + 0.3 * glowMult);
        final haloPaint = Paint()
          ..shader = RadialGradient(
            colors: [
              cAlpha(n.color, ((isSelected ? 0.52 : 0.25) * opacityFactor * glowMult).clamp(0.0, 0.85)),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: pos, radius: haloRadius));
        canvas.drawCircle(pos, haloRadius, haloPaint);
      }

      if (n.type == GraphNodeType.wiki) {
        final path = Path()
          ..moveTo(pos.dx, pos.dy - r * 1.25)
          ..lineTo(pos.dx + r * 1.25, pos.dy)
          ..lineTo(pos.dx, pos.dy + r * 1.25)
          ..lineTo(pos.dx - r * 1.25, pos.dy)
          ..close();
        canvas.drawPath(path, Paint()..color = cAlpha(n.color, 0.92 * opacityFactor));
        canvas.drawCircle(
          pos,
          r * 0.40,
          Paint()..color = cAlpha(ColorValue.starlight, 0.95 * opacityFactor),
        );
      } else if (n.type == GraphNodeType.tag) {
        canvas.drawCircle(
          pos,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.1
            ..color = cAlpha(n.color, 0.88 * opacityFactor),
        );
        canvas.drawCircle(
          pos,
          r * 0.44,
          Paint()..color = cAlpha(n.color, 0.92 * opacityFactor),
        );
      } else {
        if (n.entry?.kind == ThoughtKind.summary || isSelected || n.lockedOnCanvas) {
          canvas.drawCircle(
            pos,
            r * 1.52,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = isSelected ? 1.8 : 1.15
              ..color = cAlpha(
                n.lockedOnCanvas ? ColorValue.amber : n.color,
                (isSelected ? 0.88 : 0.50) * opacityFactor,
              ),
          );
        }
        canvas.drawCircle(pos, r, Paint()..color = cAlpha(n.color, 0.95 * opacityFactor));
        canvas.drawCircle(
          pos,
          r * 0.43,
          Paint()..color = cAlpha(ColorValue.starlight, 0.95 * opacityFactor),
        );
      }
    }

    // 4. Умная отрисовка подписей с приоритетом и проверкой столкновений (0 перекрытий!)
    int priorityOf(GraphNode n) {
      if (n.id == selectedNodeId) return 1000;
      if (selectedNeighbors.contains(n.id)) return 500 + n.degree;
      if (n.type == GraphNodeType.wiki) return 300 + n.degree;
      if (n.type == GraphNodeType.tag) return 200 + n.degree;
      return (n.isPinned ? 80 : 0) + n.degree;
    }

    visibleScreenNodes.sort((a, b) => priorityOf(b.$1).compareTo(priorityOf(a.$1)));

    for (final (n, pos, r) in visibleScreenNodes) {
      final isSelected = n.id == selectedNodeId;
      final isNeighbor = selectedNeighbors.contains(n.id);
      final dimmed = hasSelection && !isSelected && !isNeighbor;
      if (dimmed) continue;

      final alpha = _computeLabelAlpha(n, isSelected, isNeighbor);
      if (alpha <= 0.03) continue;

      final displayLabel = n.type == GraphNodeType.wiki ? '◆ ${n.label}' : n.label;
      final baseColor = isSelected
          ? ColorValue.starlight
          : (n.type == GraphNodeType.thought ? ColorValue.softText : n.color);

      final tp = TextPainter(
        text: TextSpan(
          text: displayLabel,
          style: TextStyle(
            color: cAlpha(baseColor, alpha),
            fontSize: isSelected ? 12.6 : 11.2,
            fontWeight:
                (isSelected || n.type != GraphNodeType.thought) ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: 168);

      // Пробуем 3 аккуратных позиции вокруг точки: снизу, сверху, справа
      final candidates = <Offset>[
        Offset(pos.dx - tp.width / 2, pos.dy + r + 7),
        Offset(pos.dx - tp.width / 2, pos.dy - r - tp.height - 7),
        Offset(pos.dx + r + 8, pos.dy - tp.height / 2),
      ];

      Offset? chosenOffset;
      Rect? chosenRect;

      for (final cand in candidates) {
        final rect = Rect.fromLTWH(cand.dx - 4, cand.dy - 2, tp.width + 8, tp.height + 4);
        if (rect.left < 4 || rect.right > size.width - 4) continue;

        bool collides = false;
        if (!isSelected) {
          for (final occ in occupiedRects) {
            if (rect.overlaps(occ)) {
              collides = true;
              break;
            }
          }
        }
        if (!collides) {
          chosenOffset = cand;
          chosenRect = rect;
          break;
        }
      }

      if (chosenOffset == null && isSelected) {
        chosenOffset = candidates.first;
        chosenRect = Rect.fromLTWH(
          chosenOffset.dx - 4,
          chosenOffset.dy - 2,
          tp.width + 8,
          tp.height + 4,
        );
      }

      if (chosenOffset != null && chosenRect != null) {
        // Лёгкая тёмная подложка под текст для идеальной читаемости поверх линий
        canvas.drawRRect(
          RRect.fromRectAndRadius(chosenRect, const Radius.circular(7)),
          Paint()..color = cAlpha(ColorValue.abyss, 0.72 * alpha),
        );
        tp.paint(canvas, chosenOffset);
        occupiedRects.add(chosenRect.inflate(3.5));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ConstellationPainter oldDelegate) => true;
}

// ==================== ПРОСТРАНСТВО 3: ПАМЯТЬ (УМНЫЙ ПОИСК, КАЛЕНДАРЬ И АРХИВ) ====================

class MemoryArchiveView extends StatefulWidget {
  final String? externalQuery;
  final VoidCallback onConsumedExternalQuery;
  final ValueChanged<String> onOpenInGraph;
  final ValueChanged<String> onOpenDayInStream;
  final void Function(InlineTokenType type, String value) onOpenTokenSheet;
  final ValueChanged<ThoughtEntry> onShowConnectionsBreakdown;

  const MemoryArchiveView({
    super.key,
    required this.externalQuery,
    required this.onConsumedExternalQuery,
    required this.onOpenInGraph,
    required this.onOpenDayInStream,
    required this.onOpenTokenSheet,
    required this.onShowConnectionsBreakdown,
  });

  @override
  State<MemoryArchiveView> createState() => _MemoryArchiveViewState();
}

class _MemoryArchiveViewState extends State<MemoryArchiveView> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _lens = 'all';
  String _sortMode = 'newest'; // newest, connections, deep, oldest
  int _echoSeed = 0;
  bool _showPulseMatrix = true;

  @override
  void initState() {
    super.initState();
    _applyExternalQueryIfNeeded();
  }

  @override
  void didUpdateWidget(covariant MemoryArchiveView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _applyExternalQueryIfNeeded();
  }

  void _applyExternalQueryIfNeeded() {
    if (widget.externalQuery != null && widget.externalQuery!.isNotEmpty) {
      final q = widget.externalQuery!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _searchCtrl.text = q;
        setState(() => _lens = 'all');
        widget.onConsumedExternalQuery();
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _sortLabel() {
    switch (_sortMode) {
      case 'connections':
        return 'Связи';
      case 'deep':
        return 'Длина';
      case 'oldest':
        return 'Старые';
      default:
        return 'Новые';
    }
  }

  void _showSortPickerSheet(BuildContext context, CosmicAtmosphere atm) {
    HapticFeedback.selectionClick();
    const options = [
      ('newest', 'Сначала новые', 'Свежие записи наверху'),
      ('connections', 'По количеству связей', 'Самые «узловые» записи из твоего графа наверху'),
      ('deep', 'Самые подробные', 'Сначала длинные размышления и итоги дней'),
      ('oldest', 'Сначала старые', 'Хронология с самых первых записей'),
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: ColorValue.nebula,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: cAlpha(ColorValue.border, 0.7)),
          ),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: cAlpha(ColorValue.mist, 0.35),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Как отсортировать записи',
                  style: TextStyle(
                    color: ColorValue.starlight,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                for (final (id, title, sub) in options)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _sortMode = id);
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        decoration: BoxDecoration(
                          color: _sortMode == id ? cAlpha(atm.primary, 0.16) : ColorValue.glass,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _sortMode == id
                                ? atm.primary
                                : cAlpha(ColorValue.border, 0.45),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      color: ColorValue.starlight,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    sub,
                                    style: const TextStyle(color: ColorValue.mist, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            if (_sortMode == id)
                              Icon(Icons.check_circle_rounded, color: atm.primary, size: 19),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = DiaryStore.instance;
    final atm = store.atmosphere;
    final query = _searchCtrl.text.trim();
    final qLower = query.toLowerCase();

    final scores = <String, int>{
      for (final e in store.entries) e.id: store.connectionScore(e),
    };

    var results = store.entries.where((e) {
      if (_lens == 'pinned' && !e.isPinned) return false;
      if (_lens != 'all' && _lens != 'pinned' && e.kind != _lens) return false;
      if (qLower.isNotEmpty) {
        final inText = e.text.toLowerCase().contains(qLower);
        final inDate = e.date.contains(qLower) ||
            DateHelper.humanDateSubtitle(e.date).toLowerCase().contains(qLower);
        return inText || inDate;
      }
      return true;
    }).toList();

    results.sort((a, b) {
      switch (_sortMode) {
        case 'connections':
          final cmp = (scores[b.id] ?? 0).compareTo(scores[a.id] ?? 0);
          return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
        case 'deep':
          final cmp = b.text.length.compareTo(a.text.length);
          return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
        case 'oldest':
          return a.createdAt.compareTo(b.createdAt);
        default:
          return b.createdAt.compareTo(a.createdAt);
      }
    });

    ThoughtEntry? echoEntry;
    if (query.isEmpty && store.entries.length >= 3) {
      final pool = store.entries
          .where((e) => e.isPinned || e.kind == ThoughtKind.insight || e.kind == ThoughtKind.idea)
          .toList();
      final sourcePool = pool.isNotEmpty ? pool : store.entries;
      echoEntry = sourcePool[_echoSeed % sourcePool.length];
    }

    final topTags = store.allKnownTags().take(6).toList();
    final topTopics = store.allKnownWikiTopics().take(5).toList();

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Память',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: ColorValue.starlight,
                          fontSize: 23,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        store.triggerHaptic();
                        setState(() => _showPulseMatrix = !_showPulseMatrix);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: _showPulseMatrix
                              ? cAlpha(atm.primary, 0.14)
                              : store.visualConfig.glassBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _showPulseMatrix
                                ? cAlpha(atm.primary, 0.45)
                                : cAlpha(ColorValue.border, 0.55),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_view_month_rounded,
                              size: 14,
                              color: _showPulseMatrix ? atm.primary : ColorValue.mist,
                            ),
                            const SizedBox(width: 5),
                            const Text(
                              'Ритм',
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(color: ColorValue.softText, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    GestureDetector(
                      onTap: () => _showSortPickerSheet(context, atm),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: store.visualConfig.glassBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: cAlpha(ColorValue.border, 0.55)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.sort_rounded, size: 15, color: atm.primary),
                            const SizedBox(width: 4),
                            Text(
                              _sortLabel(),
                              maxLines: 1,
                              softWrap: false,
                              style: const TextStyle(
                                color: ColorValue.starlight,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const Icon(Icons.arrow_drop_down_rounded, size: 16, color: ColorValue.mist),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                Container(
                  decoration: BoxDecoration(
                    color: ColorValue.glass,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: cAlpha(ColorValue.border, 0.6)),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(color: ColorValue.starlight, fontSize: 14.5),
                    decoration: InputDecoration(
                      hintText: 'Поиск по словам, #тегам, [[темам]] или дате…',
                      hintStyle: const TextStyle(color: ColorValue.mist, fontSize: 13.5),
                      prefixIcon: const Icon(Icons.search_rounded, color: ColorValue.mist, size: 20),
                      suffixIcon: query.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close_rounded, color: ColorValue.mist, size: 18),
                            ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Фильтры по типам записей
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: [
                for (final (id, title) in [
                  ('all', 'Все (${store.entries.length})'),
                  ('pinned', '★ Важное'),
                  (ThoughtKind.summary, 'Итоги дней'),
                  (ThoughtKind.idea, 'Идеи'),
                  (ThoughtKind.insight, 'Инсайты'),
                  (ThoughtKind.info, 'Инфо и ссылки'),
                  (ThoughtKind.mood, 'Состояния'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _lens = id);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _lens == id ? cAlpha(atm.primary, 0.17) : ColorValue.glass,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: _lens == id
                                ? cAlpha(atm.primary, 0.65)
                                : cAlpha(ColorValue.border, 0.45),
                          ),
                        ),
                        child: Text(
                          title,
                          style: TextStyle(
                            color: _lens == id ? ColorValue.starlight : ColorValue.mist,
                            fontSize: 12.2,
                            fontWeight: _lens == id ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                18,
                4,
                18,
                MediaQuery.of(context).padding.bottom + 86,
              ),
              children: [
                if (_showPulseMatrix && query.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _MindPulseMatrixCard(
                      atmosphere: atm,
                      onSelectDay: widget.onOpenDayInStream,
                    ),
                  ),

                if (query.isEmpty && (topTopics.isNotEmpty || topTags.isNotEmpty))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final topic in topTopics)
                          GestureDetector(
                            onTap: () {
                              _searchCtrl.text = topic;
                              setState(() {});
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: cAlpha(atm.primary, 0.1),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: cAlpha(atm.primary, 0.32)),
                              ),
                              child: Text(
                                '◆ $topic',
                                style: TextStyle(color: atm.primary, fontSize: 11.8),
                              ),
                            ),
                          ),
                        for (final tg in topTags)
                          GestureDetector(
                            onTap: () {
                              _searchCtrl.text = '#$tg';
                              setState(() {});
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: cAlpha(atm.secondary, 0.1),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: cAlpha(atm.secondary, 0.32)),
                              ),
                              child: Text(
                                '#$tg',
                                style: TextStyle(color: atm.secondary, fontSize: 11.8),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                // Понятная карточка «Случайная мысль из прошлого»
                if (echoEntry != null && _lens == 'all')
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            cAlpha(atm.secondary, 0.13),
                            cAlpha(atm.primary, 0.06),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: cAlpha(atm.secondary, 0.36)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.auto_awesome_rounded, size: 15, color: atm.secondary),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Из прошлых записей · ${DateHelper.shortBadge(echoEntry.date)}',
                                  style: TextStyle(
                                    color: atm.secondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _echoSeed++);
                                },
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'Другая',
                                      style: TextStyle(color: ColorValue.mist, fontSize: 11.5),
                                    ),
                                    const SizedBox(width: 3),
                                    const Icon(
                                      Icons.refresh_rounded,
                                      size: 15,
                                      color: ColorValue.mist,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          GestureDetector(
                            onTap: () => widget.onOpenDayInStream(echoEntry!.date),
                            child: Text(
                              echoEntry.text,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: ColorValue.starlight,
                                fontSize: 13.8,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                if (results.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 42),
                    child: Center(
                      child: Text(
                        'По выбранному фильтру записей пока нет',
                        style: TextStyle(color: ColorValue.mist, fontSize: 14),
                      ),
                    ),
                  )
                else
                  for (final item in results)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ArchiveEntryCard(
                        entry: item,
                        atmosphere: atm,
                        score: scores[item.id] ?? 0,
                        highlightQuery: query,
                        onOpenDay: () => widget.onOpenDayInStream(item.date),
                        onOpenGraph: () => widget.onOpenInGraph('entry:${item.id}'),
                        onTapConnections: () => widget.onShowConnectionsBreakdown(item),
                        onTapToken: widget.onOpenTokenSheet,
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

class _MindPulseMatrixCard extends StatelessWidget {
  final CosmicAtmosphere atmosphere;
  final ValueChanged<String> onSelectDay;

  const _MindPulseMatrixCard({
    required this.atmosphere,
    required this.onSelectDay,
  });

  @override
  Widget build(BuildContext context) {
    final store = DiaryStore.instance;
    final countsByDay = <String, int>{};
    for (final e in store.entries) {
      countsByDay[e.date] = (countsByDay[e.date] ?? 0) + 1;
    }

    final today = DateTime.now();
    const totalDays = 70;
    final cells = List.generate(
      totalDays,
      (i) => DateHelper.toIso(today.subtract(Duration(days: totalDays - 1 - i))),
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cAlpha(ColorValue.glass, 0.85),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cAlpha(ColorValue.border, 0.52)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Календарь записей за 70 дней',
                  style: TextStyle(
                    color: ColorValue.starlight,
                    fontSize: 13.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                'Дней с мыслями: ${countsByDay.length}',
                style: const TextStyle(color: ColorValue.mist, fontSize: 11.8),
              ),
            ],
          ),
          const SizedBox(height: 3),
          const Text(
            'Нажми на любую светящуюся клетку, чтобы открыть записи за тот день',
            style: TextStyle(color: ColorValue.mist, fontSize: 11.2),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 76,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(10, (col) {
                return Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(7, (row) {
                    final iso = cells[col * 7 + row];
                    final cnt = countsByDay[iso] ?? 0;
                    final intensity =
                        cnt == 0 ? 0.0 : (cnt == 1 ? 0.35 : (cnt == 2 ? 0.62 : 0.95));
                    return GestureDetector(
                      onTap: () => onSelectDay(iso),
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: cnt == 0
                              ? cAlpha(ColorValue.border, 0.32)
                              : cAlpha(atmosphere.primary, intensity),
                          borderRadius: BorderRadius.circular(2.8),
                        ),
                      ),
                    );
                  }),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchiveEntryCard extends StatelessWidget {
  final ThoughtEntry entry;
  final CosmicAtmosphere atmosphere;
  final int score;
  final String highlightQuery;
  final VoidCallback onOpenDay;
  final VoidCallback onOpenGraph;
  final VoidCallback onTapConnections;
  final void Function(InlineTokenType, String) onTapToken;

  const _ArchiveEntryCard({
    required this.entry,
    required this.atmosphere,
    required this.score,
    required this.highlightQuery,
    required this.onOpenDay,
    required this.onOpenGraph,
    required this.onTapConnections,
    required this.onTapToken,
  });

  @override
  Widget build(BuildContext context) {
    final accent = ThoughtKind.color(entry.kind, atmosphere);
    final visual = DiaryStore.instance.visualConfig;

    return InkWell(
      borderRadius: BorderRadius.circular(visual.cardRadius),
      onTap: onOpenDay,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cAlpha(visual.glassBg, 0.90),
          borderRadius: BorderRadius.circular(visual.cardRadius),
          border: Border.all(
            color: entry.kind == ThoughtKind.summary
                ? cAlpha(ThoughtKind.color(ThoughtKind.summary, atmosphere), 0.42)
                : cAlpha(ColorValue.border, 0.5),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    '${DateHelper.shortBadge(entry.date)} · ${entry.time} · ${ThoughtKind.label(entry.kind)}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: ColorValue.mist, fontSize: 12),
                  ),
                ),
                if (entry.isPinned) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.star_rounded, size: 14, color: ColorValue.amber),
                ],
                if (score > 0) ...[
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: onTapConnections,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: cAlpha(ColorValue.mint, 0.12),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        ruConnectionsWord(score),
                        style: const TextStyle(
                          color: ColorValue.mint,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: onOpenGraph,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: cAlpha(atmosphere.primary, 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      'На граф →',
                      style: TextStyle(
                        color: atmosphere.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            RichThoughtText(
              text: entry.text,
              atmosphere: atmosphere,
              onTapToken: onTapToken,
              highlightQuery: highlightQuery,
            ),
          ],
        ),
      ),
    );
  }
}
