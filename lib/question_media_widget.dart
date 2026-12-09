import 'package:flutter/material.dart';
import 'question_media.dart';

class QuestionMediaText extends StatelessWidget {
  final String data;
  final TextStyle? style;
  const QuestionMediaText(this.data,{super.key,this.style});
  @override Widget build(BuildContext context){
    if(!hasQuestionImage(data))return Text(data,style:style);
    final children=<Widget>[];
    var end=0;
    void addText(String text){if(text.trim().isNotEmpty)children.add(Text(text.trim(),style:style));}
    for(final match in questionImagePattern.allMatches(data)){
      addText(data.substring(end,match.start));
      children.add(_QuestionImage(encoded:match.group(1)!));
      end=match.end;
    }
    addText(data.substring(end));
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:children);
  }
}
class _QuestionImage extends StatefulWidget {
  final String encoded;
  const _QuestionImage({required this.encoded});
  @override State<_QuestionImage> createState()=>_QuestionImageState();
}
class _QuestionImageState extends State<_QuestionImage>{
  ImageProvider? _provider;
  void _load(){
    try{_provider=MemoryImage(checkedQuestionImage(widget.encoded));}catch(_){_provider=null;}
  }
  @override void initState(){super.initState();_load();}
  @override void didUpdateWidget(covariant _QuestionImage oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.encoded!=widget.encoded)_load();
  }
  Widget _error()=>const Text('Image unavailable / चित्र उपलब्ध नहीं है');
  @override Widget build(BuildContext context){
    final provider=_provider;
    if(provider==null)return _error();
    return Padding(padding:const EdgeInsets.symmetric(vertical:6),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
      Image(image:ResizeImage.resizeIfNeeded(1000,null,provider),fit:BoxFit.contain,
        semanticLabel:'Question diagram / प्रश्न का चित्र',
        errorBuilder:(_,__,___)=>_error()),
      TextButton.icon(icon:const Icon(Icons.zoom_in,size:18),label:const Text('Zoom / बड़ा देखें'),onPressed:(){
        showDialog<void>(context:context,builder:(ctx)=>Dialog.fullscreen(child:Scaffold(
          appBar:AppBar(title:const Text('Question image / प्रश्न का चित्र'),leading:IconButton(icon:const Icon(Icons.close),onPressed:()=>Navigator.of(ctx).pop())),
          body:Center(child:InteractiveViewer(minScale:1,maxScale:5,child:Image(image:provider,fit:BoxFit.contain,errorBuilder:(_,__,___)=>_error()))),
        )));
      }),
    ]));
  }
}
