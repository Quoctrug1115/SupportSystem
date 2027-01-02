/// Answers like the API, without a network.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

typedef Answer = (int status, Object? body);

class FakeServer {
  FakeServer([this.answers = const {}]);

  /// "GET /samples" and its answer. A function is called for every request.
  final Map<String, Object> answers;
  final requests = <http.Request>[];

  List<String> get paths => [for (final request in requests) _path(request)];
  String _path(http.Request request) => '${request.method} ${request.url.path.replaceFirst('/api/v1', '')}';

  http.Client get client => MockClient((request) async {
    requests.add(request);
    final answer = answers[_path(request)];
    final (status, body) = switch (answer) {
      final Answer Function(http.Request) make => make(request),
      null => (404, {'code': 'not_found', 'detail': 'No answer for ${_path(request)}'}),
      final body => (200, body),
    };
    return http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});
  });
}

Map<String, Object?> token(String access, String refresh, {int seconds = 900, String role = 'viewer'}) => {
  'access_token': access,
  'refresh_token': refresh,
  'expires_in': seconds,
  'user': {'username': role, 'name': 'Demo $role', 'role': role},
};

Map<String, String> both(String en) => {'en': en, 'vi': '$en (vi)'};

Map<String, Object?> analysisJson({
  String? text = '😀 Claim your free prize now',
  String level = 'high',
  int? score = 97,
  String? why,
  bool phrases = true,
}) => {
  'text': text,
  'language': 'en',
  'spam': {
    'level': level,
    'score': score,
    'why_insufficient': why,
    'phrases': [
      if (phrases) ...[
        {'text': 'free prize', 'weight': 2.0, 'spans': [if (text != null) {'start': 14, 'end': 24}]},
        {'text': 'now', 'weight': -0.5, 'spans': [if (text != null) {'start': 25, 'end': 28}]},
      ],
    ],
    'scores': {if (score != null) ...{'nb': 96, 'logreg': score, 'svm': 95}},
  },
  'warnings': {
    'active': true,
    'points': 3,
    'warning_from': 3,
    'signs': [
      {'id': 'prize', 'weight': 3, 'title': both('Promises a prize'), 'reason': both('You cannot win.'), 'spans': [if (text != null) {'start': 3, 'end': 24}]},
    ],
  },
  'recommendation': {'id': 'caution_verify', 'title': both('Caution: check the source'), 'advice': {'en': ['Do not reply.'], 'vi': <String>[]}},
  'low': 0.1,
  'high': 0.9,
  'versions': {'model': 'logreg', 'model_version': 'v1', 'dataset_version': 'uci-sms-v1', 'ruleset_version': 'v1'},
};

/// Run 1 is the demo run. The others belong to the user.
Map<String, Object?> runJson({int id = 1, Object high = 0.9}) => {
  'id': id,
  'code': 'RUN-00$id',
  'owner': id == 1 ? null : 'Demo Analyst',
  'mine': id != 1,
  'settings': {'seed': 42, 'size': 3, 'spam_rate': 0.12, 'model': 'logreg', 'low': 0.1, 'high': high, 'costs': {'missed_spam': 10, 'false_alarm': 10, 'manual_review': 1}},
  'versions': {'model': 'logreg', 'model_version': 'v1', 'dataset_version': 'uci-sms-v1', 'ruleset_version': 'v1'},
  'summary': {'messages': 3, 'spam_caught': 1, 'missed_spam': 0, 'false_alarms': 0, 'needs_review': 1, 'scam_warnings': 1},
  'fingerprint': 'abc',
  'note': null,
};

Map<String, Object?> itemJson(int position, String level, int? score, {bool warned = false, String label = 'ham'}) => {
  'position': position,
  'at_seconds': 600 * (position + 1),
  'msg_id': 'UCI-000$position',
  'text': 'Message number $position',
  'label': label,
  'level': level,
  'score': score,
  'warned': warned,
  'recommendation': level == 'low' ? 'no_action' : 'review',
};

Map<String, Object?> caseJson({String? text = '😀 Claim your free prize now'}) => {
  'id': 7,
  'code': 'MSG-007',
  'text': text,
  'made_up': false,
  'run_code': null,
  'language': 'en',
  'level': 'high',
  'score': 97,
  'warned': true,
  'recommendation': 'caution_verify',
  'decision': 'pending',
  'note': null,
  'created_at': '2027-01-02T00:00:00Z',
  'updated_at': '2027-01-02T00:00:00Z',
  'analysis': analysisJson(text: text),
};

Map<String, Object?> page(List<Object?> items) => {'items': items, 'total': items.length, 'page': 1, 'page_size': 100};

/// Everything the four tabs load when they open.
Map<String, Object> demo({String role = 'viewer'}) => {
  'POST /auth/login': token('A', 'r1', role: role),
  'GET /samples': <Object>[],
  'GET /runs': page([runJson()]),
  'GET /runs/1/items': page([itemJson(0, 'low', 1), itemJson(1, 'insufficient', null), itemJson(2, 'high', 99, warned: true, label: 'spam')]),
  'GET /runs/1/items/2': {'analysis': analysisJson()},
  'GET /cases': page([]),
  'GET /cases/summary': {'total': 0, 'pending': 0, 'scam_warnings': 0},
  'GET /auth/sessions': [{'id': 'x', 'client': 'mobile', 'created_at': '2027-01-02T00:00:00Z', 'current': true}],
};
