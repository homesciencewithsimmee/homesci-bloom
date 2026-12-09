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
    expect(page,contains('font-size:18'));
  });
}
