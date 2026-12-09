import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'rich_notes_document.dart';

class RichNotesView extends StatefulWidget{
  final String html;
  final double fontSize;
  const RichNotesView({super.key,required this.html,this.fontSize=15});
  @override State<RichNotesView> createState()=>_RichNotesViewState();
}
class _RichNotesViewState extends State<RichNotesView>{
  WebViewController? _controller;
  bool _failed=false;
  int _generation=0;
  @override void initState(){super.initState();_load();}
  @override void didUpdateWidget(covariant RichNotesView old){
    super.didUpdateWidget(old);
    if(old.html!=widget.html||old.fontSize!=widget.fontSize)_load();
  }
  Future<void> _load()async{
    final generation=++_generation;
    try{
      final page=isolatedNotesPage(widget.html,widget.fontSize);
      final controller=_controller??WebViewController();
      await controller.setJavaScriptMode(JavaScriptMode.disabled);
      await controller.setNavigationDelegate(NavigationDelegate(
        onNavigationRequest:(request)=>request.url=='about:blank'?NavigationDecision.navigate:NavigationDecision.prevent,
      ));
      if(!mounted||generation!=_generation)return;
      await controller.loadHtmlString(page);
      if(mounted&&generation==_generation)setState((){_controller=controller;_failed=false;});
    }catch(_){if(mounted&&generation==_generation)setState(()=>_failed=true);}
  }
  @override Widget build(BuildContext context){
    if(_failed)return Center(child:TextButton(onPressed:_load,child:const Text('Could not display notes. Retry')));
    final controller=_controller;
    return controller==null?const Center(child:CircularProgressIndicator()):WebViewWidget(
      key:ObjectKey(controller),
      controller:controller,
      // The notes viewport owns its touch gestures, including vertical
      // reading and horizontal table scrolling. Tab buttons stay outside.
      gestureRecognizers:<Factory<OneSequenceGestureRecognizer>>{
        Factory<EagerGestureRecognizer>(()=>EagerGestureRecognizer()),
      },
    );
  }
}
Future<void> openRichNotes(BuildContext context,String title,String content)async{
  await Navigator.of(context).push<void>(MaterialPageRoute(builder:(_)=>Scaffold(appBar:AppBar(title:Text(title)),body:RichNotesView(html:content))));
}
