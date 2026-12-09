import 'dart:convert';
import 'dart:typed_data';

final questionImagePattern=RegExp(r'\[\[SIMMEE_IMAGE:([A-Za-z0-9+/=]+)\]\]');
const questionImageMarker='[[SIMMEE_IMAGE:';
const maxQuestionImageBytes=2*1024*1024;
bool hasQuestionImage(String s)=>questionImagePattern.hasMatch(s);
String plainQuestionText(String s)=>s.replaceAll(questionImagePattern,'[Diagram]');
final _crcTable=List<int>.generate(256,(i){
  var c=i;
  for(var j=0;j<8;j++){c=(c&1)!=0?0xedb88320^(c>>>1):c>>>1;}
  return c;
});
int _crc32(Uint8List bytes,int start,int end){
  var crc=0xffffffff;
  for(var i=start;i<end;i++){crc=_crcTable[(crc^bytes[i])&255]^(crc>>>8);}
  return (crc^0xffffffff)&0xffffffff;
}
void _checkDimensions(int w,int h){
  if(w<1||h<1||w>4096||h>4096||w*h>12000000){
    throw const FormatException('Image dimensions exceed 4096 pixels or 12 megapixels.');
  }
}
Uint8List checkedQuestionImage(String encoded,{String? mime}){
  if(encoded.length>((maxQuestionImageBytes+2)~/3)*4)throw const FormatException('Image exceeds 2 MB.');
  final Uint8List bytes;
  try{bytes=base64Decode(encoded);}catch(_){throw const FormatException('Invalid embedded image encoding.');}
  if(bytes.length>maxQuestionImageBytes)throw const FormatException('Image exceeds 2 MB.');
  final png=bytes.length>=33&&const [137,80,78,71,13,10,26,10].asMap().entries.every((e)=>bytes[e.key]==e.value);
  final jpeg=bytes.length>=4&&bytes[0]==255&&bytes[1]==216;
  if(png&&(mime==null||mime=='png')){
    final d=ByteData.sublistView(bytes);
    if(d.getUint32(8)!=13||d.getUint32(12)!=0x49484452)throw const FormatException('Invalid PNG header.');
    _checkDimensions(d.getUint32(16),d.getUint32(20));
    var at=8;var seenData=false;var ended=false;
    while(at+12<=bytes.length){
      final length=d.getUint32(at),type=d.getUint32(at+4);
      if(length>bytes.length-at-12)throw const FormatException('Incomplete PNG image.');
      if(_crc32(bytes,at+4,at+8+length)!=d.getUint32(at+8+length))throw const FormatException('Damaged PNG image checksum.');
      if(type==0x6163544c||type==0x6663544c||type==0x66644154)throw const FormatException('Animated images are not supported.');
      if(type==0x49444154)seenData=true;
      at+=length+12;
      if(type==0x49454e44){ended=length==0&&at==bytes.length;break;}
    }
    if(!seenData||!ended)throw const FormatException('Incomplete PNG image.');
    return bytes;
  }
  if(jpeg&&(mime==null||mime=='jpeg')){
    if(bytes[bytes.length-2]!=255||bytes.last!=217)throw const FormatException('Incomplete JPEG image.');
    var i=2;
    while(i+3<bytes.length){
      if(bytes[i++]!=255)break;
      while(i<bytes.length&&bytes[i]==255){i++;}
      if(i>=bytes.length)break;
      final marker=bytes[i++];
      if(marker==0xda||marker==0xd9)break;
      if(marker==0x01||(marker>=0xd0&&marker<=0xd7))continue;
      if(i+1>=bytes.length)break;
      final n=(bytes[i]<<8)|bytes[i+1];
      if(n<2||i+n>bytes.length)break;
      if(const [0xc0,0xc1,0xc2].contains(marker)){
        if(n<8)break;
        _checkDimensions((bytes[i+5]<<8)|bytes[i+6],(bytes[i+3]<<8)|bytes[i+4]);
        return bytes;
      }
      i+=n;
    }
    throw const FormatException('Unsupported JPEG image header.');
  }
  throw const FormatException('Use a static PNG or JPEG image.');
}
String questionImageToken(String src){
  final match=RegExp(r'^data:image/(png|jpeg);base64,([A-Za-z0-9+/=\s]+)$',caseSensitive:false).firstMatch(src.trim());
  if(match==null)throw const FormatException('Embed PNG/JPEG images as data URIs; external or relative image links are not supported.');
  final bytes=checkedQuestionImage(match.group(2)!.replaceAll(RegExp(r'\s+'),''),mime:match.group(1)!.toLowerCase());
  return questionImageMarker+base64Encode(bytes)+']]';
}
