import 'package:flutter/material.dart';

import '../../../data/models/assistant_reply.dart';
import 'assistant_actions_view.dart';
import 'assistant_products_view.dart';
import 'assistant_store_views.dart';

// موزع مكونات رد المساعد
// النوع غير المعروف يتم تجاهله بأمان
class AssistantUiView extends StatelessWidget {
  final List<AssistantUi> items;

  const AssistantUiView({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      final w = _build(items[i], i);
      if (w == null) continue;
      if (children.isNotEmpty) children.add(const SizedBox(height: 12));
      children.add(w);
    }
    if (children.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  Widget? _build(AssistantUi item, int index) {
    switch (item.type) {
      case 'products':
        return AssistantProductsView(key: ValueKey('products_$index'), item: item);
      case 'buttons':
        return AssistantButtonsView(item: item);
      case 'chips':
        return AssistantChipsView(item: item);
      case 'confirm':
        return AssistantConfirmView(key: ValueKey('confirm_$index'), item: item);
      case 'notice':
        return AssistantNoticeView(item: item);
      case 'product':
        return AssistantProductCardView(key: ValueKey('product_$index'), item: item);
      case 'categories':
        return AssistantCategoriesView(key: ValueKey('categories_$index'), item: item);
      case 'subcategories':
        return AssistantSubcategoriesView(key: ValueKey('subcategories_$index'), item: item);
      case 'cart':
        return AssistantCartView(key: ValueKey('cart_$index'), item: item);
      default:
        // بقية المكونات تضاف في الخطوات القادمة
        return null;
    }
  }
}
