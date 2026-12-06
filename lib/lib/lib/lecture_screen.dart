import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'animations.dart';
import 'models_and_data.dart';

class LecturePlayerScreen extends StatefulWidget {
  final SyllabusUnit unit;
  final SubTopic subTopic;

  const LecturePlayerScreen({
    super.key,
    required this.unit,
    required this.subTopic,
  });

  @override
  State<LecturePlayerScreen> createState() => _LecturePlayerScreenState();
}

class _LecturePlayerScreenState extends State<LecturePlayerScreen> {
  late final YoutubePlayerController _ytController;
  int _activeVideoIndex = 0;
  bool _celebrate = false;
  bool _hasVideoError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppScope.of(context).setLastSubTopic(widget.subTopic.id);
    });
    _ytController = YoutubePlayerController.fromVideoId(
      videoId: widget.subTopic.videos.first.youtubeVideoId,
      autoPlay: false,
      params: const YoutubePlayerParams(mute: false),
      onLoadError: (_) {
        if (mounted) setState(() => _hasVideoError = true);
      },
    );
  }

  void _switchVideo(int index) {
    if (index == _activeVideoIndex) return;
    setState(() {
      _activeVideoIndex = index;
      _hasVideoError = false;
    });
    _ytController.loadVideoById(
      videoId: widget.subTopic.videos[index].youtubeVideoId,
    );
  }

  void _reloadCurrentVideo() {
    setState(() => _hasVideoError = false);
    _ytController.loadVideoById(
      videoId: widget.subTopic.videos[_activeVideoIndex].youtubeVideoId,
    );
  }

  void _triggerCelebration() => setState(() => _celebrate = true);

  @override
  void dispose() {
    _ytController.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final isDone = app.isCompleted(widget.subTopic.id);
    final isSaved = app.isBookmarked(widget.subTopic.id);
    final activeVideo = widget.subTopic.videos[_activeVideoIndex];

    return DefaultTabController(
      length: 4,
      child: Stack(
        children: [
          Scaffold(
            appBar: AppBar(
              backgroundColor: widget.unit.color,
              foregroundColor: Colors.white,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.unit.romanNumeral} • Topic ${widget.subTopic.code}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Colors.white70,
                    ),
                  ),
                  Text(
                    widget.subTopic.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  icon: Icon(
                    isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                  ),
                  onPressed: () {
                    app.toggleBookmark(widget.subTopic.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        duration: const Duration(seconds: 1),
                        content: Text(
                          isSaved
                              ? 'Removed from Saved Topics'
                              : 'Saved for Revision ✨',
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            body: Column(
              children: [
                // 1. Rose-Gold & Floral Framed YouTube Player (v11 Native Fullscreen!)
                FeminineVideoFrame(
                  player: _hasVideoError
                      ? AspectRatio(
                          aspectRatio: 16 / 9,
                          child: Container(
                            color: const Color(0xFF2D1628),
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.wifi_off_rounded,
                                  color: Colors.pinkAccent,
                                  size: 32,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Video paused due to slow network',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                FilledButton.tonal(
                                  onPressed: _reloadCurrentVideo,
                                  child: const Text('Tap to Reload Video'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : YoutubePlayer(
                          controller: _ytController,
                          aspectRatio: 16 / 9,
                        ),
                  videoTitle: activeVideo.title,
                  videoId: activeVideo.youtubeVideoId,
                  unitBadge: '${widget.unit.romanNumeral} • ${widget.subTopic.code}',
                  accentColor: widget.unit.color,
                  onRetry: _reloadCurrentVideo,
                ),

                // 2. Active Video Info + Mark Done Button
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activeVideo.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                              ),
                            ),
                            Text(
                              '${activeVideo.duration} • Part ${_activeVideoIndex + 1} of ${widget.subTopic.videos.length}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: () {
                          if (!isDone) _triggerCelebration();
                          app.toggleComplete(widget.subTopic.id);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: isDone
                              ? const Color(0xFF2E7D32)
                              : widget.unit.color,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: Icon(
                          isDone
                              ? Icons.check_circle_rounded
                              : Icons.auto_awesome_rounded,
                          size: 16,
                        ),
                        label: Text(
                          isDone ? 'Completed' : 'Mark Done',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),

                // 3. Multi-Video Switcher Chips
                if (widget.subTopic.videos.length > 1)
                  Container(
                    height: 44,
                    color: Colors.white,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      scrollDirection: Axis.horizontal,
                      itemCount: widget.subTopic.videos.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) {
                        final v = widget.subTopic.videos[idx];
                        final selected = idx == _activeVideoIndex;
                        return ChoiceChip(
                          avatar: Icon(
                            Icons.play_circle_fill_rounded,
                            size: 16,
                            color: selected ? Colors.white : widget.unit.color,
                          ),
                          label: Text(
                            'Part ${idx + 1} (${v.duration})',
                            style: TextStyle(
                              fontSize: 12,
                              color: selected
                                  ? Colors.white
                                  : const Color(0xFF3A1C33),
                            ),
                          ),
                          selected: selected,
                          selectedColor: widget.unit.color,
                          onSelected: (_) => _switchVideo(idx),
                        );
                      },
                    ),
                  ),

                // 4. Four Interactive Study Tabs
                Container(
                  color: Colors.white,
                  child: TabBar(
                    labelColor: widget.unit.color,
                    unselectedLabelColor: Colors.grey.shade600,
                    indicatorColor: widget.unit.color,
                    indicatorWeight: 3,
                    labelStyle: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                    ),
                    tabs: const [
                      Tab(icon: Icon(Icons.article_rounded, size: 19), text: 'Notes'),
                      Tab(icon: Icon(Icons.style_rounded, size: 19), text: 'Cards'),
                      Tab(icon: Icon(Icons.quiz_rounded, size: 19), text: 'Mock'),
                      Tab(icon: Icon(Icons.history_edu_rounded, size: 19), text: 'PYQs'),
                    ],
                  ),
                ),

                // 5. Tab Views (Android 15-17 Edge-to-Edge Safe)
                Expanded(
                  child: SafeArea(
                    top: false,
                    child: TabBarView(
                      children: [
                        HtmlNotesTab(
                          htmlContent: widget.subTopic.notesHtml,
                          accentColor: widget.unit.color,
                        ),
                        FlashcardsTab(
                          flashcards: widget.subTopic.flashcards,
                          accentColor: widget.unit.color,
                        ),
                        PracticeMockTab(
                          questions: widget.subTopic.mockQuestions,
                          accentColor: widget.unit.color,
                          title: '${widget.subTopic.code} Practice Mock',
                          unitNumber: widget.unit.unitNumber,
                          onHighScore: _triggerCelebration,
                        ),
                        PyqTab(
                          questions: widget.subTopic.pyqQuestions,
                          accentColor: widget.unit.color,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_celebrate)
            Positioned.fill(
              child: PetalCelebrationOverlay(
                onFinished: () {
                  if (mounted) setState(() => _celebrate = false);
                },
              ),
            ),
        ],
      ),
    );
  }
}

// ==========================================
// TAB 1: LAZY VIRTUALIZED INTERACTIVE HTML NOTES (60 FPS)
// ==========================================

class HtmlNotesTab extends StatefulWidget {
  final String htmlContent;
  final Color accentColor;

  const HtmlNotesTab({
    super.key,
    required this.htmlContent,
    required this.accentColor,
  });

  @override
  State<HtmlNotesTab> createState() => _HtmlNotesTabState();
}

class _HtmlNotesTabState extends State<HtmlNotesTab>
    with AutomaticKeepAliveClientMixin {
  double _fontSize = 14.5;
  int _themeMode = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    const bgColors = [Colors.white, Color(0xFFFFF5F8), Color(0xFFFBF6EA)];
    const themeLabels = ['Pearl', 'Blush', 'Sepia'];

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          color: const Color(0xFFFCE4EC).withAlpha(110),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: List.generate(3, (i) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        themeLabels[i],
                        style: const TextStyle(fontSize: 11),
                      ),
                      visualDensity: VisualDensity.compact,
                      selected: _themeMode == i,
                      selectedColor: widget.accentColor.withAlpha(45),
                      onSelected: (_) => setState(() => _themeMode = i),
                    ),
                  );
                }),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.text_decrease, size: 18),
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      if (_fontSize > 12) setState(() => _fontSize -= 1);
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.text_increase, size: 18),
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      if (_fontSize < 22) setState(() => _fontSize += 1);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            color: bgColors[_themeMode],
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: HtmlWidget(
              widget.htmlContent,
              renderMode: RenderMode.listView,
              textStyle: TextStyle(
                fontSize: _fontSize,
                height: 1.55,
                color: const Color(0xFF2D1B2A),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ==========================================
// TAB 2: 3D FLIP FLASHCARDS
// ==========================================

class FlashcardsTab extends StatefulWidget {
  final List<FlashcardItem> flashcards;
  final Color accentColor;

  const FlashcardsTab({
    super.key,
    required this.flashcards,
    required this.accentColor,
  });

  @override
  State<FlashcardsTab> createState() => _FlashcardsTabState();
}

class _FlashcardsTabState extends State<FlashcardsTab>
    with AutomaticKeepAliveClientMixin {
  int _index = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (widget.flashcards.isEmpty) {
      return const Center(child: Text('Flashcards coming soon!'));
    }

    final card = widget.flashcards[_index];
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Text(
            'Card ${_index + 1} of ${widget.flashcards.length} • Active Recall',
            style: TextStyle(
              color: widget.accentColor,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: FlipFlashcard(
              key: ValueKey(_index),
              frontTitle: card.tag,
              frontContent: card.front,
              backContent: card.back,
              accentColor: widget.accentColor,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: _index > 0 ? () => setState(() => _index--) : null,
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Previous'),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: widget.accentColor,
                ),
                onPressed: _index < widget.flashcards.length - 1
                    ? () => setState(() => _index++)
                    : () => setState(() => _index = 0),
                icon: Icon(
                  _index < widget.flashcards.length - 1
                      ? Icons.arrow_forward_rounded
                      : Icons.replay_rounded,
                ),
                label: Text(
                  _index < widget.flashcards.length - 1 ? 'Next Card' : 'Restart',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ==========================================
// NTA QUESTION HEADER (MATCH TABLE & ASSERTION-REASON)
// ==========================================

class NtaQuestionHeader extends StatelessWidget {
  final QuizQuestion q;
  final Color accentColor;

  const NtaQuestionHeader({
    super.key,
    required this.q,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          q.question,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            height: 1.4,
            color: Color(0xFF2D1B2A),
          ),
        ),
        if (q.assertion != null && q.reason != null) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0F5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accentColor.withAlpha(70)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  q.type == QuestionType.statement
                      ? 'Statement I: ${q.assertion}'
                      : 'Assertion (A): ${q.assertion}',
                  style: const TextStyle(fontSize: 13.5, height: 1.4),
                ),
                const Divider(height: 14),
                Text(
                  q.type == QuestionType.statement
                      ? 'Statement II: ${q.reason}'
                      : 'Reason (R): ${q.reason}',
                  style: const TextStyle(fontSize: 13.5, height: 1.4),
                ),
              ],
            ),
          ),
        ],
        if (q.matchRows != null && q.matchRows!.isNotEmpty) ...[
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Table(
              border: TableBorder.all(color: accentColor.withAlpha(70)),
              children: [
                TableRow(
                  decoration: BoxDecoration(color: accentColor.withAlpha(30)),
                  children: const [
                    Padding(
                      padding: EdgeInsets.all(8),
                      child: Text(
                        'List I',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(8),
                      child: Text(
                        'List II',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                  ],
                ),
                ...q.matchRows!.map(
                  (row) => TableRow(
                    decoration: const BoxDecoration(color: Colors.white),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(row[0], style: const TextStyle(fontSize: 13)),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          row.length > 1 ? row[1] : '',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ==========================================
// TAB 3: ZERO-REBUILD 60 FPS NTA PRACTICE MOCK
// ==========================================

class PracticeMockTab extends StatefulWidget {
  final List<QuizQuestion> questions;
  final Color accentColor;
  final String title;
  final int unitNumber;
  final VoidCallback? onHighScore;

  const PracticeMockTab({
    super.key,
    required this.questions,
    required this.accentColor,
    required this.title,
    this.unitNumber = 0,
    this.onHighScore,
  });

  @override
  State<PracticeMockTab> createState() => _PracticeMockTabState();
}

class _PracticeMockTabState extends State<PracticeMockTab>
    with AutomaticKeepAliveClientMixin {
  bool _started = false;
  bool _submitted = false;
  int _idx = 0;
  final Map<int, int> _answers = {};
  final Set<int> _flagged = {};
  Timer? _timer;
  final ValueNotifier<int> _secondsLeft = ValueNotifier<int>(180);

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _timer?.cancel();
    _secondsLeft.dispose();
    super.dispose();
  }

  void _start() {
    _secondsLeft.value = widget.questions.length * 60;
    setState(() {
      _started = true;
      _submitted = false;
      _idx = 0;
      _answers.clear();
      _flagged.clear();
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_secondsLeft.value <= 1) {
        _submit();
      } else {
        // Zero-rebuild update for locked 60fps on budget phones!
        _secondsLeft.value = _secondsLeft.value - 1;
      }
    });
  }

  void _submit() {
    _timer?.cancel();
    final app = AppScope.of(context);
    int correct = 0;
    for (int i = 0; i < widget.questions.length; i++) {
      final q = widget.questions[i];
      if (_answers[i] == q.correctIndex) {
        correct++;
      } else {
        app.addMistake(q.id);
      }
    }
    final elapsed = (widget.questions.length * 60) - _secondsLeft.value;
    app.recordAttempt(
      MockAttempt(
        title: widget.title,
        unitNumber: widget.unitNumber,
        correct: correct,
        total: widget.questions.length,
        secondsTaken: elapsed < 1 ? 1 : elapsed,
        dateIso: DateTime.now().toIso8601String().substring(0, 10),
      ),
    );
    if (widget.questions.isNotEmpty &&
        (correct / widget.questions.length) >= 0.6) {
      widget.onHighScore?.call();
    }
    setState(() => _submitted = true);
  }

  String _fmt(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (widget.questions.isEmpty) {
      return const Center(child: Text('Mock questions coming soon!'));
    }

    if (!_started) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: const BorderSide(color: Color(0xFFF3D1E0)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: widget.accentColor.withAlpha(28),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 30,
                      color: widget.accentColor,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${widget.questions.length} NTA Questions • ${widget.questions.length * 2} Marks\nWrong answers auto-save to Mistake Notebook',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _start,
                      style: FilledButton.styleFrom(
                        backgroundColor: widget.accentColor,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Start Practice Mock'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (_submitted) {
      int correct = 0;
      for (int i = 0; i < widget.questions.length; i++) {
        if (_answers[i] == widget.questions[i].correctIndex) correct++;
      }
      final pct = ((correct / widget.questions.length) * 100).round();

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [widget.accentColor, const Color(0xFF7B1FA2)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Text(
                  pct >= 60 ? 'Wonderful Effort! ✨' : 'Keep Blooming! 🌸',
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${correct * 2} / ${widget.questions.length * 2} Marks',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '$correct of ${widget.questions.length} Correct ($pct% Accuracy)',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _start,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Try Again'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...List.generate(widget.questions.length, (i) {
            final q = widget.questions[i];
            final userAns = _answers[i];
            final ok = userAns == q.correctIndex;
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          ok ? Icons.check_circle : Icons.cancel,
                          color: ok ? Colors.green : Colors.red,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Q${i + 1} (${ok ? "+2" : "Saved to Mistakes"})',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    NtaQuestionHeader(q: q, accentColor: widget.accentColor),
                    const SizedBox(height: 8),
                    Text(
                      'Correct: ${q.options[q.correctIndex]}',
                      style: TextStyle(
                        color: Colors.green.shade800,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Explanation: ${q.explanation}',
                      style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      );
    }

    final q = widget.questions[_idx];
    final chosen = _answers[_idx];

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          color: const Color(0xFFFFF0F5),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${_idx + 1} / ${widget.questions.length}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Row(
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      _flagged.contains(_idx) ? Icons.flag : Icons.outlined_flag,
                      color: _flagged.contains(_idx)
                          ? Colors.purple
                          : Colors.grey.shade700,
                    ),
                    onPressed: () {
                      setState(() {
                        if (_flagged.contains(_idx)) {
                          _flagged.remove(_idx);
                        } else {
                          _flagged.add(_idx);
                        }
                      });
                    },
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: widget.accentColor),
                    ),
                    child: ValueListenableBuilder<int>(
                      valueListenable: _secondsLeft,
                      builder: (_, sec, __) => Text(
                        '⏱ ${_fmt(sec)}',
                        style: TextStyle(
                          color: widget.accentColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              NtaQuestionHeader(q: q, accentColor: widget.accentColor),
              const SizedBox(height: 14),
              ...List.generate(q.options.length, (optIdx) {
                final selected = chosen == optIdx;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: BloomScaleTap(
                    onTap: () => setState(() => _answers[_idx] = optIdx),
                    child: Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: selected
                            ? widget.accentColor.withAlpha(24)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? widget.accentColor
                              : Colors.grey.shade300,
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 13,
                            backgroundColor: selected
                                ? widget.accentColor
                                : Colors.grey.shade200,
                            child: Text(
                              String.fromCharCode(65 + optIdx),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: selected ? Colors.white : Colors.black87,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(q.options[optIdx])),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          color: Colors.white,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton(
                onPressed: _idx > 0 ? () => setState(() => _idx--) : null,
                child: const Text('Previous'),
              ),
              if (_idx < widget.questions.length - 1)
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.accentColor,
                  ),
                  onPressed: () => setState(() => _idx++),
                  child: const Text('Save & Next'),
                )
              else
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                  ),
                  onPressed: _submit,
                  child: const Text('Submit Mock'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ==========================================
// TAB 4: INTERACTIVE PYQ TAB (SILKY SMOOTH EXPAND)
// ==========================================

class PyqTab extends StatefulWidget {
  final List<QuizQuestion> questions;
  final Color accentColor;
  final bool isMistakeMode;

  const PyqTab({
    super.key,
    required this.questions,
    required this.accentColor,
    this.isMistakeMode = false,
  });

  @override
  State<PyqTab> createState() => _PyqTabState();
}

class _PyqTabState extends State<PyqTab> with AutomaticKeepAliveClientMixin {
  final Map<String, int> _attempted = {};
  final Set<String> _expanded = {};

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final app = AppScope.of(context);

    if (widget.questions.isEmpty) {
      return const Center(child: Text('No questions here yet ✨'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: widget.questions.length,
      itemBuilder: (context, idx) {
        final q = widget.questions[idx];
        final picked = _attempted[q.id];
        final answered = picked != null;

        return PetalEntrance(
          index: idx,
          child: Card(
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        widget.isMistakeMode
                            ? 'Mistake #${idx + 1}'
                            : 'PYQ #${idx + 1}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: widget.accentColor,
                        ),
                      ),
                      if (q.yearTag != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF0F5),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: widget.accentColor.withAlpha(90),
                            ),
                          ),
                          child: Text(
                            q.yearTag!,
                            style: TextStyle(
                              color: widget.accentColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  NtaQuestionHeader(q: q, accentColor: widget.accentColor),
                  const SizedBox(height: 12),
                  ...List.generate(q.options.length, (optIdx) {
                    Color border = Colors.grey.shade300;
                    Color bg = Colors.white;
                    IconData? icon;
                    Color? iconColor;

                    if (answered) {
                      if (optIdx == q.correctIndex) {
                        border = Colors.green;
                        bg = Colors.green.shade50;
                        icon = Icons.check_circle;
                        iconColor = Colors.green;
                      } else if (optIdx == picked) {
                        border = Colors.red;
                        bg = Colors.red.shade50;
                        icon = Icons.cancel;
                        iconColor = Colors.red;
                      }
                    }

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: answered
                            ? null
                            : () {
                                setState(() {
                                  _attempted[q.id] = optIdx;
                                  _expanded.add(q.id);
                                });
                                if (optIdx != q.correctIndex) {
                                  app.addMistake(q.id);
                                }
                              },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: border, width: 1.4),
                          ),
                          child: Row(
                            children: [
                              Text(
                                '${String.fromCharCode(65 + optIdx)}. ',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Expanded(child: Text(q.options[optIdx])),
                              if (icon != null)
                                Icon(icon, color: iconColor, size: 19),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            if (_expanded.contains(q.id)) {
                              _expanded.remove(q.id);
                            } else {
                              _expanded.add(q.id);
                            }
                          });
                        },
                        icon: const Icon(Icons.lightbulb_outline, size: 17),
                        label: Text(
                          _expanded.contains(q.id)
                              ? 'Hide Solution'
                              : 'View Solution',
                        ),
                      ),
                      if (widget.isMistakeMode)
                        TextButton.icon(
                          onPressed: () => app.removeMistake(q.id),
                          icon: const Icon(
                            Icons.check_circle_outline,
                            size: 17,
                            color: Colors.green,
                          ),
                          label: const Text(
                            'Mark Mastered',
                            style: TextStyle(color: Colors.green),
                          ),
                        )
                      else if (answered)
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _attempted.remove(q.id);
                              _expanded.remove(q.id);
                            });
                          },
                          child: const Text('Reset'),
                        ),
                    ],
                  ),
                  SmoothExpand(
                    expanded: _expanded.contains(q.id),
                    child: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3E5F5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Solution: ${q.explanation}',
                        style: const TextStyle(fontSize: 13.5, height: 1.4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class StandaloneUnitMockScreen extends StatelessWidget {
  final SyllabusUnit unit;

  const StandaloneUnitMockScreen({super.key, required this.unit});

  @override
  Widget build(BuildContext context) {
    final questions = unit.subTopics.expand((s) => s.mockQuestions).toList();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: unit.color,
        foregroundColor: Colors.white,
        title: Text('${unit.romanNumeral} Full Mock'),
      ),
      body: SafeArea(
        top: false,
        child: PracticeMockTab(
          questions: questions,
          accentColor: unit.color,
          title: '${unit.romanNumeral}: ${unit.shortTitle}',
          unitNumber: unit.unitNumber,
        ),
      ),
    );
  }
}
