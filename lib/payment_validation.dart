import 'dart:math';

/// Format validation only: a valid UTR does not prove funds were received.
bool isValidPaymentReference(String input) =>
    RegExp(r'^[0-9]{12}$').hasMatch(input.trim());

String newOrderId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  return 'SIM-${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
}

/// Only HTTPS documents from an explicitly trusted content host may open.
Uri? validatedPdfUri(String value, Set<String> trustedHosts) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null || uri.scheme != 'https' || !uri.hasAuthority ||
      uri.userInfo.isNotEmpty || (uri.hasPort && uri.port != 443) ||
      !trustedHosts.contains(uri.host.toLowerCase())) return null;
  return uri;
}

enum OrderSubmissionState { draft, sending, received, uncertain }

/// A future authenticated backend adapter must return a matching durable
/// acknowledgement, not simply a successful HTTP request or UPI app launch.
class OrderSubmissionGuard {
  OrderSubmissionState state = OrderSubmissionState.draft;
  String? _reference;
  String? _orderId;

  Future<bool> submit(String input, Future<String?> Function(
      String orderId, String reference) send) async {
    final reference = input.trim();
    if (!isValidPaymentReference(reference) ||
        state == OrderSubmissionState.sending ||
        state == OrderSubmissionState.received ||
        (_reference != null && _reference != reference)) return false;
    _reference = reference;
    final orderId = _orderId ??= newOrderId();
    state = OrderSubmissionState.sending;
    try {
      final acknowledgedId = await send(orderId, reference);
      state = acknowledgedId == orderId
          ? OrderSubmissionState.received : OrderSubmissionState.uncertain;
    } catch (_) {
      state = OrderSubmissionState.uncertain;
    }
    return state == OrderSubmissionState.received;
  }
}
