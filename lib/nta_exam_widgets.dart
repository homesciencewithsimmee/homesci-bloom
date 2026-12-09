import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'ai_doubt_service.dart';
import 'auth_and_batch_screens.dart';
import 'remote_app_config.dart';

// ==========================================
// 1. REAL NTA EXAM HALL QUESTION PALETTE SHEET
// ==========================================

void showNtaQuestionPalette({
  required BuildContext context,
  required int total,
  required int currentIndex,
  required Map<int, int> answers,
  required Set<int> flagged,
  required Color accentColor,
  required bool isHindi,
  required ValueChanged<int> onJumpTo,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).cardColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final answeredCount = answers.length;
      final reviewCount = flagged.length;
      final leftCount = total - answeredCount;

      String jumpText='';
      String? jumpError;
      return StatefulBuilder(builder:(ctx,setSheetState){
        void jump(){
          final number=int.tryParse(jumpText.trim());
          if(number==null||number<1||number>total){
            setSheetState(()=>jumpError=isHindi?'1 से $total तक प्रश्न संख्या लिखें':'Enter a question number from 1 to $total');
            return;
          }
          Navigator.pop(ctx);
          onJumpTo(number-1);
        }
        return SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(18, 16, 18, 18+MediaQuery.viewInsetsOf(ctx).bottom),
          child: ConstrainedBox(constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(ctx).height*.85-MediaQuery.viewInsetsOf(ctx).bottom>80?MediaQuery.sizeOf(ctx).height*.85-MediaQuery.viewInsetsOf(ctx).bottom:80),child:SingleChildScrollView(child:Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isHindi ? 'NTA प्रश्न पैलेट' : 'NTA Question Palette',
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  _LegendDot(
                    color: Colors.green,
                    label: '${isHindi ? "उत्तर दिया" : "Answered"} ($answeredCount)',
                  ),
                  _LegendDot(
                    color: Colors.purple,
                    label: '${isHindi ? "रिव्यू" : "Review"} ($reviewCount)',
                  ),
                  _LegendDot(
                    color: Colors.grey.shade400,
                    label: '${isHindi ? "शेष" : "Left"} ($leftCount)',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(children:[
                Expanded(child:TextField(
                  keyboardType:TextInputType.number,
                  inputFormatters:[FilteringTextInputFormatter.digitsOnly],
                  textInputAction:TextInputAction.go,
                  decoration:InputDecoration(isDense:true,labelText:isHindi?'प्रश्न संख्या':'Question number',hintText:'1 – $total',errorText:jumpError,border:const OutlineInputBorder()),
                  onChanged:(v){jumpText=v;if(jumpError!=null)setSheetState(()=>jumpError=null);},
                  onSubmitted:(_)=>jump(),
                )),
                const SizedBox(width:8),
                FilledButton(onPressed:jump,child:Text(isHindi?'जाएँ':'Go')),
              ]),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: GridView.builder(
                  shrinkWrap: false,
                  primary: false,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: total,
                  itemBuilder: (_, idx) {
                    final isDone = answers.containsKey(idx);
                    final isRev = flagged.contains(idx);
                    final isCur = idx == currentIndex;

                    Color bg = Colors.grey.shade200;
                    Color fg = Colors.black87;
                    if (isRev) {
                      bg = Colors.purple;
                      fg = Colors.white;
                    } else if (isDone) {
                      bg = Colors.green;
                      fg = Colors.white;
                    }

                    return InkWell(
                      onTap: () {
                        Navigator.pop(ctx);
                        onJumpTo(idx);
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(10),
                          border: isCur
                              ? Border.all(color: accentColor, width: 2.5)
                              : null,
                        ),
                        child: Text(
                          '${idx + 1}',
                          style: TextStyle(
                            color: fg,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ))),
        ),
      );});
    },
  );
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 5, backgroundColor: color),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

// ==========================================
// 2. READING COMPREHENSION PASSAGE CARD (FOR UGC NET PAPER 2!)
// ==========================================

class ComprehensionPassageCard extends StatefulWidget {
  final String passage;
  final bool isHindi;
  final Color accentColor;

