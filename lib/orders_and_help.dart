import 'dart:convert';
import 'pilot_backend.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ai_doubt_service.dart';
import 'animations.dart';
import 'auth_and_batch_screens.dart';
import 'remote_app_config.dart';

// ==========================================
// ORDER BILL MODEL & LOCAL HISTORY STORAGE
// ==========================================

class OrderRecord {
  final String orderId;
  final String productId;
  final String packTitle;
  final int amountInr;
  final String utrNumber;
  final String dateTime;
  final String studentEmail;
  final String status; // 'submitted' or 'unlocked'

  const OrderRecord({
    required this.orderId,
    required this.productId,
    required this.packTitle,
    required this.amountInr,
    required this.utrNumber,
    required this.dateTime,
    required this.studentEmail,
    required this.status,
  });

  bool get isVerified => status == 'unlocked';

  String get formattedReceipt =>
      '=== ORDER BILL RECEIPT ===\n'
      'Home Science with Simmee\n'
      'Order ID: $orderId\n'
      'Item: $packTitle\n'
      'Amount: ₹$amountInr (UPI)\n'
      'UPI Ref/UTR: ${utrNumber.isEmpty ? "Not provided" : utrNumber}\n'
      'Student: $studentEmail\n'
      'Date: $dateTime\n'
      'Status: ${isVerified ? "Verified & Unlocked" : "Payment Submitted (Verification Pending)"}';

  Map<String, dynamic> toJson() => {
        'orderId': orderId,
        'productId': productId,
        'packTitle': packTitle,
        'amountInr': amountInr,
        'utrNumber': utrNumber,
        'dateTime': dateTime,
        'studentEmail': studentEmail,
        'status': status,
      };

  factory OrderRecord.fromJson(Map<String, dynamic> j) => OrderRecord(
        orderId: (j['orderId'] ?? '').toString(),
        productId: (j['productId'] ?? '').toString(),
        packTitle: (j['packTitle'] ?? '').toString(),
        amountInr: (j['amountInr'] ?? 0) as int,
        utrNumber: (j['utrNumber'] ?? '').toString(),
        dateTime: (j['dateTime'] ?? '').toString(),
        studentEmail: (j['studentEmail'] ?? '').toString(),
        status: (j['status'] ?? 'submitted').toString(),
      );
}

class OrderHistoryStore {
  static const _key = 'simmee_order_history_v1';

  static String _accountKey(String email) => '${_key}_${Uri.encodeComponent(email)}';

  static List<OrderRecord> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      final result = <OrderRecord>[];
      for (final value in list) {
        try { result.add(OrderRecord.fromJson(Map<String, dynamic>.from(value))); } catch (_) {}
      }
      return result;
    } catch (_) { return []; }
  }

  static Future<List<OrderRecord>> loadOrders() async {
    final email = PilotBackend.email;
    if (email == null) return [];
    final p = await SharedPreferences.getInstance();
    final byId = <String, OrderRecord>{};
    for (final order in [..._decode(p.getString(_key)), ..._decode(p.getString(_accountKey(email)))]) {
      if (order.studentEmail.trim().toLowerCase() == email) byId[order.orderId] = order;
    }
    if (PilotBackend.email != email) return [];
    return byId.values.toList().reversed.toList();
  }

  static Future<void> saveOrder(OrderRecord order) async {
    final email = PilotBackend.email;
    if (email == null || order.studentEmail.trim().toLowerCase() != email) {
      throw StateError('Order does not belong to signed-in account.');
    }
    final orders = await loadOrders();
    if (PilotBackend.email != email) throw StateError('Account changed.');
    orders.removeWhere((item) => item.orderId == order.orderId);
    orders.insert(0, order);
    final p = await SharedPreferences.getInstance();
    await p.setString(_accountKey(email), jsonEncode(orders.map((e) => e.toJson()).toList()));
  }

  static String nowFormatted() {
    final n = DateTime.now();
    final h = n.hour.toString().padLeft(2, '0');
    final m = n.minute.toString().padLeft(2, '0');
    return '${n.day}/${n.month}/${n.year} • $h:$m';
  }
}

// ==========================================
// 1. CONGRATULATIONS 🎉 PAGE WITH DIGITAL BILL RECEIPT
// ==========================================

class PurchaseSuccessScreen extends StatefulWidget {
  final OrderRecord order;
  final bool isUnlockedNow;

  const PurchaseSuccessScreen({
    super.key,
    required this.order,
    this.isUnlockedNow = false,
  });

  @override
  State<PurchaseSuccessScreen> createState() => _PurchaseSuccessScreenState();
}

class _PurchaseSuccessScreenState extends State<PurchaseSuccessScreen> {
  bool _celebrate = true;

