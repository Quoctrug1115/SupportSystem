/// All interface text. To add a language, write a class that `implements Texts` and list it in [LanguageSettings].
/// Rule names and advice come from the API in every language.
library;

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'api/client.dart';
import 'api/models.dart';

/// The chosen language. There is no switch in the app while only one language exists.
class LanguageSettings extends ChangeNotifier {
  static const Map<String, Texts> all = {'en': Texts()};
  String _code = 'en';
  String get code => _code;
  Texts get texts => all[_code]!;

  void change(String code) {
    _code = code;
    notifyListeners();
  }
}

extension ReadTexts on BuildContext {
  /// The texts in the chosen language. Only for use while building a widget.
  Texts get t => watch<LanguageSettings>().texts;
  String get language => watch<LanguageSettings>().code;
}

String _plural(int n, String one, [String? many]) => '$n ${n == 1 ? one : many ?? '${one}s'}';

/// English. Other languages implement the same members.
class Texts {
  const Texts();

  // General
  String get demo => 'DEMO';
  String get retry => 'Try again';
  String get cancel => 'Cancel';
  String get showMore => 'Show more';
  String get home => 'Home';
  String get cases => 'Cases';
  String get replay => 'Replay';
  String get profile => 'Profile';

  /// Codes that are missing here keep the text from the API.
  String problem(Object? error) => switch (error) {
    ApiError(code: 'offline') => 'The server cannot be reached. Check the connection, then try again.',
    ApiError(code: 'certificate') => 'This is a different server, or it has a new certificate. On the sign-in page, choose Change and compare the code again.',
    ApiError(code: 'wrong_login') => 'Wrong username or password.',
    ApiError(code: 'signed_out') => 'Your session has ended. Please sign in again.',
    ApiError(:final detail) when detail.isNotEmpty => detail,
    _ => 'Something went wrong. Try again.',
  };

  // Results
  String level(Level level) => const {Level.high: 'High', Level.uncertain: 'Uncertain', Level.low: 'Low', Level.insufficient: 'Not enough evidence'}[level]!;
  String action(Recommendation action) => const {
    Recommendation.noAction: 'No action',
    Recommendation.review: 'Review',
    Recommendation.verifySource: 'Verify source',
    Recommendation.caution: 'Caution',
    Recommendation.cautionVerify: 'Caution, verify',
  }[action]!;
  String languageName(Language language) => const {Language.en: 'English', Language.vi: 'Vietnamese', Language.unknown: 'Unknown'}[language]!;
  String label(Label label) => const {Label.ham: 'normal', Label.spam: 'spam'}[label]!;
  String model(ModelKey model) => const {ModelKey.nb: 'Naive Bayes', ModelKey.logreg: 'Logistic Regression', ModelKey.svm: 'Linear SVM'}[model]!;
  String decision(Decision decision) => const {Decision.pending: 'Not decided', Decision.safe: 'Safe', Decision.spam: 'Spam', Decision.checking: 'Checking source'}[decision]!;
  String whyInsufficient(String? why) => switch (why) {
    'not_english' => 'The spam model only knows English. The warning signs below still work.',
    'unfamiliar_words' => 'The spam model does not know most of these words.',
    _ => 'There are too few words that the spam model knows.',
  };
  String get spamScore => 'Spam score';
  String scoreMeaning(int score, int low, int high) => 'Spam score $score of 100. Low up to $low, high from $high.';
  String get notVerdict => 'Estimates spam, not fraud. Not a verdict.';
  String get influences => 'What moved the score most';
  String get towardsNormal => 'Normal';
  String get towardsSpam => 'Spam';
  String influence(String phrase, bool spam) => '$phrase pushes towards ${spam ? 'spam' : 'normal'}';
  String get warningSigns => 'Scam warning signs';
  String get warning => 'Warning';
  String points(int points, int from) => '${_plural(points, 'point')}. A warning needs $from.';
  String get noSigns => 'None of the known signs were found.';
  String get belowWarning => 'These signs alone are too weak for a warning.';
  String get whatToDo => 'What to do';
  String get legendSpam => 'raised the spam score';
  String get legendSign => 'matched a warning sign';
  String get textCleared => 'The message text was cleared. The result stays.';
  String get evidence => 'Evidence';
  String get messageLanguage => 'Language';
  String get targetLabel => 'Target label';
  String get spamNotFraud => 'Spam, not fraud';
  String get modelVersion => 'Model';
  String get rulesVersion => 'Warning rules';
  String get runId => 'Run ID';

  // Sign in
  String get signIn => 'Sign in';
  String get signInText => 'MessageSafe screens messages for spam and warns about signs of a scam.';
  String get username => 'Username';
  String get password => 'Password';
  String get accounts => 'Demo accounts: viewer, analyst, admin.';
  String get server => 'Server';
  String get change => 'Change';
  String get serverTitle => 'Server address';
  String get serverHelp => 'Use https. Only localhost may use http, for a phone connected by USB.';
  String get serverUnsafe => 'This address does not start with https.';
  String get encrypted => 'Encrypted';
  String isEncrypted(bool yes) => yes ? 'Yes, https' : 'No, USB cable only';
  String get certificateTitle => 'Compare the code';
  String get certificateText => 'In the web app, on the computer that runs MessageSafe, open the page Privacy. Continue only if it shows this code:';
  String get certificateSame => 'It is the same';
  String get save => 'Save';

