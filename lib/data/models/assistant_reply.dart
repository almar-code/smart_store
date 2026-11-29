import 'dart:convert';

// رد المساعد بعد تحويله الى مكونات واوامر
class AssistantReply {
  final String message;
  final List<AssistantUi> ui;
  final List<AssistantAction> auto;

  const AssistantReply({
    required this.message,
    this.ui = const [],
    this.auto = const [],
  });

  // يقبل Map او نص JSON
  factory AssistantReply.parse(dynamic raw) {
    if (raw is String) {
      final decoded = _tryDecode(raw);
      if (decoded is Map) return AssistantReply.fromJson(decoded);
      return AssistantReply(message: raw);
    }
    if (raw is Map) return AssistantReply.fromJson(raw);
    return const AssistantReply(message: '');
  }

  factory AssistantReply.fromJson(Map data) {
    // احيانا يصل رد الوكيل كنص JSON داخل message او output
    final inner = data['message'] ?? data['output'];
    if (inner is String && data['ui'] == null) {
      final decoded = _tryDecode(inner);
      if (decoded is Map && decoded['message'] != null) {
        return AssistantReply.fromJson({...data, ...decoded});
      }
    }

    final ui = AssistantUi.listFrom(data['ui']);

    // دعم الشكل القديم similar_products
    final old = data['similar_products'];
    if (old is List && old.isNotEmpty && !ui.any((u) => u.type == 'products')) {
      final ids = old
          .map((p) => p is Map ? toInt(p['p_id'] ?? p['id']) : toInt(p))
          .whereType<int>()
          .toList();
      if (ids.isNotEmpty) ui.add(AssistantUi('products', {'ids': ids}));
    }

    return AssistantReply(
      message: (inner ?? '').toString(),
      ui: ui,
      auto: AssistantAction.listFrom(data['auto']),
    );
  }

  static dynamic _tryDecode(String text) {
    final t = text.trim();
    if (!t.startsWith('{')) return null;
    try {
      return jsonDecode(t);
    } catch (_) {
      return null;
    }
  }
}

// مكون واحد داخل الرد
class AssistantUi {
  final String type;
  final Map<String, dynamic> data;

  const AssistantUi(this.type, this.data);

  String? str(String key) {
    final v = data[key];
    return v == null ? null : v.toString();
  }

  int? integer(String key) => toInt(data[key]);

  // قائمة الارقام او فارغة
  List<int> get ids {
    final v = data['ids'];
    if (v is List) return v.map(toInt).whereType<int>().toList();
    return const [];
  }

  // طلب الكل بدل ارقام محددة
  bool get isAll => data['ids'] == 'all' || data['all'] == true;

  static List<AssistantUi> listFrom(dynamic raw) {
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .where((m) => m['type'] != null)
        .map((m) => AssistantUi(
              m['type'].toString(),
              Map<String, dynamic>.from(m),
            ))
        .toList();
  }
}

// امر ينفذه التطبيق
class AssistantAction {
  final String name;
  final Map<String, dynamic> data;

  const AssistantAction(this.name, this.data);

  String? str(String key) {
    final v = data[key];
    return v == null ? null : v.toString();
  }

  int? integer(String key) => toInt(data[key]);

  static AssistantAction? fromJson(dynamic raw) {
    if (raw is! Map || raw['action'] == null) return null;
    return AssistantAction(raw['action'].toString(), Map<String, dynamic>.from(raw));
  }

  static List<AssistantAction> listFrom(dynamic raw) {
    if (raw is! List) return [];
    return raw.map(fromJson).whereType<AssistantAction>().toList();
  }
}

// تحويل آمن لرقم
int? toInt(dynamic v) {
  if (v is int) return v;
  if (v == null) return null;
  return int.tryParse(v.toString());
}
