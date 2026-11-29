import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../data/models/assistant_reply.dart';
import '../../../logic/chat/assistant_action_runner.dart';
import '../../../logic/chat/chat_cubit.dart';
import '../../constants/app_colors.dart';
import '../buttons/app_button.dart';

// ازرار اوامر يقترحها المساعد
// items: [{label, action, ...بيانات الامر}]
class AssistantButtonsView extends StatelessWidget {
  final AssistantUi item;

  const AssistantButtonsView({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final items = (item.data['items'] is List ? item.data['items'] as List : const [])
        .whereType<Map>()
        .where((m) => m['label'] != null && m['action'] != null)
        .toList();
    if (items.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items.map((m) {
        final action = AssistantAction.fromJson(m)!;
        // عرض الزر بحجم نصه فقط
        return IntrinsicWidth(
          child: SizedBox(
            height: 38,
            child: AppButton(
              label: m['label'].toString(),
              fontSize: 13,
              borderRadius: 12,
              onTap: () => AssistantActionRunner.run(action, context: context),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// اقتراحات ترسل كرسالة عند الضغط
// items: [نصوص]
class AssistantChipsView extends StatelessWidget {
  final AssistantUi item;

  const AssistantChipsView({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final texts = (item.data['items'] is List ? item.data['items'] as List : const [])
        .map((e) => e?.toString().trim() ?? '')
        .where((t) => t.isNotEmpty)
        .take(6)
        .toList();
    if (texts.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: texts.map((t) {
        return InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => ChatCubit().sendText(t),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primary.withOpacity(0.5)),
            ),
            child: Text(
              t,
              style: TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w600),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// بطاقة تأكيد قبل تنفيذ امر يغير بيانات
// text, action: {action, ...}
class AssistantConfirmView extends StatefulWidget {
  final AssistantUi item;

  const AssistantConfirmView({super.key, required this.item});

  @override
  State<AssistantConfirmView> createState() => _AssistantConfirmViewState();
}

class _AssistantConfirmViewState extends State<AssistantConfirmView> {
  // الحالة محفوظة داخل بيانات المكون حتى لا يتكرر التنفيذ بعد اعادة الرسم
  String? get _result => widget.item.data['_result']?.toString();

  void _answer(bool yes) {
    if (_result != null) return;
    setState(() => widget.item.data['_result'] = yes ? 'done' : 'cancelled');
    final action = AssistantAction.fromJson(widget.item.data['action']);
    if (yes && action != null) {
      AssistantActionRunner.run(action, context: context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.item.str('text') ?? '';
    final result = _result;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (text.isNotEmpty)
            Text(text, style: TextStyle(fontSize: 14, color: AppColors.textColor, height: 1.5)),
          const SizedBox(height: 10),
          if (result == null)
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 38,
                    child: AppButton(label: tr('confirm'), fontSize: 13, onTap: () => _answer(true)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SizedBox(
                    height: 38,
                    child: AppButton(
                      label: tr('cancel'),
                      fontSize: 13,
                      color: Colors.transparent,
                      textColor: AppColors.textColor,
                      borderColor: AppColors.borderColor,
                      onTap: () => _answer(false),
                    ),
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                Icon(
                  result == 'done' ? CupertinoIcons.check_mark_circled_solid : CupertinoIcons.xmark_circle,
                  size: 18,
                  color: result == 'done' ? AppColors.primary : AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  tr(result == 'done' ? 'assistant_done' : 'assistant_cancelled'),
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// تنبيه صغير مع زر اختياري
// level: info او warning, text, action اختياري, label اختياري
class AssistantNoticeView extends StatelessWidget {
  final AssistantUi item;

  const AssistantNoticeView({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final text = item.str('text') ?? '';
    if (text.isEmpty) return const SizedBox.shrink();

    final isWarning = item.str('level') == 'warning';
    final color = isWarning ? const Color(0xFFF5A623) : AppColors.primary;
    final action = AssistantAction.fromJson(item.data['action']);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Icon(
            isWarning ? CupertinoIcons.exclamationmark_triangle : CupertinoIcons.info_circle,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: 13, color: AppColors.textColor, height: 1.4)),
          ),
          if (action != null)
            TextButton(
              onPressed: () => AssistantActionRunner.run(action, context: context),
              style: TextButton.styleFrom(
                foregroundColor: color,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
              ),
              child: Text(
                item.str('label') ?? tr('assistant_open'),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }
}
