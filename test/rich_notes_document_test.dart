import 'package:flutter_test/flutter_test.dart';
import '../lib/rich_notes_document.dart';
void main(){
  test('rich notes preserve CSS but isolate executable and network content',(){
    final html=buildRichNotes('<style>@keyframes glow{to{opacity:.5}} .card{animation:glow 2s infinite}</style><div class="card" onclick="steal()">Notes <script>steal()</script><img src="https://example.com/x"><a href="https://example.com">link</a><details><summary>More</summary>Info</details></div>');
    expect(html,contains('@keyframes glow'));
    expect(html,contains('class="card"'));
    expect(html,contains('<details>'));
    expect(html,isNot(contains('onclick')));
    expect(html,isNot(contains('steal()')));
    expect(html,isNot(contains('https://example.com')));
    final page=isolatedNotesPage(html,18);
    expect(page,contains("script-src 'none'"));
    expect(page,contains("default-src 'none'"));
    expect(page,contains('zoom:1.2'));
  });
  test('scroll reveal sections remain readable without JavaScript',(){
    final source='<style>/* notes */ .food-section {opacity: 0; transform:translateY(24px)} .food-section.visible {opacity:1;transform:none} .other{opacity:0} @keyframes bob{0%{opacity:0}100%{opacity:1}}</style><section class="food-section">Chapter one</section><section class="food-section">Chapter two</section><script>new IntersectionObserver(()=>{});</script>';
    final stored=buildRichNotes(source);
    final page=isolatedNotesPage(stored,15);
    expect(page,contains('.food-section{opacity:1!important;transform:none!important;visibility:visible!important}'));
    expect(page,isNot(contains('.other{opacity:1!important')));
    expect(page,contains('@keyframes bob'));
    expect(page,contains('Chapter two'));
    expect(page,isNot(contains('IntersectionObserver')));
    expect(page,contains("script-src 'none'"));
    expect(page,contains('overflow-y:auto!important'));
  });
  test('native script-free details survive import and render',(){
    final stored=buildRichNotes('<details><summary>Tap to learn</summary><p>Full explanation</p></details>');
    final page=isolatedNotesPage(stored,15);
    expect(page,contains('<details><summary>Tap to learn</summary><p>Full explanation</p></details>'));
  });
  test('notes document uses the available width without outer gutters',(){
    final page=isolatedNotesPage('<body style="margin:40px;padding:20px"><p>Notes</p></body>',15);
    expect(page,contains('width:100%;max-width:100%;margin:0!important;padding:0!important'));
    expect(page,contains('overflow-y:auto!important'));
    expect(page,contains("script-src 'none'"));
  });
  test('teacher prompt describes bilingual fluid and script-free notes',(){
    for(final requirement in ['English and Hindi','280px','margin:0','vertical document scrolling','Do not use JavaScript','prefers-reduced-motion','cloud publishing']){
      expect(appReadyNotesPrompt,contains(requirement));
    }
  });
}
