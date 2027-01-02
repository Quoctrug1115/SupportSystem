/// What the API sends, as Dart classes. Names and values are the same as in the web app.
library;

typedef Json = Map<String, dynamic>;

List<T> _list<T>(dynamic items, T Function(Json) read) => [for (final item in items as List) read(item as Json)];

enum Level { high, uncertain, low, insufficient }

enum Language { en, vi, unknown }

enum Label { ham, spam }

enum ModelKey { nb, logreg, svm }

enum Decision { pending, safe, spam, checking }

enum Recommendation {
  noAction('no_action'),
  review('review'),
  verifySource('verify_source'),
  caution('caution'),
  cautionVerify('caution_verify');

  const Recommendation(this.code);
  final String code;

  static Recommendation of(dynamic code) => values.firstWhere((r) => r.code == code);
}

enum Role {
  viewer,
  analyst,
  admin;

  /// True for this role and every role above it. The API checks this again for every request.
  bool can(Role needed) => index >= needed.index;
}

class User {
  User.fromJson(Json json) : username = json['username'], name = json['name'], role = Role.values.byName(json['role']);
  final String username;
  final String name;
  final Role role;
}

/// A part of the message text. Dart strings and the API both count UTF-16 units.
typedef Span = ({int start, int end});

List<Span> _spans(dynamic items) => _list(items, (json) => (start: json['start'] as int, end: json['end'] as int));

/// A text that the API sends in every language.
class Bilingual {
  Bilingual.fromJson(Json json) : _texts = json.cast();
  final Map<String, String> _texts;
  String operator [](String language) => _texts[language] ?? _texts['en']!;
}

class Phrase {
  Phrase.fromJson(Json json) : text = json['text'], weight = (json['weight'] as num).toDouble(), spans = _spans(json['spans']);
  final String text;
  final double weight;
  final List<Span> spans;
}

class Sign {
  Sign.fromJson(Json json)
    : id = json['id'],
      weight = json['weight'],
      title = Bilingual.fromJson(json['title']),
      reason = Bilingual.fromJson(json['reason']),
      spans = _spans(json['spans']);
  final String id;
  final int weight;
  final Bilingual title;
  final Bilingual reason;
  final List<Span> spans;
}

class Versions {
  Versions.fromJson(Json json) : model = ModelKey.values.byName(json['model']), modelVersion = json['model_version'], rules = json['ruleset_version'];
  final ModelKey model;
  final String modelVersion;
  final String rules;
}

/// The result for one message. The spam score and the warning signs are separate on purpose.
class Analysis {
  Analysis.fromJson(Json json)
    : text = json['text'],
      language = Language.values.byName(json['language']),
      level = Level.values.byName(json['spam']['level']),
      score = json['spam']['score'],
      whyInsufficient = json['spam']['why_insufficient'],
      phrases = _list(json['spam']['phrases'], Phrase.fromJson),
      scores = {
        for (final key in ModelKey.values)
          if (json['spam']['scores'][key.name] case final int score) key: score,
      },
      warned = json['warnings']['active'],
      points = json['warnings']['points'],
      warningFrom = json['warnings']['warning_from'],
      signs = _list(json['warnings']['signs'], Sign.fromJson),
      recommendation = Recommendation.of(json['recommendation']['id']),
      recommendationTitle = Bilingual.fromJson(json['recommendation']['title']),
      _advice = (json['recommendation']['advice'] as Json).cast(),
      low = (json['low'] as num).toDouble(),
      high = (json['high'] as num).toDouble(),
      versions = Versions.fromJson(json['versions']);

  final String? text; // null after "Clear message"
  final Language language;
  final Level level;
  final int? score; // null when there is not enough evidence
  final String? whyInsufficient;
  final List<Phrase> phrases;
  final Map<ModelKey, int> scores;
  final bool warned;
  final int points;
  final int warningFrom;
  final List<Sign> signs;
  final Recommendation recommendation;
  final Bilingual recommendationTitle;
  final Map<String, List<dynamic>> _advice;
  final double low;
  final double high;
  final Versions versions;

  List<String> advice(String language) => (_advice[language] ?? _advice['en']!).cast();
}

class Sample {
  Sample.fromJson(Json json)
    : id = json['id'],
      title = json['title'],
      text = json['text'],
      madeUp = json['source'] == 'made_up',
      inDemo = json['scenario'] != null,
      messageId = json['msg_id'],
      label = json['label'] == null ? null : Label.values.byName(json['label']);
  final String id;
  final String title;
  final String text;
  final bool madeUp;
  final bool inDemo;
  final String? messageId;
  final Label? label;
}

