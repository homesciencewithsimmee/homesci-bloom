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
      final code = result['error'];
      // Keep machine codes out of student-facing messages.
      final reason = code == 'DAILY_LIMIT' ? 'Daily test order limit reached.'
          : code == 'PAYMENT_REFERENCE_ALREADY_USED' ? 'This reference is already in use.'
          : code == 'BUSY_RETRY' ? 'The service is busy.'
          : 'Your test order could not be confirmed.';
      setState(()=>_message='$reason Check My Orders before trying again.');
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
      const Text('This is a test order only. No money will be collected.'),
      Text('Test reference: $_reference'),if(_message!=null)Text(_message!),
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
  Future<void> _reject(Map<String,dynamic> order) async {
    final id=(order['orderId']??'').toString();
    if(_busy||id.isEmpty)return;
    final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Reject test order?'),
      content:const Text('This marks the order rejected. It does not grant or revoke access, or verify a payment.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Reject'))],
    ));
    if(!mounted||yes!=true||_busy)return;
    setState((){_busy=true;_error=null;});
    try {
      final result=await PilotBackend.post({'action':'reject_order','orderId':id});
      if(result['ok']!=true)throw StateError('Review failed');
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Test order rejected.')));
    }catch(_){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Rejection not confirmed. Refresh before retrying.')));
    }finally{if(mounted)setState(()=>_busy=false);}
    if(mounted)await _load();
  }
  @override
  Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(12),children:[
    Row(children:[const Expanded(child:Text('Test orders • No real payments',style:TextStyle(fontWeight:FontWeight.bold))),IconButton(onPressed:_busy?null:()=>_load(),icon:const Icon(Icons.refresh))]),
    if(widget.teacher)const Padding(padding:EdgeInsets.only(bottom:12),child:Text('Synthetic orders are not bank payments. For access testing, use Students → Test access. Never mark a synthetic reference as paid.')),
    if(_busy)const LinearProgressIndicator(),
    if(_error!=null)Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
    if(!_busy&&_error==null&&_orders.isEmpty)const Text('No test orders yet.'),
    for(final order in _orders)Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('${testPackName(order['productId'])} • ${testOrderStatus(order['status'])}',style:const TextStyle(fontWeight:FontWeight.bold)),
      if(widget.teacher)Text('Order ID: ${order['orderId']??''}'),
      if(widget.teacher)Text('Student: ${order['email']??order['studentEmail']??''}'),
      Text('Simulated amount: INR ${order['amount']??order['amountInr']??''}'),
      Text('Reference: ${order['utr']??order['utrNumber']??''}'),
      if(widget.teacher&&order['status']=='submitted')OutlinedButton(onPressed:_busy?null:()=>_reject(order),child:const Text('Reject test')),
    ]))),
    if(_next!=null)OutlinedButton(onPressed:_busy?null:()=>_load(more:true),child:const Text('Load more')),
  ]);
}


String testPackName(Object? id) {
  switch (id) {
    case 'homesci_special_pyq_pdf': return '10-Year Solved PYQ Premium Pack';
    case 'homesci_special_mock_series': return 'JRF Ranker Premium Mock Test Series';
    case 'homesci_complete_jrf_combo': return 'Complete JRF Premium Combo Pack';
    default: return 'Premium study pack';
  }
}
String testOrderStatus(Object? status) {
  switch (status) {
    case 'submitted': return 'Submitted';
    case 'rejected': return 'Rejected';
    case 'unlocked': return 'Test access granted';
    default: return 'Status unavailable';
  }
}