  @override
  Widget build(BuildContext context) {
    final cfg = ConfigScope.of(context);
    final hi = SessionScope.of(context).isHindi;
    final o = widget.order;

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            backgroundColor: cfg.primaryColor,
            foregroundColor: Colors.white,
            title: Text(hi ? 'ऑर्डर सफल 🎉' : 'Order Confirmed 🎉'),
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SizedBox(height: 8),
                Center(
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [cfg.primaryColor, cfg.secondaryColor],
                      ),
                    ),
                    child: const Center(
                      child: Text('🎉', style: TextStyle(fontSize: 42)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  hi ? 'बधाई हो! 🎉' : 'Congratulations! 🎉',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: cfg.primaryColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.isUnlockedNow
                      ? (hi
                          ? 'आपका प्रीमियम पैक अनलॉक हो गया है! अब पढ़ाई शुरू करें ✨'
                          : 'Your Premium Pack is unlocked and ready to study ✨')
                      : (hi
                          ? 'आपका ऑर्डर और बिल सेव हो गया है! सिम्मी मैम सत्यापन के बाद पैक तुरंत अनलॉक कर देंगी 🌸'
                          : 'Your order bill has been generated! Simmee Ma\'am will verify your UPI payment and unlock your pack shortly 🌸'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 20),

                // Digital Order Bill Card
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: cfg.primaryColor.withAlpha(90)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              hi ? '🧾 ऑर्डर बिल / रसीद' : '🧾 Official Order Bill',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: cfg.primaryColor,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: widget.isUnlockedNow
                                    ? Colors.green.shade100
                                    : Colors.amber.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                widget.isUnlockedNow
                                    ? 'PAID & ACTIVE ✓'
                                    : 'SUBMITTED ⏳',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: widget.isUnlockedNow
                                      ? Colors.green.shade900
                                      : Colors.brown.shade900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 22),
                        _billRow('Order ID', o.orderId),
                        _billRow('Pack', o.packTitle),
                        _billRow('Amount Paid', '₹${o.amountInr} (UPI)'),
                        if (o.utrNumber.isNotEmpty)
                          _billRow('UPI Ref / UTR', o.utrNumber),
                        _billRow('Student Gmail', o.studentEmail),
                        _billRow('Date & Time', o.dateTime),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: o.formattedReceipt),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    hi ? 'बिल कॉपी हो गया! 📋' : 'Order bill copied! 📋',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 17),
                            label: Text(hi ? 'बिल कॉपी करें' : 'Copy Order Bill'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: cfg.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      hi ? 'मेरे ऑर्डर और पैक देखें ✨' : 'Back to Test Series & My Orders ✨',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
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
    );
  }

  Widget _billRow(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 112,
              child: Text(
                k,
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
              ),
            ),
            Expanded(
              child: Text(
                v,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
}

// ==========================================
// 2. MY ORDERS & BILL HISTORY TAB
// ==========================================

class MyOrdersHistoryTab extends StatefulWidget {
  final bool Function(String productId) isUnlockedChecker;
  final VoidCallback onOpenHelpTab;

  const MyOrdersHistoryTab({
    super.key,
    required this.isUnlockedChecker,
    required this.onOpenHelpTab,
  });

  @override
  State<MyOrdersHistoryTab> createState() => _MyOrdersHistoryTabState();
}

class _MyOrdersHistoryTabState extends State<MyOrdersHistoryTab> {
  List<OrderRecord> _orders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await OrderHistoryStore.loadOrders();
    if (mounted) {
      setState(() {
        _orders = list;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = ConfigScope.of(context);
    final hi = SessionScope.of(context).isHindi;

    if (_loading) return const Center(child: CircularProgressIndicator());

    if (_orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.receipt_long_rounded,
                  size: 56, color: cfg.primaryColor.withAlpha(110)),
              const SizedBox(height: 12),
              Text(
                hi ? 'अभी तक कोई ऑर्डर नहीं है 🌸' : 'No Orders Yet 🌸',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 6),
              Text(
                hi
                    ? 'जब आप कोई प्रीमियम टेस्ट सीरीज़ या PDF पैक खरीदेंगे, तो आपका पूरा ऑर्डर बिल यहाँ दिखेगा।'
                    : 'Your digital receipts and order history will appear here after you purchase a Premium Pack.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: _orders.length,
        itemBuilder: (_, i) {
          final o = _orders[i];
          final unlocked = o.isVerified || widget.isUnlockedChecker(o.productId);
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        o.orderId,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                          color: cfg.primaryColor,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: unlocked
                              ? Colors.green.shade100
                              : Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          unlocked ? 'UNLOCKED ✓' : 'VERIFYING ⏳',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: unlocked
                                ? Colors.green.shade900
                                : Colors.brown.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    o.packTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '₹${o.amountInr} • ${o.dateTime}${o.utrNumber.isNotEmpty ? " • UTR: ${o.utrNumber}" : ""}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          FloralPageRoute(
                            page: PurchaseSuccessScreen(
                              order: o,
                              isUnlockedNow: unlocked,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.receipt_outlined, size: 16),
                        label: Text(hi ? 'बिल देखें' : 'View Bill'),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: widget.onOpenHelpTab,
                        icon: const Icon(Icons.support_agent_rounded, size: 16),
                        label: Text(hi ? 'भुगतान मदद' : 'Payment Help'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ==========================================
// 3. CUSTOMER HELP FOR PAYMENT & BILLING ISSUES
// ==========================================

class PaymentCustomerHelpTab extends StatefulWidget {
  const PaymentCustomerHelpTab({super.key});

  @override
  State<PaymentCustomerHelpTab> createState() => _PaymentCustomerHelpTabState();
}

class _PaymentCustomerHelpTabState extends State<PaymentCustomerHelpTab> {
  String _issueType = 'Money Deducted — Pack Not Unlocked';
  final _utrCtrl = TextEditingController();
  final _msgCtrl = TextEditingController();
  bool _sending = false;

  static const _issues = [
    'Money Deducted — Pack Not Unlocked',
    'Duplicate / Double Payment Refund',
    'Wrong Pack Selected',
    'Need Invoice / Bill Receipt Copy',
    'Other Payment Issue',
  ];

  Future<void> _submitTicket(bool hi) async {
    final utr = _utrCtrl.text.trim();
    final msg = _msgCtrl.text.trim();
    if (utr.isEmpty && msg.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hi
                ? 'कृपया UTR नंबर या अपनी समस्या लिखें।'
                : 'Please enter your UTR number or describe your payment issue.',
          ),
        ),
      );
      return;
    }
    setState(() => _sending = true);
    final url = ConfigScope.of(context).doubtApiUrl;
    final email = SessionScope.of(context).userGmail ?? 'student@gmail.com';
    final ok = await AiDoubtApi.submitToTeacher(
      url: url,
      studentEmail: email,
      topic: '💳 PAYMENT HELP: $_issueType',
      question: 'UTR/Ref: ${utr.isEmpty ? "N/A" : utr} | Details: $msg',
      aiAnswer: 'Customer Payment Support Ticket',
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) {
      _utrCtrl.clear();
      _msgCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hi
                ? 'आपकी भुगतान सहायता टिकट भेज दी गई है! सिम्मी मैम शीघ्र सहायता करेंगी 🌸'
                : 'Payment Help Ticket submitted! Simmee Ma\'am will resolve it shortly 🌸',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not send right now. Check internet.')),
      );
    }
  }

  @override
  void dispose() {
    _utrCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = ConfigScope.of(context);
    final hi = SessionScope.of(context).isHindi;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hi ? '💳 भुगतान ग्राहक सहायता (Payment Help)' : '💳 Payment & Billing Support',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15.5,
                    color: cfg.primaryColor,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _issueType,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: hi ? 'समस्या चुनें' : 'Select Payment Issue',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: _issues
                      .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (v) => setState(() => _issueType = v!),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _utrCtrl,
                  decoration: InputDecoration(
                    labelText: hi
                        ? '12-अंकों का UPI Ref / UTR नंबर'
                        : '12-Digit UPI Transaction / UTR Number',
                    hintText: 'e.g., 634218904512',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _msgCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: hi ? 'अपनी समस्या लिखें' : 'Describe your payment issue',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: cfg.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _sending ? null : () => _submitTicket(hi),
                    icon: const Icon(Icons.support_agent_rounded, size: 19),
                    label: Text(
                      _sending
                          ? (hi ? 'भेजा जा रहा है...' : 'Submitting...')
                          : (hi ? 'सहायता टिकट भेजें' : 'Submit Payment Help Ticket'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          hi ? 'अक्सर पूछे जाने वाले भुगतान प्रश्न (FAQs)' : 'Payment FAQs',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        _faqCard(
          hi ? 'पैसे कट गए लेकिन पैक अनलॉक नहीं हुआ?' : 'Money deducted, but pack did not unlock?',
          hi
              ? 'बिल्कुल चिंता न करें! अपने GPay / PhonePe से 12-अंकों का UTR नंबर ऊपर फॉर्म में डालकर भेजें। सत्यापन के बाद आपका पैक तुरंत अनलॉक कर दिया जाएगा।'
              : 'Do not worry! Copy the 12-digit UPI Ref/UTR number from GPay/PhonePe and submit it in the form above. Your pack will be verified and unlocked quickly.',
        ),
        _faqCard(
          hi ? 'नया फ़ोन लेने पर क्या मेरा पैक सुरक्षित रहेगा?' : 'Will my paid pack work on a new phone?',
          hi
              ? 'हाँ! बस अपने उसी रजिस्टर्ड Gmail से लॉगिन करें और आपका खरीदा हुआ पैक अपने आप अनलॉक हो जाएगा।'
              : 'Yes! Simply sign in with the same registered Gmail address on your new phone and your unlocked pack restores automatically.',
        ),
        _faqCard(
          hi ? 'दो बार पैसे कट गए (Duplicate Payment)?' : 'Charged twice (Duplicate Payment)?',
          hi
              ? 'ऊपर "Duplicate Payment Refund" चुनकर दोनों UTR नंबर भेजें—अतिरिक्त राशि की जांच कर रिफंड प्रक्रिया की जाएगी।'
              : 'Select "Duplicate Payment Refund" above and share both UTR numbers. We will verify and assist with refunding the duplicate charge.',
        ),
      ],
    );
  }

  Widget _faqCard(String q, String a) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ExpansionTile(
          title: Text(q, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(a, style: TextStyle(fontSize: 13, color: Colors.grey.shade700, height: 1.45)),
            ),
          ],
        ),
      );
}