class Case {
  Case.fromJson(Json json)
    : id = json['id'],
      code = json['code'],
      createdAt = DateTime.parse(json['created_at']).toLocal(),
      text = json['text'],
      level = Level.values.byName(json['level']),
      score = json['score'],
      warned = json['warned'],
      recommendation = Recommendation.of(json['recommendation']),
      decision = Decision.values.byName(json['decision']),
      note = json['note'] ?? '',
      runCode = json['run_code'],
      madeUp = json['made_up'],
      analysis = json['analysis'] == null ? null : Analysis.fromJson(json['analysis']);
  final int id;
  final String code;
  final DateTime createdAt;
  final String? text;
  final Level level;
  final int? score;
  final bool warned;
  final Recommendation recommendation;
  final Decision decision;
  final String note;
  final String? runCode;
  final bool madeUp;
  final Analysis? analysis; // only when one case is loaded, not in lists
}

class CaseSummary {
  CaseSummary.fromJson(Json json) : total = json['total'], pending = json['pending'], warnings = json['scam_warnings'];
  final int total;
  final int pending;
  final int warnings;
}

class RunSettings {
  RunSettings.fromJson(Json json)
    : seed = json['seed'],
      size = json['size'],
      spamRate = json['spam_rate'],
      model = ModelKey.values.byName(json['model']),
      low = (json['low'] as num).toDouble(),
      high = (json['high'] as num).toDouble(),
      costs = json['costs'];

  const RunSettings._(this.seed, this.size, this.spamRate, this.model, this.low, this.high, this.costs);

  final int seed;
  final int size;
  final num spamRate;
  final ModelKey model;
  final double low;
  final double high;
  final Json costs;

  RunSettings change({ModelKey? model, double? low, double? high}) => RunSettings._(seed, size, spamRate, model ?? this.model, low ?? this.low, high ?? this.high, costs);

  Json toJson() => {'seed': seed, 'size': size, 'spam_rate': spamRate, 'model': model.name, 'low': low, 'high': high, 'costs': costs};

  bool sameAs(RunSettings other) => model == other.model && low == other.low && high == other.high;
}

class RunSummary {
  RunSummary.fromJson(Json json)
    : messages = json['messages'],
      spamCaught = json['spam_caught'],
      missedSpam = json['missed_spam'],
      falseAlarms = json['false_alarms'],
      needsReview = json['needs_review'],
      scamWarnings = json['scam_warnings'];
  final int messages;
  final int spamCaught;
  final int missedSpam;
  final int falseAlarms;
  final int needsReview;
  final int scamWarnings;
}

class Run {
  Run.fromJson(Json json)
    : id = json['id'],
      code = json['code'],
      owner = json['owner'],
      mine = json['mine'],
      settings = RunSettings.fromJson(json['settings']),
      versions = Versions.fromJson(json['versions']),
      summary = RunSummary.fromJson(json['summary']),
      fingerprint = json['fingerprint'],
      note = json['note'] ?? '';
  final int id;
  final String code;
  final String? owner; // null for the demo run
  final bool mine;
  final RunSettings settings;
  final Versions versions;
  final RunSummary summary;
  final String fingerprint;
  final String note;
}

class RunItem {
  RunItem.fromJson(Json json)
    : position = json['position'],
      atSeconds = json['at_seconds'],
      messageId = json['msg_id'],
      text = json['text'],
      label = Label.values.byName(json['label']),
      level = Level.values.byName(json['level']),
      score = json['score'],
      warned = json['warned'],
      recommendation = Recommendation.of(json['recommendation']);
  final int position;
  final int atSeconds;
  final String messageId;
  final String text;
  final Label label;
  final Level level;
  final int? score;
  final bool warned;
  final Recommendation recommendation;

  bool get needsReview => level == Level.uncertain || level == Level.insufficient;
}

typedef Outcome = ({Level level, int? score});

class Difference {
  Difference.fromJson(Json json) : position = json['position'], messageId = json['msg_id'], label = Label.values.byName(json['label']), before = _outcome(json['a']), after = _outcome(json['b']);
  final int position;
  final String messageId;
  final Label label;
  final Outcome before;
  final Outcome after;

  static Outcome _outcome(dynamic json) => (level: Level.values.byName(json['level']), score: json['score'] as int?);
}

class Comparison {
  Comparison.fromJson(Json json)
    : before = Run.fromJson(json['a']),
      after = Run.fromJson(json['b']),
      costBefore = (json['cost_a'] as num).toDouble(),
      costAfter = (json['cost_b'] as num).toDouble(),
      differences = _list(json['differences'], Difference.fromJson);
  final Run before;
  final Run after;
  final double costBefore;
  final double costAfter;
  final List<Difference> differences;
}

class Device {
  Device.fromJson(Json json) : id = json['id'], client = json['client'], since = DateTime.parse(json['created_at']).toLocal(), current = json['current'];
  final String id;
  final String client;
  final DateTime since;
  final bool current;
}

class Paged<T> {
  Paged.fromJson(Json json, T Function(Json) read) : items = _list(json['items'], read), total = json['total'];
  final List<T> items;
  final int total;
}
