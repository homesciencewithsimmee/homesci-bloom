import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'animations.dart';
import 'app_strings_and_notifications.dart';
import 'auth_and_batch_screens.dart';
import 'lecture_screen.dart';
import 'models_and_data.dart';
import 'remote_app_config.dart';

// Displays any brand-new Custom Tab you create inside Simmee Teacher!
class CustomRemoteTabPage extends StatelessWidget {
  final CustomTabItem tab;
  final bool standalone;

  const CustomRemoteTabPage({
    super.key,
    required this.tab,
    this.standalone = false,
  });

  @override
  Widget build(BuildContext context) {
    final cfg = ConfigScope.of(context);
    final hi = SessionScope.of(context).isHindi;
    final body = NotesTab(
      notesEn: tab.contentEn,
      notesHi: tab.contentHi.isNotEmpty ? tab.contentHi : tab.contentEn,
      accentColor: cfg.primaryColor,
    );
    if (!standalone) return body;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: cfg.primaryColor,
        foregroundColor: Colors.white,
        title: Text(tab.titleFor(hi)),
      ),
      body: SafeArea(top: false, child: body),
    );
  }
}

class CompleteSyllabusScreen extends StatelessWidget {
  const CompleteSyllabusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cfg = ConfigScope.of(context);
    final hi = SessionScope.of(context).isHindi;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: cfg.primaryColor,
        foregroundColor: Colors.white,
        title: Text(AppStrings.t('syllabus', hi)),
      ),
      body: SafeArea(
        top: false,
        child: ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: app.units.length,
          itemBuilder: (_, idx) {
            final unit = app.units[idx];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ExpansionTile(
                leading: CircleAvatar(
                  backgroundColor: unit.color,
                  child: Icon(unit.icon, color: Colors.white, size: 19),
                ),
                title: Text(
                  '${unit.romanNumeral}: ${unit.titleFor(hi)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                children: unit.subTopics.map((sub) {
                  final done = app.isCompleted(sub.id);
                  return ListTile(
                    dense: true,
                    leading: Text(
                      sub.code,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: unit.color,
                      ),
                    ),
                    title: Text(sub.titleFor(hi)),
                    subtitle: Text(
                      sub.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    trailing: Icon(
                      done
                          ? Icons.check_circle_rounded
                          : Icons.play_circle_outline_rounded,
                      color: done ? Colors.green : unit.color,
                    ),
                    onTap: () => Navigator.push(
                      context,
                      FloralPageRoute(
                        page: LecturePlayerScreen(unit: unit, subTopic: sub),
                      ),
                    ),
                  );
                }).toList(),
              ),
            );
          },
        ),
      ),
    );
  }
}

