import 'dart:async';
import 'dart:math';
import 'mock_exam_logic.dart';
import 'pilot_backend.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'animations.dart';
import 'app_strings_and_notifications.dart';
import 'auth_and_batch_screens.dart';
import 'models_and_data.dart';
import 'question_media_widget.dart';
import 'rich_notes_document.dart';
import 'rich_notes_view.dart';
import 'study_content_sync.dart';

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
  bool _lectureMockActive = false;

  bool _hasUploadedVideo(int index) {
    if (widget.subTopic.videos.isEmpty || index < 0 ||
        index >= widget.subTopic.videos.length) {
      return false;
    }
    return isRealLectureId(widget.subTopic.videos[index].youtubeVideoId);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppScope.of(context).setLastSubTopic(widget.subTopic.id);
    });
    if (_hasUploadedVideo(0)) {
      _initController(widget.subTopic.videos.first.youtubeVideoId);
    }
  }

  void _initController(String videoId) {
    _ytController = YoutubePlayerController.fromVideoId(
      videoId: videoId,
      // Standard click-to-play; YouTube alone determines ad delivery.
      autoPlay: false,
      params: const YoutubePlayerParams(mute: false),
      onLoadError: (_) {
        if (mounted) setState(() => _hasVideoError = true);
      },
    );
  }

  void _switchVideo(int index) {
    if (index == _activeVideoIndex) return;
    if (_lectureMockActive) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Submit the current practice mock before switching lectures.')));
      return;
    }
    setState(() {
      _activeVideoIndex = index;
      _hasVideoError = false;
    });
    if (_hasUploadedVideo(index)) {
      final id = widget.subTopic.videos[index].youtubeVideoId;
      if (_ytController == null) {
        _initController(id);
      } else {
        _ytController!.cueVideoById(videoId: id);
      }
    } else {
      // Stop the old lecture when the selected lecture is not available.
      _ytController?.pauseVideo();
    }
  }

  void _reloadCurrentVideo() {
    if (!_hasUploadedVideo(_activeVideoIndex)) return;
    setState(() => _hasVideoError = false);
    _ytController?.cueVideoById(
      videoId: widget.subTopic.videos[_activeVideoIndex].youtubeVideoId,
    );
  }

  void _toggleFullScreenStudy() {
    HapticFeedback.selectionClick();
    setState(() => _isFullScreenStudy = !_isFullScreenStudy);
  }

  void _returnToNotes(TabController tabs) {
    if (_isFullScreenStudy) setState(() => _isFullScreenStudy = false);
    if (tabs.index != 0) tabs.animateTo(0);
  }

  void _openAskDoubtSheet(bool hi) {
    final doubtCtrl = TextEditingController();
    final topicTag =
        '${widget.unit.romanNumeral} • ${widget.subTopic.code} ${widget.subTopic.title}';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hi
                  ? 'सिम्मी मैम से संदेह पूछें 🌸'
                  : 'Ask Simmee Ma\'am a Doubt 🌸',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF880E4F),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              topicTag,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: doubtCtrl,
              maxLines: 3,
              autofocus: true,
              decoration: InputDecoration(
                hintText: hi
                    ? 'अपना प्रश्न यहाँ स्पष्ट रूप से लिखें...'
                    : 'Type your doubt about this lecture or note...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: widget.unit.color,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: () {
                  final text = doubtCtrl.text.trim();
                  if (text.isEmpty) return;
                  AppScope.of(context).addDoubt(topicTag, text);
                  Clipboard.setData(
                    ClipboardData(text: '[$topicTag] Doubt: $text'),
                  );
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        hi
                            ? 'संदेह सेव और कॉपी हो गया! मैम के ग्रुप में पेस्ट करें।'
                            : 'Doubt saved & copied for Simmee Ma\'am!',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.send_rounded, size: 18),
                label: Text(hi ? 'संदेह भेजें' : 'Save & Copy Doubt'),
              ),
            ),
          ],
        ),
      ),
    );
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
    final isDone = app.isCompleted(widget.subTopic.id);
    final isSaved = app.isBookmarked(widget.subTopic.id);
    final hasVideo = _hasUploadedVideo(_activeVideoIndex);
    final activeVideo = widget.subTopic.videos.isNotEmpty ? widget.subTopic.videos[_activeVideoIndex] : null;
    final activeTitle = widget.subTopic.videos.isNotEmpty
        ? widget.subTopic.videos[_activeVideoIndex].title
        : widget.subTopic.titleFor(hi);

    final Widget videoOrUpcoming = !hasVideo
        ? UpcomingLectureAnimation(
            isHindi: hi,
            topicTitle: widget.subTopic.titleFor(hi),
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
                // The student explicitly chose reading/test mode. Do not
                // let the mounted, hidden player take over on rotation.
                autoFullScreen: !_isFullScreenStudy,
                enableFullScreenOnVerticalDrag: !_isFullScreenStudy,
              ));

    return DefaultTabController(
      length: 3,
      child: Builder(builder: (context) {
        final tabs = DefaultTabController.of(context);
        return AnimatedBuilder(animation: tabs, builder: (context, _) {
          final exitToNotes = tabs.index != 0 || _isFullScreenStudy;
          return PopScope(
            canPop: !exitToNotes,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop && exitToNotes) {
                if (_isFullScreenStudy) { _toggleFullScreenStudy(); } else { _returnToNotes(tabs); }
              }
            },
            child: Stack(
        children: [
          Scaffold(
            appBar: AppBar(
              backgroundColor: widget.unit.color,
              foregroundColor: Colors.white,
              leading: BackButton(onPressed: () {
                if (exitToNotes) {
                  if (_isFullScreenStudy) { _toggleFullScreenStudy(); } else { _returnToNotes(tabs); }
                } else {
                  Navigator.maybePop(context);
                }
              }),
              toolbarHeight: _isFullScreenStudy ? 48 : kToolbarHeight,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.unit.romanNumeral} • ${widget.subTopic.code}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.white70,
                    ),
                  ),
                  Text(
                    widget.subTopic.titleFor(hi),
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
                  tooltip: _isFullScreenStudy ? AppStrings.t('exit_full', hi) : AppStrings.t('full_screen', hi),
                  icon: Icon(_isFullScreenStudy ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded),
                  onPressed: _toggleFullScreenStudy,
                ),
                IconButton(
                  icon: Icon(
                    isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                  ),
                  onPressed: () => app.toggleBookmark(widget.subTopic.id),
                ),
              ],
            ),
            body: LectureStudyTabLayout(
              isFullScreenStudy: _isFullScreenStudy,
              videoFrame: FeminineVideoFrame(
                player: videoOrUpcoming,
                unitBadge: '${widget.unit.romanNumeral} • ${widget.subTopic.code}',
                accentColor: widget.unit.color,
                onRetry: hasVideo ? _reloadCurrentVideo : null,
              ),
              studyPanelBuilder: (context, hideLectureHeader) => Material(
                    color: const Color(0xFFFDF7FA),
                    child: Column(
                      children: [
                        if (!hideLectureHeader)
                          Container(
                            color: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            child: Row(
                              children: [
                                if (hasVideo &&
                                    widget.subTopic.videos.length > 1)
                                  Expanded(
                                    child: SizedBox(
                                      height: 32,
                                      child: ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount:
                                            widget.subTopic.videos.length,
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
                                    app.toggleComplete(widget.subTopic.id);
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
                          color: Colors.white,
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
                                    key: ValueKey('notes-${_activeVideoIndex}'),
                                    notesEn: activeVideo?.notesHtml ?? widget.subTopic.notesContent,
                                    notesHi: activeVideo?.notesHtmlHi ?? activeVideo?.notesHtml ?? widget.subTopic.notesContentHi ?? widget.subTopic.notesContent,
                                    accentColor: widget.unit.color,
                                    isFullScreen: _isFullScreenStudy,
                                    onToggleFullScreen: _toggleFullScreenStudy,
                                  ),
                                  PyqTab(
                                    key: ValueKey('lecture-pyq-$_activeVideoIndex'),
                                    questions: activeVideo?.pyqQuestions ?? widget.subTopic.pyqQuestions,
                                    accentColor: widget.unit.color,
                                    isFullScreen: _isFullScreenStudy,
                                    onToggleFullScreen: _toggleFullScreenStudy,
                                  ),
                                  PracticeMockTab(
                                    key: ValueKey('lecture-mock-$_activeVideoIndex'),
                                    questions: activeVideo?.mockQuestions ?? widget.subTopic.mockQuestions,
                                    onAttemptActiveChanged: (active) { _lectureMockActive = active; },
                                    accentColor: widget.unit.color,
                                    title:
                                        activeVideo?.mockQuestions != null ? '${widget.subTopic.code} • ${activeVideo!.title} Practice Mock' : '${widget.subTopic.code} Practice Mock',
                                    unitNumber: widget.unit.unitNumber,
                                    isFullScreen: _isFullScreenStudy,
                                    onToggleFullScreen: _toggleFullScreenStudy,
                                    onReturnToNotes: () => _returnToNotes(tabs),
                                    onHighScore: () =>
                                        setState(() => _celebrate = true),
                                  ),
                                ],
                              ),
                              // Bouncing Fishes & Cute Emojis inside Notes, PYQs & Mock!
                              Positioned.fill(
                                child: Builder(builder: (context) {
                                  final tabs = DefaultTabController.of(context);
                                  return AnimatedBuilder(animation: tabs, builder: (_, __) =>
                                    CuteStudyBuddyOverlay(
                                      active: tabs.index == 0 && ConfigScope.of(context).showBouncingEmojis));
                                }),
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
                            decoration: const BoxDecoration(
                              color: Colors.white,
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
        });
      }),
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
  final VoidCallback? onSmaller, onLarger;

  const _ContentTopBar({
    required this.localHi,
    required this.onToggleLang,
    required this.accentColor,
    this.isFullScreen,
    this.onToggleFullScreen,
    this.trailing,
    this.onSmaller,
    this.onLarger,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      color: const Color(0xFFFFF2F7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(mainAxisSize:MainAxisSize.min,
            children: [
              InkWell(
                onTap: () => onToggleLang(!localHi),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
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
                          : Colors.white,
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
              if(onSmaller!=null) IconButton(
                tooltip:localHi?'अक्षर छोटे करें':'Smaller text',
                icon:const Icon(Icons.text_decrease,size:18),
                visualDensity:VisualDensity.compact,padding:EdgeInsets.zero,
                constraints:const BoxConstraints(minWidth:36,minHeight:36),
                onPressed:onSmaller),
              if(onLarger!=null) IconButton(
                tooltip:localHi?'अक्षर बड़े करें':'Larger text',
                icon:const Icon(Icons.text_increase,size:18),
                visualDensity:VisualDensity.compact,padding:EdgeInsets.zero,
                constraints:const BoxConstraints(minWidth:36,minHeight:36),
                onPressed:onLarger),
            ],
          ))),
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
    final notes = hi ? widget.notesHi : widget.notesEn;
    final rich = notes.startsWith(richNotesMarker);

    return Column(
      children: [
        _ContentTopBar(
          localHi: hi,
          onToggleLang: (v) => setState(() => _localHi = v),
          accentColor: widget.accentColor,
          isFullScreen: widget.isFullScreen,
          onToggleFullScreen: widget.onToggleFullScreen,
          onSmaller: ()=>setState(()=>_fontSize=(_fontSize-1).clamp(12.0,22.0).toDouble()),
          onLarger: ()=>setState(()=>_fontSize=(_fontSize+1).clamp(12.0,22.0).toDouble()),
        ),
        Expanded(
          child: SafeArea(
            top: false, bottom: false,
            child: Container(
            color: Colors.white,
            padding: rich ? EdgeInsets.zero : const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: rich
              ? RichNotesView(html:notes,fontSize:_fontSize)
              : HtmlWidget(
              notes,
              renderMode: RenderMode.listView,
              textStyle: TextStyle(
                fontSize: _fontSize,
                height: 1.58,
                color: const Color(0xFF2D1B2A),
              ),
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
        QuestionMediaText(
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
                QuestionMediaText(
                  q.type == QuestionType.statement
                      ? '${isHi ? "कथन I" : "Statement I"}: $assertion'
                      : '${isHi ? "अभिकथन (A)" : "Assertion (A)"}: $assertion',
                  style: const TextStyle(fontSize: 13.5, height: 1.4),
                ),
                const Divider(height: 14),
                QuestionMediaText(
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
                    decoration: const BoxDecoration(color: Colors.white),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: QuestionMediaText(row[0], style: const TextStyle(fontSize: 13)),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: QuestionMediaText(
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
  double _questionScale=1;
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
          onSmaller: ()=>setState(()=>_questionScale=(_questionScale-.1).clamp(.8,1.5).toDouble()),
            onLarger: ()=>setState(()=>_questionScale=(_questionScale+.1).clamp(.8,1.5).toDouble()),
        ),
        Expanded(
          child: MediaQuery(
            data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(MediaQuery.textScalerOf(context).scale(_questionScale))),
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
                                    Expanded(child: QuestionMediaText(opts[optIdx])),
                                    if (icon != null)
                                      Icon(icon, color: iconColor, size: 19),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                        if (answered) FloralAnswerFeedback(
                          key: ValueKey('pyq-feedback-${q.id}-$picked'),
                          correct: picked == q.correctIndex, isHindi: hi),
                        Wrap(
                          spacing: 6,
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
                            child: QuestionMediaText(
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
          )),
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
  final VoidCallback? onReturnToNotes;
  final ValueChanged<bool>? onAttemptActiveChanged;

  const PracticeMockTab({
    super.key,
    required this.questions,
    required this.accentColor,
    required this.title,
    this.unitNumber = 0,
    this.isFullScreen,
    this.onToggleFullScreen,
    this.onHighScore,
    this.onReturnToNotes,
    this.onAttemptActiveChanged,
  });

  @override
  State<PracticeMockTab> createState() => _PracticeMockTabState();
}

class _PracticeMockTabState extends State<PracticeMockTab>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  double _questionScale=1;
  bool _started = false;
  bool _submitted = false;
  bool _confirming = false;
  int _idx = 0;
  final Map<int, int> _answers = {};
  final Set<int> _flagged = {};
  Timer? _timer;
  final Stopwatch _clock = Stopwatch();
  DateTime? _deadline;
  final ValueNotifier<int> _secondsLeft = ValueNotifier<int>(0);
  List<QuizQuestion> _snapshot = const [];
  String? _owner, _attemptId;
  int _ownerGeneration = -1;
  StudyAppController? _study;
  PracticeResult? _result;
  bool _timedOut = false;
  String _saveStatus = '';
  bool? _localHi;

  List<QuizQuestion> get _questions => _started ? _snapshot : uniquePracticeQuestions(widget.questions);

  bool get _sameAccount => _owner != null && PilotBackend.email == _owner &&
    _study?.accountGeneration == _ownerGeneration && _study?.canRecordPractice == true;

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
    _timer?.cancel();
    _clock.stop();
    _secondsLeft.dispose();
    super.dispose();
  }

  void _start() {
    if (_started && !_submitted) return;
    final app = AppScope.of(context);
    final owner = PilotBackend.email;
    final questions = uniquePracticeQuestions(widget.questions);
    if (owner == null || !app.canRecordPractice || questions.isEmpty) return;
    final random = Random.secure();
    _timer?.cancel();
    _clock..reset()..start();
    _deadline = DateTime.now().add(Duration(seconds: questions.length * 60));
    _secondsLeft.value = questions.length * 60;
    setState(() {
      _study = app;
      _owner = owner;
      _ownerGeneration = app.accountGeneration;
      _attemptId = List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
      _snapshot = List<QuizQuestion>.unmodifiable(questions);
      _started = true;
      _submitted = false;
      _confirming = false;
      _timedOut = false;
      _result = null;
      _saveStatus = '';
      _idx = 0;
      _answers.clear();
      _flagged.clear();
    });
    widget.onAttemptActiveChanged?.call(true);
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
  }

  int _remaining() {
    final duration = _snapshot.length * 60;
    final wallElapsed = duration * 1000 - _deadline!.difference(DateTime.now()).inMilliseconds;
    return remainingPracticeSeconds(duration, max(wallElapsed, _clock.elapsedMilliseconds));
  }

  void _tick() {
    if (!mounted || !_started || _submitted) return;
    if (!_sameAccount) {
      _timer?.cancel();
      _clock.stop();
      setState(() => _submitted = true);
      widget.onAttemptActiveChanged?.call(false);
      return;
    }
    final remaining = _remaining();
    if (_secondsLeft.value != remaining) _secondsLeft.value = remaining;
    if (remaining == 0) _submit(timedOut: true);
  }

  bool _canEdit() {
    _tick();
    return mounted && _started && !_submitted && _sameAccount;
  }

  void _goTo(int expected, int target) {
    if (!_canEdit()) return;
    final next = practiceMoveIndex(_idx, expected, target, _snapshot.length);
    if (next != _idx) setState(() => _idx = next);
  }

  Future<void> _confirmSubmit() async {
    if (_confirming || !_canEdit()) return;
    _confirming = true;
    final attempt = _attemptId;
    final hi = _localHi ?? SessionScope.of(context).isHindi;
    final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(hi ? 'टेस्ट सबमिट करें?' : 'Submit practice test?'),
      content: Text(hi ? 'अनुत्तरित: ${_snapshot.length - _answers.length}' :
        '${_snapshot.length - _answers.length} unanswered. Submit now? The timer continues until submission.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(hi ? 'वापस' : 'Continue test')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(hi ? 'सबमिट' : 'Submit'))],
    ));
    if (!mounted || attempt != _attemptId) return;
    _confirming = false;
    if (yes == true && _canEdit()) _submit();
  }

  void _submit({bool timedOut = false}) {
    if (!mounted || !_started || _submitted || !_sameAccount) return;
    final remaining = _remaining();
    final expired = timedOut || remaining == 0;
    final result = scorePractice(_snapshot.map((q) => q.correctIndex).toList(), _answers);
    final duration = _snapshot.length * 60;
    final elapsed = expired ? duration : (duration - remaining).clamp(0, duration).toInt();
    _timer?.cancel();
    _clock.stop();
    _secondsLeft.value = expired ? 0 : remaining;
    final app = _study!;
    final owner = _owner!;
    final attemptId = _attemptId!;
    final generation = _ownerGeneration;
    final session = SessionScope.of(context);
    final url = ConfigScope.of(context).doubtApiUrl;
    final name = session.displayName;
    final attempt = MockAttempt(attemptId: attemptId, title: widget.title,
      unitNumber: widget.unitNumber, correct: result.correct, total: result.total,
      incorrect: result.incorrect, skipped: result.skipped, secondsTaken: elapsed,
      dateIso: DateTime.now().toIso8601String().substring(0, 10));
    final mistakes = <String>[
      for (int i = 0; i < _snapshot.length; i++)
        if (_answers.containsKey(i) && _answers[i] != _snapshot[i].correctIndex) _snapshot[i].id,
    ];
    // Freeze before any callbacks, persistence or network work.
    setState(() {
      _submitted = true;
      _timedOut = expired;
      _result = result;
      _saveStatus = 'saving';
    });
    widget.onAttemptActiveChanged?.call(false);
    if (result.correct / result.total >= 0.6) widget.onHighScore?.call();
    _saveAttempt(app, owner, generation, attemptId, attempt, mistakes, url, name, result);
  }

  Future<void> _saveAttempt(StudyAppController app, String owner, int generation,
      String attemptId, MockAttempt attempt, List<String> mistakes,
      String url, String name, PracticeResult result) async {
    bool sameOwner() => PilotBackend.email == owner &&
      app.accountGeneration == generation && app.canRecordPractice;
    bool saved = false;
    try {
      if (sameOwner()) {
        final write = app.recordAttempt(attempt);
        final mistakeWrite = app.addPracticeMistakes(mistakes);
        saved = await write;
        await mistakeWrite;
      }
    } catch (_) {}
    Map<String, dynamic>? response;
    if (sameOwner()) {
      response = await GrowthApi.submitMockScore(url: url, email: owner, name: name,
        testTitle: attempt.title, attemptId: attemptId,
        score: result.marks, total: result.maxMarks);
    }
    if (!mounted || _attemptId != attemptId || !sameOwner()) return;
    setState(() => _saveStatus = saved
      ? (response == null ? 'local_only' : 'unverified')
      : (response == null ? 'save_failed' : 'server_only'));
  }

  String _statusText(bool hi) {
    switch (_saveStatus) {
      case 'saving': return hi ? 'परिणाम सहेजा जा रहा है…' : 'Saving practice result…';
      case 'unverified': return hi ? 'अभ्यास परिणाम सहेजा गया। अभ्यास टेस्ट रैंक में नहीं गिने जाते।' : 'Practice result saved. Practice tests do not count toward your rank.';
      case 'local_only': return hi ? 'इस फोन पर परिणाम सहेजा गया। ऑनलाइन सबमिशन की पुष्टि नहीं हुई।' : 'Saved on this phone. Online submission not confirmed.';
      case 'server_only': return hi ? 'स्कोर भेजा गया। अध्ययन इतिहास में सहेजने की पुष्टि नहीं हुई।' : 'Score submitted. Saving to your study history could not be confirmed.';
      default: return hi ? 'इतिहास सहेजने की पुष्टि नहीं मिली।' : 'Could not confirm that your result was saved.';
    }
  }

  String _fmt(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final hi = _localHi ?? SessionScope.of(context).isHindi;

    if (_started && !_sameAccount) {
      return Center(child: Text(hi ? 'खाता बदल गया। टेस्ट फिर खोलें।' : 'Account changed. Reopen this test.'));
    }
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
            onSmaller: ()=>setState(()=>_questionScale=(_questionScale-.1).clamp(.8,1.5).toDouble()),
            onLarger: ()=>setState(()=>_questionScale=(_questionScale+.1).clamp(.8,1.5).toDouble()),
          ),
          Expanded(
            child: MediaQuery(
            data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(MediaQuery.textScalerOf(context).scale(_questionScale))),
            child: PracticeStartScroll(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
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
                        const SizedBox(height: 8),
                        Text(hi ? 'समय: ${_questions.length} मिनट • सही +2, गलत या छोड़ा 0' : '${_questions.length} minutes • +2 correct, 0 wrong or skipped. Local practice.'),
                        if (_questions.any((q) => q.id.contains('_practice_v1_'))) Padding(padding: const EdgeInsets.only(top: 8), child: Text(hi ? 'अभ्यास प्रश्न — आधिकारिक PYQ नहीं' : 'Starter practice questions — not official PYQs.')),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            key: const ValueKey('start-practice-mock'),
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
            )),
          ),
        ],
      );
    }

    if (_submitted) {
      final result = _result!;
      final correct = result.correct;
      final pct = result.percent;

      return Column(
        children: [
          _ContentTopBar(
            localHi: hi,
            onToggleLang: (v) => setState(() => _localHi = v),
            accentColor: widget.accentColor,
            isFullScreen: widget.isFullScreen,
            onToggleFullScreen: widget.onToggleFullScreen,
            onSmaller: ()=>setState(()=>_questionScale=(_questionScale-.1).clamp(.8,1.5).toDouble()),
            onLarger: ()=>setState(()=>_questionScale=(_questionScale+.1).clamp(.8,1.5).toDouble()),
          ),
          Expanded(
            child: MediaQuery(
            data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(MediaQuery.textScalerOf(context).scale(_questionScale))),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _snapshot.length+1,
              itemBuilder: (context,index) {
                if(index==0) return Container(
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
                      const SizedBox(height: 8),
                      Text(hi ? 'सही: $correct • गलत: ${result.incorrect} • छोड़े: ${result.skipped}' : 'Correct: $correct • Incorrect: ${result.incorrect} • Skipped: ${result.skipped}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
                      Text(_timedOut ? (hi ? 'समय समाप्त — स्वतः सबमिट' : 'Time expired — auto submitted') : (hi ? 'टेस्ट सबमिट हुआ' : 'Test submitted'), style: const TextStyle(color: Colors.white70)),
                      Text(_statusText(hi), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        onPressed: _start,
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(hi ? 'पुनः प्रयास करें' : 'Try Again'),
                      ),
                      if (widget.onReturnToNotes != null)
                        TextButton.icon(
                          style: TextButton.styleFrom(foregroundColor: Colors.white),
                          onPressed: widget.onReturnToNotes,
                          icon: const Icon(Icons.arrow_back_rounded),
                          label: Text(hi ? 'नोट्स पर लौटें' : 'Return to Notes'),
                        ),
                      Wrap(spacing: 8, alignment: WrapAlignment.center, children: [ShareMockScoreButton(testTitle: widget.title, correct: correct, total: result.total, isHindi: hi), OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: Colors.white), onPressed: () => Navigator.push(context, FloralPageRoute(page: const LeaderboardScreen())), icon: const Icon(Icons.emoji_events_rounded), label: Text(hi ? 'लीडरबोर्ड' : 'Leaderboard'))]),
                    ],
                  ),
                );
                  final i=index-1;
                  final q = _snapshot[i];
                  final opts = q.optionsFor(hi);
                  final skipped = !_answers.containsKey(i);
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
                                skipped ? Icons.remove_circle_outline : (ok ? Icons.check_circle : Icons.cancel),
                                color: skipped ? Colors.grey : (ok ? Colors.green : Colors.red),
                                size: 19,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Q${i + 1} • ${skipped ? (hi ? "छोड़ा" : "Skipped") : ok ? (hi ? "सही" : "Correct") : (hi ? "गलत" : "Incorrect")}',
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
                          QuestionMediaText(
                            '${hi ? "सही उत्तर" : "Correct"}: ${opts[q.correctIndex]}',
                            style: TextStyle(
                              color: Colors.green.shade800,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (!skipped) QuestionMediaText('${hi ? "आपका उत्तर" : "Your answer"}: ${opts[_answers[i]!]}'),
                          if (!skipped) FloralAnswerFeedback(
                            key: ValueKey('result-feedback-${q.id}-$i'),
                            correct: ok, isHindi: hi),
                          QuestionMediaText(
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
              },
            )),
          ),
        ],
      );
    }

    final currentIndex = _idx;
    final q = _questions[currentIndex];
    final opts = q.optionsFor(hi);
    final chosen = _answers[currentIndex];

    return Column(
      children: [
        _ContentTopBar(
          localHi: hi,
          onToggleLang: (v) => setState(() => _localHi = v),
          accentColor: widget.accentColor,
          isFullScreen: widget.isFullScreen,
          onToggleFullScreen: widget.onToggleFullScreen,
            onSmaller: ()=>setState(()=>_questionScale=(_questionScale-.1).clamp(.8,1.5).toDouble()),
            onLarger: ()=>setState(()=>_questionScale=(_questionScale+.1).clamp(.8,1.5).toDouble()),
          trailing: ValueListenableBuilder<int>(
            valueListenable: _secondsLeft,
            builder: (_, sec, __) => Text(
              '⏱ ${_fmt(sec)}',
              style: TextStyle(
                color: widget.accentColor,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
        Expanded(
          child: MediaQuery(
            data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(MediaQuery.textScalerOf(context).scale(_questionScale))),
            child: ListView(
            key: ValueKey('practice-question-${_attemptId}-$currentIndex'),
            padding: const EdgeInsets.all(12),
            children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(hi ? 'प्रश्न ${currentIndex + 1} / ${_questions.length}' : 'Question ${currentIndex + 1} of ${_questions.length}',
              key: const ValueKey('practice-question-position'),
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: widget.accentColor)),
            const SizedBox(height: 4),
            LinearProgressIndicator(value: (currentIndex + 1) / _questions.length, color: widget.accentColor),
            const SizedBox(height: 4),
            Text(hi ? 'उत्तर दिए: ${_answers.length} • शेष: ${_questions.length - _answers.length}' :
              'Answered: ${_answers.length} • Unanswered: ${_questions.length - _answers.length}'),
          ]),
        ),
              Wrap(spacing: 6, children: [
                TextButton.icon(onPressed: () { if (_canEdit()) showNtaQuestionPalette(context: context, total: _questions.length, currentIndex: _idx, answers: _answers, flagged: _flagged, accentColor: widget.accentColor, isHindi: hi, onJumpTo: (i) => _goTo(currentIndex, i)); }, icon: const Icon(Icons.grid_view_rounded), label: Text(hi ? 'प्रश्न' : 'Questions')),
                TextButton.icon(onPressed: () { if (_canEdit()) setState(() { if (!_flagged.add(_idx)) _flagged.remove(_idx); }); }, icon: Icon(_flagged.contains(_idx) ? Icons.flag : Icons.outlined_flag), label: Text(hi ? 'रिव्यू' : 'Review')),
                TextButton(onPressed: chosen == null ? null : () { if (_canEdit() && _idx == currentIndex) setState(() => _answers.remove(currentIndex)); }, child: Text(hi ? 'उत्तर हटाएं' : 'Clear answer')),
                TextButton(onPressed: _confirmSubmit, child: Text(hi ? 'टेस्ट सबमिट' : 'Submit test')),
              ]),
              NtaQuestionHeader(key: ValueKey(q.id), q: q, accentColor: widget.accentColor, isHi: hi),
              const SizedBox(height: 14),
              ...List.generate(opts.length, (optIdx) {
                final selected = chosen == optIdx;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    key: ValueKey('practice-answer-$currentIndex-$optIdx'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () { if (_canEdit() && _idx == currentIndex) setState(() => _answers[currentIndex] = optIdx); },
                    child: Container(
                      padding: const EdgeInsets.all(12),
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
                          Expanded(child: QuestionMediaText(opts[optIdx])),
                        ],
                      ),
                    ),
                  ),
                );
              }),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          color: Colors.white,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: currentIndex > 0 ? () => _goTo(currentIndex, currentIndex - 1) : null,
                child: Text(hi ? 'पिछला' : 'Previous'),
              ),
              if (currentIndex < _questions.length - 1)
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.accentColor,
                  ),
                  onPressed: () => _goTo(currentIndex, currentIndex + 1),
                  child: Text(chosen == null ? (hi ? 'छोड़ें और आगे' : 'Skip & Next') : (hi ? 'सहेजें और आगे' : 'Save & Next')),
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
          )),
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
    final questions = uniquePracticeQuestions(unit.subTopics.expand((s) => s.mockQuestions));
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
