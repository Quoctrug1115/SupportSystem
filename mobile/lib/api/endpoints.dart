/// One function for each thing the app asks the API to do.
library;

import 'client.dart';
import 'models.dart';

/// What to analyze or save: typed text, a prepared sample, or a message of a run.
typedef Source = Json;

extension Endpoints on Api {
  Future<List<Sample>> samples() async => [for (final item in await get('/samples') as List) Sample.fromJson(item)];

  Future<Analysis> analyze(Source source) async => Analysis.fromJson(await post('/analyze', source));

  // Cases

  Future<Paged<Case>> cases({Level? level, bool? warned, Decision? decision, int page = 1}) async =>
      Paged.fromJson(await get('/cases', {'level': level?.name, 'warned': warned, 'decision': decision?.name, 'page': page, 'page_size': 50}), Case.fromJson);

  Future<CaseSummary> caseSummary() async => CaseSummary.fromJson(await get('/cases/summary'));

  Future<Case> caseById(int id) async => Case.fromJson(await get('/cases/$id'));

  Future<Case> saveCase(Source source, Decision decision, String note) => _changeCase(post('/cases', {...source, 'decision': decision.name, 'note': note.isEmpty ? null : note}));

  Future<Case> updateCase(int id, Decision decision, String note) => _changeCase(patch('/cases/$id', {'decision': decision.name, 'note': note.isEmpty ? null : note}));

  Future<Case> clearCase(int id) => _changeCase(post('/cases/$id/clear'));

  Future<Case> _changeCase(Future<dynamic> request) async {
    final changed = Case.fromJson(await request);
    casesChanged();
    return changed;
  }

  Future<void> deleteCase(int id) async {
    await delete('/cases/$id');
    casesChanged();
  }

  // Simulation runs

  Future<List<Run>> runs() async => Paged.fromJson(await get('/runs', {'page_size': 50}), Run.fromJson).items;

  Future<Run> demoRun() async => Paged.fromJson(await get('/runs', {'owner': 'demo'}), Run.fromJson).items.first;

  Future<List<RunItem>> runItems(int run) async => Paged.fromJson(await get('/runs/$run/items', {'page_size': 1000}), RunItem.fromJson).items;

  Future<Analysis> runItemAnalysis(int run, int position) async => Analysis.fromJson((await get('/runs/$run/items/$position'))['analysis']);

  Future<Run> startRun(RunSettings settings, {required int parent}) async => Run.fromJson(await post('/runs', {...settings.toJson(), 'parent_id': parent}));

  Future<Comparison> compare(int before, int after) async => Comparison.fromJson(await get('/runs/compare', {'a': before, 'b': after}));

  Future<Run> saveRunNote(int run, String note) async => Run.fromJson(await patch('/runs/$run', {'note': note}));

  // Account

  Future<List<Device>> devices() async => [for (final item in await get('/auth/sessions') as List) Device.fromJson(item)];

  Future<void> signOutDevice(String id) => delete('/auth/sessions/$id');

  Future<({int cases, int runs})> deleteMyData() async {
    final deleted = await post('/reset');
    casesChanged();
    return (cases: deleted['cases'] as int, runs: deleted['runs'] as int);
  }
}
