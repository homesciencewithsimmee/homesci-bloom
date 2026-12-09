import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'animations.dart';
import 'app_strings_and_notifications.dart';
import 'auth_and_batch_screens.dart';
import 'models_and_data.dart';
import 'mock_session.dart';
import 'ai_doubt_service.dart';
import 'remote_app_config.dart';
import 'nta_exam_widgets.dart';
import 'growth_and_leaderboard.dart';
import 'responsive_layout.dart';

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
  YoutubePlayerController? _ytController;
  int _activeVideoIndex = 0;
  bool _celebrate = false;
  bool _hasVideoError = false;
  bool _isFullScreenStudy = false;
  SubTopic? _latestTopic;
  SubTopic get _topic => _latestTopic ?? widget.subTopic;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = AppScope.of(context).findSubTopicById(widget.subTopic.id)?.$2;
    if (next == null || identical(next, _topic)) return;
    final oldId = _activeVideoIndex < _topic.videos.length ? _topic.videos[_activeVideoIndex].youtubeVideoId : null;
    _latestTopic = next;
    final index = next.videos.indexWhere((v) => v.youtubeVideoId == oldId);
    _activeVideoIndex = index < 0 ? 0 : index;
    if (index < 0) {
      _ytController?.close();
      _ytController = null;
      _hasVideoError = false;
      if (_hasUploadedVideo(_activeVideoIndex)) _initController(next.videos[_activeVideoIndex].youtubeVideoId);
    }
  }

  bool _hasUploadedVideo(int index) {
    if (_topic.videos.isEmpty ||
        index >= _topic.videos.length) {
      return false;
    }
    final id = _topic.videos[index].youtubeVideoId.trim();
    if (id.isEmpty) return false;
    return RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(id);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScope.of(context).setLastSubTopic(_topic.id);
    });
    if (_hasUploadedVideo(0)) {
      _initController(_topic.videos.first.youtubeVideoId);
    }
  }

  void _initController(String videoId) {
    _ytController = YoutubePlayerController.fromVideoId(
      videoId: videoId,
      autoPlay: true,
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
    if (_hasUploadedVideo(index)) {
      final id = _topic.videos[index].youtubeVideoId;
      if (_ytController == null) {
        _initController(id);
      } else {
        _ytController!.loadVideoById(videoId: id);
      }
    } else {
      _ytController?.close();
      _ytController = null;
    }
  }

  void _reloadCurrentVideo() {
    if (!_hasUploadedVideo(_activeVideoIndex)) return;
    setState(() => _hasVideoError = false);
    _ytController?.loadVideoById(
      videoId: _topic.videos[_activeVideoIndex].youtubeVideoId,
    );
  }

  void _toggleFullScreenStudy() {
    HapticFeedback.selectionClick();
    setState(() => _isFullScreenStudy = !_isFullScreenStudy);
  }

  void _openAskDoubtSheet(bool hi) {
    final email = SessionScope.of(context).userGmail;
    if (email == null) return;
    showModalBottomSheet(context: context, isScrollControlled: true,
      builder: (_) => StudentAiDoubtSheet(
        apiUrl: ConfigScope.of(context).doubtApiUrl, studentEmail: email,
        topicTag: '${widget.unit.romanNumeral} • ${_topic.code} ${_topic.title}',
        topicId: _topic.id, accentColor: widget.unit.color, isHindi: hi));
  }

  @override
  void dispose() {
    _ytController?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final hi = SessionScope.of(context).isHindi;
    final isDone = app.isCompleted(_topic.id);
    final isSaved = app.isBookmarked(_topic.id);
    final hasVideo = _hasUploadedVideo(_activeVideoIndex);
    final activeTitle = _topic.videos.isNotEmpty
        ? _topic.videos[_activeVideoIndex].title
        : _topic.titleFor(hi);

    final Widget videoOrUpcoming = !hasVideo
        ? UpcomingLectureAnimation(
            isHindi: hi,
            topicTitle: _topic.titleFor(hi),
          )
        : (_hasVideoError
            ? Container(
                color: const Color(0xFF2D1628),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      color: Colors.pinkAccent,
                      size: 28,
                    ),
                    const SizedBox(height: 6),
                    FilledButton.tonal(
                      onPressed: _reloadCurrentVideo,
                      child: const Text('Reload Video'),
                    ),
                  ],
                ),
              )
            : YoutubePlayer(
                controller: _ytController!,
                aspectRatio: 16 / 9,
              ));

    return DefaultTabController(
      length: 3,
      child: Stack(
        children: [
          Scaffold(
            appBar: AppBar(
              backgroundColor: widget.unit.color,
              foregroundColor: Colors.white,
              toolbarHeight: _isFullScreenStudy ? 48 : kToolbarHeight,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.unit.romanNumeral} • ${_topic.code}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.white70,
                    ),
                  ),
                  Text(
                    _topic.titleFor(hi),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: _isFullScreenStudy
                      ? AppStrings.t('exit_full', hi)
                      : AppStrings.t('full_screen', hi),
                  icon: Icon(
                    _isFullScreenStudy
                        ? Icons.fullscreen_exit_rounded
                        : Icons.fullscreen_rounded,
                  ),
                  onPressed: _toggleFullScreenStudy,
                ),
                IconButton(
                  icon: Icon(
                    isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                  ),
                  onPressed: () => app.toggleBookmark(_topic.id),
                ),
              ],
            ),
            body: ResponsiveVideoStudyLayout(
              isFullScreenStudy: _isFullScreenStudy,
              videoFrame: FeminineVideoFrame(
                    player: videoOrUpcoming,
                    unitBadge:
                        '${widget.unit.romanNumeral} • ${_topic.code}',
                    accentColor: widget.unit.color,
                    onRetry: hasVideo ? _reloadCurrentVideo : null,
                  ),
              studyPanel: Material(
                    color: Theme.of(context).colorScheme.surface,
                    child: Column(
                      children: [
                        if (!_isFullScreenStudy)
                          Container(
                            color: Theme.of(context).colorScheme.surface,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            child: Row(
                              children: [
                                if (hasVideo &&
                                    _topic.videos.length > 1)
                                  Expanded(
                                    child: SizedBox(
                                      height: 32,
                                      child: ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount:
                                            _topic.videos.length,
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(width: 6),
                                        itemBuilder: (_, idx) {
                                          final sel = idx == _activeVideoIndex;
                                          return ChoiceChip(
                                            label: Text(
                                              'Part ${idx + 1}',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: sel
                                                    ? Colors.white
                                                    : const Color(0xFF3A1C33),
                                              ),
                                            ),
                                            visualDensity:
                                                VisualDensity.compact,
                                            selected: sel,
                                            selectedColor: widget.unit.color,
                                            onSelected: (_) =>
                                                _switchVideo(idx),
                                          );
                                        },
                                      ),
                                    ),
                                  )
                                else
                                  Expanded(
                                    child: Text(
                                      activeTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                const SizedBox(width: 6),
                                FilledButton.icon(
                                  onPressed: () {
                                    if (!isDone) {
                                      setState(() => _celebrate = true);
                                    }
                                    app.toggleComplete(_topic.id);
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: isDone
                                        ? const Color(0xFF2E7D32)
                                        : widget.unit.color,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  icon: Icon(
                                    isDone
                                        ? Icons.check_circle_rounded
                                        : Icons.auto_awesome_rounded,
                                    size: 14,
                                  ),
                                  label: Text(
                                    isDone ? 'Done' : 'Complete',
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // 3 Tabs: Notes | PYQs | Mock
                        Container(
                          color: Theme.of(context).colorScheme.surface,
                          child: TabBar(
                            labelColor: widget.unit.color,
                            unselectedLabelColor: Colors.grey.shade600,
                            indicatorColor: widget.unit.color,
                            indicatorWeight: 3,
                            labelStyle: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                            ),
                            tabs: [
                              Tab(text: AppStrings.t('notes', hi)),
                              Tab(text: AppStrings.t('pyqs', hi)),
                              Tab(text: AppStrings.t('mock', hi)),
                            ],
                          ),
                        ),

                        // Study Area + Bouncing Colorful Fishes & Emojis (Tap to Burst Pink Hearts!)
                        Expanded(
                          child: Stack(
                            children: [
                              TabBarView(
                                children: [
                                  NotesTab(
                                    notesEn: _topic.notesContent,
                                    notesHi: _topic.notesContentHi ??
                                        _topic.notesContent,
                                    accentColor: widget.unit.color,
                                    isFullScreen: _isFullScreenStudy,
                                    onToggleFullScreen: _toggleFullScreenStudy,
                                  ),
                                  PyqTab(
                                    questions: _topic.pyqQuestions,
                                    accentColor: widget.unit.color,
                                    isFullScreen: _isFullScreenStudy,
                                    onToggleFullScreen: _toggleFullScreenStudy,
                                  ),
                                  PracticeMockTab(
                                    questions: _topic.mockQuestions,
                                    accentColor: widget.unit.color,
                                    title:
                                        '${_topic.code} Practice Mock',
                                    unitNumber: widget.unit.unitNumber,
                                    isFullScreen: _isFullScreenStudy,
                                    onToggleFullScreen: _toggleFullScreenStudy,
                                    onHighScore: () =>
                                        setState(() => _celebrate = true),
                                  ),
                                ],
                              ),
                              // Bouncing Fishes & Cute Emojis inside Notes, PYQs & Mock!
                              Positioned.fill(
                                child: CuteStudyBuddyOverlay(active: ConfigScope.of(context).showBouncingEmojis),
                              ),
                            ],
                          ),
                        ),

                        // Fixed Bottom "Ask a Doubt" Bar
                        SafeArea(
                          top: false,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              border: Border(
                                top: BorderSide(color: Color(0xFFF3D1E0)),
                              ),
                            ),
                            child: SizedBox(
                              height: 38,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: widget.unit.color,
                                  side: BorderSide(color: widget.unit.color),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => _openAskDoubtSheet(hi),
                                icon: const Icon(
                                  Icons.question_answer_rounded,
                                  size: 17,
                                ),
                                label: Text(
                                  AppStrings.t('ask_doubt', hi),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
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

class _ContentTopBar extends StatelessWidget {
  final bool localHi;
  final ValueChanged<bool> onToggleLang;
  final Color accentColor;
  final bool? isFullScreen;
  final VoidCallback? onToggleFullScreen;
  final Widget? trailing;

  const _ContentTopBar({
    required this.localHi,
    required this.onToggleLang,
    required this.accentColor,
    this.isFullScreen,
    this.onToggleFullScreen,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Wrap(
        spacing: 8, runSpacing: 4, alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 4, runSpacing: 4,
            children: [
              InkWell(
                onTap: () => onToggleLang(!localHi),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: accentColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.translate_rounded,
                        size: 14,
                        color: accentColor,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        localHi ? 'हिंदी → EN' : 'EN → हिंदी',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: accentColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (onToggleFullScreen != null) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: onToggleFullScreen,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: (isFullScreen ?? false)
                          ? accentColor
                          : Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: accentColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          (isFullScreen ?? false)
                              ? Icons.fullscreen_exit_rounded
                              : Icons.fullscreen_rounded,
                          size: 14,
                          color: (isFullScreen ?? false)
                              ? Colors.white
                              : accentColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          (isFullScreen ?? false)
                              ? (localHi ? 'छोटा करें' : 'Exit Full')
                              : (localHi ? 'फुल स्क्रीन' : 'Full Screen'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: (isFullScreen ?? false)
                                ? Colors.white
                                : accentColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class NotesTab extends StatefulWidget {
  final String notesEn;
  final String notesHi;
  final Color accentColor;
  final bool? isFullScreen;
  final VoidCallback? onToggleFullScreen;

  const NotesTab({
    super.key,
    required this.notesEn,
    required this.notesHi,
    required this.accentColor,
    this.isFullScreen,
    this.onToggleFullScreen,
  });

  @override
  State<NotesTab> createState() => _NotesTabState();
}

class _NotesTabState extends State<NotesTab>
    with AutomaticKeepAliveClientMixin {
  double _fontSize = 15.0;
  bool? _localHi;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final hi = _localHi ?? SessionScope.of(context).isHindi;

    return Column(
      children: [
        _ContentTopBar(
          localHi: hi,
          onToggleLang: (v) => setState(() => _localHi = v),
          accentColor: widget.accentColor,
          isFullScreen: widget.isFullScreen,
          onToggleFullScreen: widget.onToggleFullScreen,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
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
        ),
        Expanded(
          child: Container(
            // Authored HTML uses its own light palette; keep text/background compatible.
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: HtmlWidget(
              hi ? widget.notesHi : widget.notesEn,
              renderMode: RenderMode.listView,
              textStyle: TextStyle(
                fontSize: _fontSize,
                height: 1.58,
                color: const Color(0xFF2D1B2A),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class NtaQuestionHeader extends StatelessWidget {
  final QuizQuestion q;
  final Color accentColor;
  final bool isHi;

  const NtaQuestionHeader({
    super.key,
    required this.q,
    required this.accentColor,
    required this.isHi,
  });

  @override
  Widget build(BuildContext context) {
    final assertion = q.assertionFor(isHi);
    final reason = q.reasonFor(isHi);
    final rows = q.matchRowsFor(isHi);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          q.textFor(isHi),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            height: 1.42,
            color: Color(0xFF2D1B2A),
          ),
        ),
        if (assertion != null && reason != null) ...[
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
                      ? '${isHi ? "कथन I" : "Statement I"}: $assertion'
                      : '${isHi ? "अभिकथन (A)" : "Assertion (A)"}: $assertion',
                  style: const TextStyle(fontSize: 13.5, height: 1.4),
                ),
                const Divider(height: 14),
                Text(
                  q.type == QuestionType.statement
                      ? '${isHi ? "कथन II" : "Statement II"}: $reason'
                      : '${isHi ? "कारण (R)" : "Reason (R)"}: $reason',
                  style: const TextStyle(fontSize: 13.5, height: 1.4),
                ),
              ],
            ),
          ),
        ],
        if (rows != null && rows.isNotEmpty) ...[
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Table(
              border: TableBorder.all(color: accentColor.withAlpha(70)),
              children: [
                TableRow(
                  decoration: BoxDecoration(color: accentColor.withAlpha(30)),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        isHi ? 'सूची I' : 'List I',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        isHi ? 'सूची II' : 'List II',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                ...rows.map(
                  (row) => TableRow(
                    decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface),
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

class PyqTab extends StatefulWidget {
  final List<QuizQuestion> questions;
  final Color accentColor;
  final bool isMistakeMode;
  final bool? isFullScreen;
  final VoidCallback? onToggleFullScreen;

  const PyqTab({
    super.key,
    required this.questions,
    required this.accentColor,
    this.isMistakeMode = false,
    this.isFullScreen,
    this.onToggleFullScreen,
  });

  @override
  State<PyqTab> createState() => _PyqTabState();
}

class _PyqTabState extends State<PyqTab> with AutomaticKeepAliveClientMixin {
  final Map<String, int> _attempted = {};
  final Set<String> _expanded = {};
  bool? _localHi;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final app = AppScope.of(context);
    final hi = _localHi ?? SessionScope.of(context).isHindi;

    if (widget.questions.isEmpty) {
      return Center(
        child: Text(hi ? 'अभी कोई प्रश्न नहीं है ✨' : 'No questions here yet ✨'),
      );
    }

    return Column(
      children: [
        _ContentTopBar(
          localHi: hi,
          onToggleLang: (v) => setState(() => _localHi = v),
          accentColor: widget.accentColor,
          isFullScreen: widget.isFullScreen,
          onToggleFullScreen: widget.onToggleFullScreen,
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: widget.questions.length,
            itemBuilder: (context, idx) {
              final q = widget.questions[idx];
              final opts = q.optionsFor(hi);
              final picked = _attempted[q.id];
              final answered = picked != null;

              return PetalEntrance(
                index: idx,
                child: Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              widget.isMistakeMode
                                  ? '${hi ? "गलती" : "Mistake"} #${idx + 1}'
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
                        NtaQuestionHeader(
                          q: q,
                          accentColor: widget.accentColor,
                          isHi: hi,
                        ),
                        const SizedBox(height: 12),
                        ...List.generate(opts.length, (optIdx) {
                          Color border = Colors.grey.shade300;
                          Color bg = Theme.of(context).colorScheme.surface;
                          IconData? icon;
                          Color? iconColor;

                          if (answered) {
                            if (optIdx == q.correctIndex) {
                              border = Colors.green;
                              bg = Colors.green.withAlpha(35);
                              icon = Icons.check_circle;
                              iconColor = Colors.green;
                            } else if (optIdx == picked) {
                              border = Colors.red;
                              bg = Colors.red.withAlpha(35);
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
                                    Expanded(child: Text(opts[optIdx])),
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
                                    ? (hi ? 'हल छिपाएं' : 'Hide Solution')
                                    : (hi ? 'हल देखें' : 'View Solution'),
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
                                label: Text(
                                  hi ? 'सीख लिया' : 'Mastered',
                                  style: const TextStyle(color: Colors.green),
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
                                child: Text(hi ? 'पुनः प्रयास' : 'Reset'),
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
                              '${hi ? "व्याख्या" : "Solution"}: ${q.explanationFor(hi)}',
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
          ),
        ),
      ],
    );
  }
}

class PracticeMockTab extends StatefulWidget {
  final List<QuizQuestion> questions;
  final Color accentColor;
  final String title;
  final int unitNumber;
  final bool? isFullScreen;
  final VoidCallback? onToggleFullScreen;
  final VoidCallback? onHighScore;
  final VoidCallback? onCompleted;
  final int secondsPerQuestion;

  const PracticeMockTab({
    super.key,
    required this.questions,
    required this.accentColor,
    required this.title,
    this.unitNumber = 0,
    this.isFullScreen,
    this.onToggleFullScreen,
    this.onHighScore,
    this.onCompleted,
    this.secondsPerQuestion = 72,
  }) : assert(secondsPerQuestion > 0);

  @override
  State<PracticeMockTab> createState() => _PracticeMockTabState();
}

class _PracticeMockTabState extends State<PracticeMockTab>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  bool _started = false;
  bool _submitted = false;
  int _idx = 0;
  final Map<int, int> _answers = {};
  final Set<int> _flagged = {};
  List<QuizQuestion> _snapshot = const [];
  List<QuizQuestion> get _questions => _started ? _snapshot : widget.questions;
  MockClock? _clock;
  bool _saving = false;
  bool _saveFailed = false;
  Timer? _timer;
  final ValueNotifier<int> _secondsLeft = ValueNotifier<int>(180);
  bool? _localHi;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tick();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.stop();
    _timer?.cancel();
    _secondsLeft.dispose();
    super.dispose();
  }

  void _start() {
    if (_saving || widget.questions.isEmpty) return;
    _timer?.cancel();
    _clock?.stop();
    _snapshot = List<QuizQuestion>.unmodifiable(widget.questions);
    _clock = MockClock(Duration(seconds: _snapshot.length * widget.secondsPerQuestion));
    _secondsLeft.value = _clock!.remainingSeconds();
    setState(() {
      _started = true; _submitted = false; _idx = 0;
      _answers.clear(); _flagged.clear(); _saveFailed = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!mounted || !_started || _submitted || _clock == null) return;
    _secondsLeft.value = _clock!.remainingSeconds();
    if (_secondsLeft.value == 0) _submit();
  }

  Future<void> _confirmSubmit() async {
    if (_submitted || _saving) return;
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Submit mock test?'),
      content: Text('${_answers.length} answered; ${_questions.length - _answers.length} unanswered.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Continue')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Submit')),
      ],
    ));
    if (mounted && confirmed == true) await _submit();
  }

  Future<void> _submit() async {
    if (!mounted || !_started || _submitted || _saving || _snapshot.isEmpty) return;
    _timer?.cancel();
    final elapsed = _clock?.elapsedSeconds ?? 0;
    _clock?.stop();
    final score = MockScore.calculate(_snapshot.map((q) => q.correctIndex).toList(), _answers);
    final wrongIds = <String>[
      for (var i = 0; i < _snapshot.length; i++)
        if (_answers.containsKey(i) && _answers[i] != _snapshot[i].correctIndex) _snapshot[i].id,
    ];
    final app = AppScope.of(context);
    setState(() { _submitted = true; _saving = true; });
    try {
      await app.recordMockResult(MockAttempt(
        title: widget.title, unitNumber: widget.unitNumber,
        correct: score.correct, total: score.total,
        secondsTaken: elapsed < 1 ? 1 : elapsed,
        dateIso: DateTime.now().toIso8601String().substring(0, 10),
      ), wrongIds);
      if (!mounted) return;
      widget.onCompleted?.call();
      if (score.correct / score.total >= 0.6) widget.onHighScore?.call();
    } catch (_) {
      if (mounted) setState(() => _saveFailed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _fmt(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final hi = _localHi ?? SessionScope.of(context).isHindi;

    if (_questions.isEmpty) {
      return Center(
        child: Text(hi ? 'मॉक प्रश्न जल्द आ रहे हैं!' : 'Mock questions coming soon!'),
      );
    }

    if (!_started) {
      return Column(
        children: [
          _ContentTopBar(
            localHi: hi,
            onToggleLang: (v) => setState(() => _localHi = v),
            accentColor: widget.accentColor,
            isFullScreen: widget.isFullScreen,
            onToggleFullScreen: widget.onToggleFullScreen,
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: widget.accentColor.withAlpha(28),
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            size: 28,
                            color: widget.accentColor,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          hi
                              ? '${_questions.length} प्रश्न • ${_questions.length * 2} अंक'
                              : '${_questions.length} Questions • ${_questions.length * 2} Marks',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                        Text('Time: ${_questions.length * widget.secondsPerQuestion ~/ 60}m ${_questions.length * widget.secondsPerQuestion % 60}s • +2 correct, 0 otherwise'),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _start,
                            style: FilledButton.styleFrom(
                              backgroundColor: widget.accentColor,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                            ),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(
                              hi ? 'मॉक टेस्ट शुरू करें' : 'Start Practice Mock',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (_submitted) {
      int correct = 0;
      for (int i = 0; i < _questions.length; i++) {
        if (_answers[i] == _questions[i].correctIndex) correct++;
      }
      final pct = ((correct / _questions.length) * 100).round();

      return Column(
        children: [
          _ContentTopBar(
            localHi: hi,
            onToggleLang: (v) => setState(() => _localHi = v),
            accentColor: widget.accentColor,
            isFullScreen: widget.isFullScreen,
            onToggleFullScreen: widget.onToggleFullScreen,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [widget.accentColor, const Color(0xFF7B1FA2)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${correct * 2} / ${_questions.length * 2} ${hi ? "अंक" : "Marks"}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '$correct / ${_questions.length} ($pct%)',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      Text('Correct: $correct • Wrong: ${_answers.length - correct} • Skipped: ${_questions.length - _answers.length}', style: const TextStyle(color: Colors.white)),
                      if (_saveFailed) const Text('Could not save this attempt on device.', style: TextStyle(color: Colors.white)),
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        onPressed: _saving ? null : _start,
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(hi ? 'पुनः प्रयास करें' : 'Try Again'),
                      ),
                      ShareMockScoreButton(testTitle: widget.title, correct: correct, total: _questions.length, isHindi: hi),
                      TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LeaderboardScreen())), child: Text(hi ? 'लीडरबोर्ड' : 'Leaderboard')),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ...List.generate(_questions.length, (i) {
                  final q = _questions[i];
                  final opts = q.optionsFor(hi);
                  final ok = _answers[i] == q.correctIndex;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                !_answers.containsKey(i) ? Icons.remove_circle_outline : ok ? Icons.check_circle : Icons.cancel,
                                color: !_answers.containsKey(i) ? Colors.grey : ok ? Colors.green : Colors.red,
                                size: 19,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Q${i + 1}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          NtaQuestionHeader(
                            q: q,
                            accentColor: widget.accentColor,
                            isHi: hi,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${hi ? "सही उत्तर" : "Correct"}: ${opts[q.correctIndex]}',
                            style: TextStyle(
                              color: Colors.green.shade800,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            q.explanationFor(hi),
                            style: TextStyle(
                              color: Colors.grey.shade700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      );
    }

    final q = _questions[_idx];
    final opts = q.optionsFor(hi);
    final chosen = _answers[_idx];

    return Column(
      children: [
        _ContentTopBar(
          localHi: hi,
          onToggleLang: (v) => setState(() => _localHi = v),
          accentColor: widget.accentColor,
          isFullScreen: widget.isFullScreen,
          onToggleFullScreen: widget.onToggleFullScreen,
          trailing: ValueListenableBuilder<int>(
            valueListenable: _secondsLeft,
            builder: (_, sec, __) => Text(
              'Q${_idx + 1}/${_questions.length}  ⏱ ${_fmt(sec)}',
              style: TextStyle(
                color: widget.accentColor,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(15),
            children: [
              Wrap(spacing: 8, children: [
                OutlinedButton.icon(onPressed: () => showNtaQuestionPalette(context: context, total: _questions.length, currentIndex: _idx, answers: _answers, flagged: _flagged, accentColor: widget.accentColor, isHindi: hi, onJumpTo: (i) { if (mounted && !_submitted) setState(() => _idx = i); }), icon: const Icon(Icons.grid_view), label: Text(hi ? 'प्रश्न' : 'Questions')),
                OutlinedButton.icon(onPressed: () => setState(() { if (!_flagged.remove(_idx)) _flagged.add(_idx); }), icon: Icon(_flagged.contains(_idx) ? Icons.flag : Icons.outlined_flag), label: Text(hi ? 'समीक्षा' : 'Review')),
                TextButton(onPressed: () => setState(() => _answers.remove(_idx)), child: Text(hi ? 'उत्तर हटाएँ' : 'Clear answer')),
                TextButton(onPressed: _confirmSubmit, child: Text(hi ? 'टेस्ट जमा करें' : 'Submit test')),
              ]),
              NtaQuestionHeader(q: q, accentColor: widget.accentColor, isHi: hi),
              const SizedBox(height: 14),
              ...List.generate(opts.length, (optIdx) {
                final selected = chosen == optIdx;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: BloomScaleTap(
                    onTap: () { _tick(); if (!_submitted) setState(() => _answers[_idx] = optIdx); },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: selected
                            ? widget.accentColor.withAlpha(24)
                            : Theme.of(context).colorScheme.surface,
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
                          Expanded(child: Text(opts[optIdx])),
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          color: Theme.of(context).colorScheme.surface,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween, spacing: 8, runSpacing: 4,
            children: [
              OutlinedButton(
                onPressed: _idx > 0 ? () => setState(() => _idx--) : null,
                child: Text(hi ? 'पिछला' : 'Previous'),
              ),
              if (_idx < _questions.length - 1)
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.accentColor,
                  ),
                  onPressed: () => setState(() => _idx++),
                  child: Text(hi ? 'अगला' : 'Save & Next'),
                )
              else
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                  ),
                  onPressed: _confirmSubmit,
                  child: Text(hi ? 'सबमिट करें' : 'Submit'),
                ),
            ],
          ),
        ),
      ],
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
        title: Text('${unit.romanNumeral} Mock Test'),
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
