import 'dart:math';
import 'package:flutter/material.dart';
import 'pilot_backend.dart';

/// Test only: synthetic references, no funds collected.
class StagingOrderDialog extends StatefulWidget {
  final String productId, title;
  final int amount;
  const StagingOrderDialog({super.key,required this.productId,required this.title,required this.amount});
  @override
  State<StagingOrderDialog> createState()=>_StagingOrderDialogState();
}
class _StagingOrderDialogState extends State<StagingOrderDialog> {
  late final String _reference='99'+List.generate(10,(_)=>Random.secure().nextInt(10)).join();
  bool _busy=false;
  String? _message;
  Future<void> _submit() async {
    if (_busy) return;
    setState((){_busy=true;_message=null;});
    try {
      // Match the Apps Script V2 submit_order contract exactly.
      final result=await PilotBackend.post({
        'action':'submit_order',
        'productId':widget.productId,
        'amountInr':widget.amount,
        'utrNumber':_reference,
      });
      if (!mounted) return;
      if (result['ok']==true) {Navigator.pop(context,true);return;}
      // Only display known public codes, never arbitrary server output or tokens.
      const publicCodes = {
        'INVALID_INPUT','INVALID_NUMBER','INVALID_PAYMENT_DETAILS','UNKNOWN_PRODUCT',
        'PAYMENT_REFERENCE_ALREADY_USED','AUTH_FAILED','AUTH_UNAVAILABLE','FORBIDDEN',
        'IDENTITY_MISMATCH','DAILY_LIMIT','BUSY_RETRY','SERVER_ERROR','CONFIG_REQUIRED',
        'SHEET_HEADERS_MISMATCH','STUDENT_NOT_REGISTERED','UNKNOWN_ACTION',
        'INVALID_REQUEST','RATE_LIMIT','AUTH_REQUIRED',
      };
      final code = result['error'];
      final reason = publicCodes.contains(code) ? ' ($code)' : ' (unrecognized error)';
      setState(()=>_message='Order not confirmed$reason. Check My Orders before retrying.');
    } catch (_) {
      if (mounted) setState(()=>_message='Request not confirmed. Check My Orders before retrying.');
    } finally {if(mounted)setState(()=>_busy=false);}
  }
  @override
  Widget build(BuildContext context)=>AlertDialog(
    title:const Text('Create a TEST order'),
    content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(widget.title),Text('Simulated amount: INR ${widget.amount}'),
      const SizedBox(height:12),
      const Text('No UPI payment will be made. This creates a simulated order in the staging database for teacher approval testing.'),
      Text('Synthetic reference: $_reference'),if(_message!=null)Text(_message!),
    ]),
    actions:[TextButton(onPressed:_busy?null:()=>Navigator.pop(context,false),child:const Text('Close')),
      FilledButton(onPressed:_busy?null:_submit,child:Text(_busy?'Submitting…':'Submit test order'))],
  );
}

class StagingOrdersTab extends StatefulWidget {
  final bool teacher;
  const StagingOrdersTab({super.key,required this.teacher});
  @override
  State<StagingOrdersTab> createState()=>_StagingOrdersTabState();
}
class _StagingOrdersTabState extends State<StagingOrdersTab> {
  bool _busy=false;
  String? _error;
  int? _next;
  List<Map<String,dynamic>> _orders=[];
  @override
  void initState(){super.initState();_load();}
  Future<void> _load({bool more=false}) async {
    if(_busy)return;
    final offset=more?_next:0;
    if(offset==null)return;
    setState((){_busy=true;_error=null;});
    try {
      final result=await PilotBackend.post({'action':widget.teacher?'teacher_orders':'list_orders','offset':offset,'limit':50});
      if(result['ok']!=true)throw StateError('Order list failed');
      final list=(result['orders'] as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
      if(mounted)setState((){_orders=more?[..._orders,...list]:list;_next=result['nextOffset'] is num?(result['nextOffset'] as num).toInt():null;});
    }catch(_){if(mounted)setState(()=>_error='Could not load orders. Refresh or sign in again.');}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  Future<void> _review(Map<String,dynamic> order,bool approve) async {
    final id=(order['orderId']??'').toString();
    if(_busy||id.isEmpty)return;
    final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(approve?'Approve TEST order?':'Reject TEST order?'),
      content:const Text('This changes staging access only. It does not verify a bank payment.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Confirm'))],
    ));
    if(!mounted||yes!=true||_busy)return;
    setState((){_busy=true;_error=null;});
    try {
      final result=await PilotBackend.post({'action':approve?'approve_order':'reject_order','orderId':id});
      if(result['ok']!=true) {
        if (mounted && result['error']=='BANK_VERIFICATION_REQUIRED') {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Bank verification required. Synthetic orders cannot be approved by this backend.')));
          return;
        }
        throw StateError('Review failed');
      }
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Test review saved.')));
    }catch(_){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Review not confirmed. Refresh before retrying.')));
    }finally{if(mounted)setState(()=>_busy=false);}
    if(mounted)await _load();
  }
  @override
  Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(12),children:[
    Row(children:[const Expanded(child:Text('Staging orders • NO REAL PAYMENTS',style:TextStyle(fontWeight:FontWeight.bold))),IconButton(onPressed:_busy?null:()=>_load(),icon:const Icon(Icons.refresh))]),
    if(_busy)const LinearProgressIndicator(),
    if(_error!=null)Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
    if(!_busy&&_error==null&&_orders.isEmpty)const Text('No test orders yet.'),
    for(final order in _orders)Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('${order['productId']??''} • ${order['status']??''}',style:const TextStyle(fontWeight:FontWeight.bold)),
      Text('Order: ${order['orderId']??''}'),
      if(widget.teacher)Text('Student: ${order['email']??order['studentEmail']??''}'),
      Text('Simulated amount: INR ${order['amount']??order['amountInr']??''}'),
      Text('Reference: ${order['utr']??order['utrNumber']??''}'),
      if(widget.teacher&&order['status']=='submitted')Wrap(spacing:8,children:[FilledButton(onPressed:_busy?null:()=>_review(order,true),child:const Text('Approve test')),OutlinedButton(onPressed:_busy?null:()=>_review(order,false),child:const Text('Reject test'))]),
    ]))),
    if(_next!=null)OutlinedButton(onPressed:_busy?null:()=>_load(more:true),child:const Text('Load more')),
  ]);
}