  const ComprehensionPassageCard({
    super.key,
    required this.passage,
    required this.isHindi,
    required this.accentColor,
  });

  @override
  State<ComprehensionPassageCard> createState() =>
      _ComprehensionPassageCardState();
}

class _ComprehensionPassageCardState extends State<ComprehensionPassageCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: widget.accentColor.withAlpha(18),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: widget.accentColor.withAlpha(80)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.isHindi
                        ? '📖 गद्यांश (Comprehension Passage)'
                        : '📖 Reading Comprehension Passage',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                      color: widget.accentColor,
                    ),
                  ),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: widget.accentColor,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 150),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                child: Text(
                  widget.passage,
                  style: const TextStyle(fontSize: 13.5, height: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ==========================================
// 3. VIRAL SCORE SHARE BUTTON (WHATSAPP / TELEGRAM GROWTH!)
// ==========================================

class ShareMockScoreButton extends StatelessWidget {
  final String testTitle;
  final int correct;
  final int total;
  final bool isHindi;

  const ShareMockScoreButton({
    super.key,
    required this.testTitle,
    required this.correct,
    required this.total,
    required this.isHindi,
  });

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0 : ((correct / total) * 100).round();
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: Colors.white70),
      ),
      onPressed: () {
        final msg =
            '🌸 I scored ${correct * 2}/${total * 2} Marks ($pct%) in "$testTitle" on Home Science with Simmee! 🏆\n'
            'Prepare for UGC NET Home Science (13 Units, Bilingual Notes, Mocks & 24/7 Doubt Solver) with me:\n'
            'https://github.com/homesciencewithsimmee/homesci-bloom/releases';
        Clipboard.setData(ClipboardData(text: msg));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isHindi
                  ? 'स्कोर कार्ड कॉपी हो गया! WhatsApp पर शेयर करें ✨'
                  : 'Score card copied! Paste on WhatsApp or Telegram ✨',
            ),
          ),
        );
      },
      icon: const Icon(Icons.share_rounded, size: 16),
      label: Text(isHindi ? 'स्कोर शेयर करें' : 'Share Score'),
    );
  }
}

// ==========================================
// 4. REPORT QUESTION ERROR DIALOG (LOGS STRAIGHT TO SIMMEE TEACHER!)
// ==========================================

void showReportQuestionDialog({
  required BuildContext context,
  required String questionText,
  required bool isHindi,
}) {
  final reasons = isHindi
      ? ['उत्तर कुंजी गलत है', 'टाइपिंग / स्पेलिंग त्रुटि', 'हिंदी अनुवाद में त्रुटि', 'अन्य समस्या']
      : ['Wrong Answer Key', 'Spelling / Typo Error', 'Hindi Translation Issue', 'Other Issue'];
  String picked = reasons.first;
  final noteCtrl = TextEditingController();

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: Text(isHindi ? '🚩 प्रश्न की रिपोर्ट करें' : '🚩 Report Question'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButton<String>(
              isExpanded: true,
              value: picked,
              items: reasons
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (v) => setS(() => picked = v!),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: isHindi ? 'अतिरिक्त विवरण (वैकल्पिक)' : 'Optional note',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isHindi ? 'रद्द करें' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final url = ConfigScope.of(context).doubtApiUrl;
              final email =
                  SessionScope.of(context).userGmail ?? 'student@gmail.com';
              Navigator.pop(ctx);
              final shortQ = questionText.length > 90
                  ? '${questionText.substring(0, 90)}...'
                  : questionText;
              await AiDoubtApi.submitToTeacher(
                url: url,
                studentEmail: email,
                topic: '🚩 REPORT: $picked',
                question: '$shortQ | Note: ${noteCtrl.text.trim()}',
                aiAnswer: 'Question Error Report',
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isHindi
                          ? 'रिपोर्ट सिम्मी मैम को भेज दी गई! धन्यवाद 🌸'
                          : 'Reported to Simmee Ma\'am! Thank you 🌸',
                    ),
                  ),
                );
              }
            },
            child: Text(isHindi ? 'भेजें' : 'Submit Report'),
          ),
        ],
      ),
    ),
  );
}