  // Home
  String get checkMessage => 'Check a message';
  String get messages => 'Messages';
  String get spamSignals => 'Spam signals';
  String get needsReview => 'Needs review';
  String get scamWarnings => 'Scam warnings';
  String demoSession(String run) => 'Demo session $run, prepared messages only';
  String get pickOrPaste => 'Select or paste a sample';
  String get messageHint => 'Sample text: claim a prize';
  String get analyze => 'Analyze sample';
  String get notStored => 'Checked on the project server. Not stored, not sent to anyone.';
  String get moreSamples => 'More samples';
  String get yourMessage => 'Your message';
  String get notSaved => 'Not saved';
  String get madeUp => 'Made up for this demo, never used for any metric';
  String fromUci(String? id, String label) => '${id == null ? 'Real message from UCI' : '$id from UCI'}, labelled $label';
  String get reviewList => 'Review list';
  String get needsAttention => 'Needs attention';
  String get allMessages => 'All messages';
  String get filter => 'Filter';
  String get noMatch => 'Nothing matches this filter.';

  // Review of one message
  String get caseReview => 'Case review';
  String get yourDecision => 'Your decision';
  String get decisionNote => 'Decision note';
  String get noteHint => 'Add a reason before saving';
  String get masked => 'Phone numbers, links, emails, codes and most passwords are masked before saving. Names and home addresses are not, so remove them yourself.';
  String get saveCase => 'Save case';
  String savedAs(String code) => 'Saved as $code.';
  String get saveChanges => 'Save changes';
  String updated(String code) => '$code updated.';
  String get clearMessage => 'Clear message';
  String get clearTitle => 'Clear the message text?';
  String get clearText => 'The text and the marked phrases are deleted for good. The score, your decision and your note stay.';
  String get deleteCase => 'Delete case';
  String deleteTitle(String code) => 'Delete $code?';
  String get deleteText => 'The whole case is deleted for good.';
  String deleted(String code) => '$code deleted.';

  // Cases
  String caseSummary(int total, int pending, int warnings) => '${_plural(total, 'case')}, $pending without a decision, $warnings with a scam warning.';
  String get noCases => 'No saved cases yet. Analyze a message and choose “Save case”.';
  String get anyScore => 'Any score';
  String get anyDecision => 'Any decision';
  String get onlyWarnings => 'Scam warning';
  String get clearedShort => 'Text cleared';

  // Replay
  String get run => 'Run';
  String runName(String code, String? owner) => owner == null ? '$code, demo run' : '$code, by $owner';
  String get play => 'Play';
  String get pause => 'Pause';
  String simulatedTime(String time) => 'Simulated time $time';
  String get timeline => 'Messages by arrival time and score';
  String get timelineHelp => 'Tap a dot to see why it got its score. Pinch to zoom in.';
  String timelineMeaning(int shown, int total) => 'Chart with $shown of $total messages. The list below shows the newest ones.';
  String get dotNormal => 'Labelled normal';
  String get dotSpam => 'Labelled spam';
  String get greyStrip => 'Grey strip: no score, not enough evidence.';
  String get simulatedHours => 'Simulated hours';
  String get newest => 'Newest messages';
  String get nothingYet => 'No messages yet.';
  String get tryOther => 'Try other settings';
  String get modelName => 'Model';
  String thresholds(int low, int high) => 'Low up to $low, high from $high';
  String get thresholdLow => 'Low threshold';
  String get thresholdHigh => 'High threshold';
  String get runAgain => 'Run again';
  String get sameMessages => 'The server checks the same messages with the new settings.';
  String get needsAnalyst => 'Running a simulation needs the analyst role. You can still replay existing runs.';
  String compared(String after, String before) => '$after compared with $before';
  String get spamCaught => 'Spam caught';
  String get missedSpam => 'Missed spam';
  String get falseAlarms => 'False alarms';
  String get toReview => 'To review';
  String get costPerMessage => 'Cost per message';
  String get difference => 'Change';
  String changedMessages(int n) => n == 1 ? '1 message changed' : '$n messages changed';
  String get nothingChanged => 'Every message gets the same result in both runs.';
  String get runNote => 'Note';
  String get runNoteHint => 'What did you learn from this run?';
  String get saveNote => 'Save note';
  String noteSaved(String code) => 'Note saved for $code.';
  String runFacts(String model, int low, int high, int seed, String version, String rules) => '$model, thresholds $low and $high, seed $seed, model $version, rules $rules.';

  // Profile
  String get roleName => 'Role';
  String role(Role role) => const {Role.viewer: 'Viewer', Role.analyst: 'Analyst', Role.admin: 'Admin'}[role]!;
  String get signOut => 'Sign out';
  String get devices => 'Where you are signed in';
  String client(String client) => const {'web': 'Web browser', 'mobile': 'Mobile app', 'docs': 'API page'}[client] ?? client;
  String since(String date) => 'Since $date';
  String get thisDevice => 'This device';
  String get privacy => 'Privacy';
  List<String> get privacyFacts => const [
    'This app does not ask for access to your SMS. It never sends messages and never calls numbers.',
    'Analyzing a message does not store it. “Save case” does, after masking phone numbers, links, emails, codes and most passwords.',
    'Names, home addresses and some passwords are not recognized. Remove them before you save.',
    '“Clear message” deletes the text of a case. “Delete case” deletes everything about it.',
    'Nobody else can see your saved cases, not even an admin.',
  ];
  String get yourData => 'Your data';
  String get deleteData => 'Delete my data';
  String get deleteDataTitle => 'Delete your data?';
  String get deleteDataText => 'This deletes your saved cases and your simulation runs, here and in the web app. It cannot be undone.';
  String dataDeleted(int cases, int runs) => 'Deleted ${_plural(cases, 'case')} and ${_plural(runs, 'run')}.';
}