class SavedAndMistakesScreen extends StatelessWidget {
  const SavedAndMistakesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cfg = ConfigScope.of(context);
    final hi = SessionScope.of(context).isHindi;
    final savedPairs = <(SyllabusUnit, SubTopic)>[];
    for (final u in app.units) {
      for (final s in u.subTopics) {
        if (app.isBookmarked(s.id)) savedPairs.add((u, s));
      }
    }
    final mistakes = app.allMistakeQuestions;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: cfg.primaryColor,
          foregroundColor: Colors.white,
          title: Text(AppStrings.t('mistakes', hi)),
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.amberAccent,
            tabs: [
              Tab(text: '${hi ? "गलतियाँ" : "Mistakes"} (${mistakes.length})'),
              Tab(text: '${hi ? "सेव" : "Saved"} (${savedPairs.length})'),
              Tab(text: '${hi ? "संदेह" : "Doubts"} (${app.doubts.length})'),
            ],
          ),
        ),
        body: SafeArea(
          top: false,
          child: TabBarView(
            children: [
              mistakes.isEmpty
                  ? Center(
                      child: Text(
                        hi ? 'कोई गलती सेव नहीं है 🌸' : 'No mistakes logged yet 🌸',
                      ),
                    )
                  : PyqTab(
                      questions: mistakes,
                      accentColor: cfg.secondaryColor,
                      isMistakeMode: true,
                    ),
              savedPairs.isEmpty
                  ? Center(
                      child: Text(
                        hi ? 'कोई सेव टॉपिक नहीं है ✨' : 'No bookmarked topics yet ✨',
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: savedPairs.length,
                      itemBuilder: (_, i) {
                        final pair = savedPairs[i];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: pair.$1.color,
                              child: Text(
                                pair.$2.code,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            title: Text(
                              pair.$2.titleFor(hi),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(pair.$1.romanNumeral),
                            trailing: const Icon(Icons.play_arrow_rounded),
                            onTap: () => Navigator.push(
                              context,
                              FloralPageRoute(
                                page: LecturePlayerScreen(
                                  unit: pair.$1,
                                  subTopic: pair.$2,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
              app.doubts.isEmpty
                  ? Center(
                      child: Text(
                        hi
                            ? 'वीडियो के नीचे से संदेह पूछें 🌸'
                            : 'Ask doubts from below any lecture video 🌸',
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: app.doubts.length,
                      itemBuilder: (_, idx) {
                        final d = app.doubts[idx];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            title: Text(
                              d.topicTag,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: cfg.primaryColor,
                              ),
                            ),
                            subtitle: Text('${d.questionText}\n(${d.date})'),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.check_circle_outline,
                                color: Colors.green,
                              ),
                              onPressed: () => app.removeDoubt(idx),
                            ),
                          ),
                        );
                      },
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

class DailyQuizScreen extends StatelessWidget {
  const DailyQuizScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cfg = ConfigScope.of(context);
    final allQs = app.units
        .expand((u) => u.subTopics)
        .expand((s) => [...s.mockQuestions, ...s.pyqQuestions])
        .toList();
    final seed = int.parse(
      DateTime.now().toIso8601String().substring(0, 10).replaceAll('-', ''),
    );
    allQs.shuffle(math.Random(seed));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: cfg.secondaryColor,
        foregroundColor: Colors.white,
        title: Text('Daily ${math.min(5, allQs.length)}-Question Sprint'),
      ),
      body: SafeArea(
        top: false,
        child: PracticeMockTab(
          questions: allQs.take(5).toList(),
          accentColor: cfg.secondaryColor,
          title: 'Daily Mixed Home Science Sprint',
          onCompleted: () => app.markDailyQuizDone(),
        ),
      ),
    );
  }
}

class GrandPaper2MockScreen extends StatefulWidget {
  const GrandPaper2MockScreen({super.key});
  @override
  State<GrandPaper2MockScreen> createState() => _GrandPaper2MockScreenState();
}
class _GrandPaper2MockScreenState extends State<GrandPaper2MockScreen> {
  List<QuizQuestion>? _snapshot;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_snapshot != null) return;
    final unique = <String,QuizQuestion>{};
    for (final q in AppScope.of(context).units.expand((u) => u.subTopics)
        .expand((s) => [...s.mockQuestions, ...s.pyqQuestions])) {
      unique[q.id] = q;
    }
    final pool = unique.values.toList()..shuffle();
    _snapshot = List.unmodifiable(pool.take(100));
  }
  @override
  Widget build(BuildContext context) {
    final cfg = ConfigScope.of(context);
    final questions = _snapshot ?? const <QuizQuestion>[];
    final title = questions.length == 100 ? 'Paper 2 Grand Mock (100 questions)' :
        'Mixed practice (${questions.length} available questions)';
    return Scaffold(appBar: AppBar(backgroundColor: cfg.primaryColor,
      foregroundColor: Colors.white, title: Text(title)),
      body: SafeArea(top: false, child: PracticeMockTab(
        questions: questions, accentColor: cfg.primaryColor, title: title)));
  }
}

class PerformanceAnalyticsScreen extends StatelessWidget {
  const PerformanceAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cfg = ConfigScope.of(context);
    final hi = SessionScope.of(context).isHindi;
    final accPct = (app.overallAccuracy * 100).round();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: cfg.primaryColor,
        foregroundColor: Colors.white,
        title: Text(AppStrings.t('analytics', hi)),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [cfg.primaryColor, cfg.secondaryColor],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatPill(label: hi ? 'सटीकता' : 'Accuracy', value: app.attempts.isEmpty ? '—' : '$accPct%'),
                  _StatPill(label: hi ? 'मॉक' : 'Mocks', value: '${app.attempts.length}'),
                  _StatPill(label: hi ? 'गति' : 'Speed', value: '${app.avgSecondsPerQuestion}s/Q'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...app.units.map((u) {
              final acc = app.accuracyForUnit(u.unitNumber);
              final prog = app.unitProgress(u);
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${u.romanNumeral}: ${u.titleFor(hi)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(acc == null ? 'No test accuracy data • Topic completion' : 'Mock accuracy'),
                      SmoothProgressBar(value: acc ?? prog, color: u.color, height: 7),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label, value;
  const _StatPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}

class PomodoroFocusScreen extends StatefulWidget {
  const PomodoroFocusScreen({super.key});

  @override
  State<PomodoroFocusScreen> createState() => _PomodoroFocusScreenState();
}

class _PomodoroFocusScreenState extends State<PomodoroFocusScreen>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<int> _secondsLeft = ValueNotifier<int>(25 * 60);
  bool _running = false, _isBreak = false;
  Timer? _timer;
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
      lowerBound: 0.96,
      upperBound: 1.03,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) { _pulseCtrl.stop(); _pulseCtrl.value = 1; }
    else if (!_pulseCtrl.isAnimating) { _pulseCtrl.repeat(reverse: true); }
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
    } else {
      setState(() => _running = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_secondsLeft.value <= 1) {
          _timer?.cancel();
          setState(() {
            _running = false;
            _isBreak = !_isBreak;
            _secondsLeft.value = _isBreak ? 5 * 60 : 25 * 60;
          });
        } else {
          _secondsLeft.value = _secondsLeft.value - 1;
        }
      });
    }
  }

  void _reset(bool breakMode) {
    _timer?.cancel();
    setState(() {
      _running = false;
      _isBreak = breakMode;
      _secondsLeft.value = breakMode ? 5 * 60 : 25 * 60;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _secondsLeft.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = ConfigScope.of(context);
    final hi = SessionScope.of(context).isHindi;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: cfg.primaryColor,
        foregroundColor: Colors.white,
        title: Text(AppStrings.t('focus', hi)),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            RepaintBoundary(
              child: ScaleTransition(
                scale: _running
                    ? _pulseCtrl
                    : const AlwaysStoppedAnimation(1.0),
                child: Container(
                  width: 215,
                  height: 215,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFCE4EC), Color(0xFFF3E5F5)],
                    ),
                    border: Border.all(color: cfg.primaryColor, width: 4),
                  ),
                  child: ValueListenableBuilder<int>(
                    valueListenable: _secondsLeft,
                    builder: (_, sec, __) {
                      final m = (sec ~/ 60).toString().padLeft(2, '0');
                      final s = (sec % 60).toString().padLeft(2, '0');
                      return Text(
                        '$m:$s',
                        style: const TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4A148C),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 26),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ChoiceChip(
                  label: Text(hi ? '25 मिनट पढ़ाई' : '25 Min Study'),
                  selected: !_isBreak,
                  onSelected: (_) => _reset(false),
                ),
                const SizedBox(width: 12),
                ChoiceChip(
                  label: Text(hi ? '5 मिनट ब्रेक' : '5 Min Break'),
                  selected: _isBreak,
                  onSelected: (_) => _reset(true),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: cfg.primaryColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 34,
                  vertical: 14,
                ),
              ),
              onPressed: _toggle,
              icon: Icon(
                _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
              label: Text(
                _running
                    ? (hi ? 'रोकें' : 'Pause')
                    : (hi ? 'शुरू करें' : 'Start Focus'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
