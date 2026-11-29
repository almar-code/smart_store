import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import '../../../data/local/product_catalog.dart';
import '../../../data/models/assistant_reply.dart';
import '../../../data/models/product_model.dart';
import '../../../data/repos/product_repo.dart';
import '../../../data/services/product_service.dart';
import '../../../logic/chat/assistant_action_runner.dart';
import '../../../views/screens/assistant/assistant_products_screen.dart';
import '../../../views/widgets/new/new_product_card.dart';
import '../../constants/app_colors.dart';
import '../three_dots_loader.dart';

// مكون المنتجات داخل رد المساعد
// layout: grid او carousel و source: new او discounts
class AssistantProductsView extends StatefulWidget {
  final AssistantUi item;

  const AssistantProductsView({super.key, required this.item});

  // اقصى عدد يظهر داخل المحادثة
  static const int maxItems = 12;

  @override
  State<AssistantProductsView> createState() => _AssistantProductsViewState();
}

class _AssistantProductsViewState extends State<AssistantProductsView> {
  List<ProductModel> _products = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  // المنتجات من الكتالوج المحلي ثم من السيرفر للناقص
  Future<void> _resolve() async {
    final ids = widget.item.ids;
    var found = _fromCatalog(ids);

    if (found.length < ids.length) {
      await AssistantCatalogFiller.fill();
      found = _fromCatalog(ids);
    }

    if (!mounted) return;
    setState(() {
      _products = found;
      _loading = false;
    });
  }

  List<ProductModel> _fromCatalog(List<int> ids) =>
      ids.map(ProductCatalog.instance.byId).whereType<ProductModel>().toList();

  String? get _source => widget.item.str('source');

  bool get _showAll =>
      _products.length > AssistantProductsView.maxItems ||
      _source == 'new' ||
      _source == 'discounts';

  void _openAll() {
    final source = _source;
    if (source == 'new' || source == 'discounts') {
      AssistantActionRunner.run(AssistantAction('open_page', {'page': source}), context: context);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AssistantProductsScreen(
          title: widget.item.str('title') ?? tr('assistant_products_title'),
          products: _products,
          isNew: source == 'new',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: ThreeDotsLoader()),
      );
    }

    if (_products.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          tr('assistant_products_empty'),
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      );
    }

    final shown = _products.take(AssistantProductsView.maxItems).toList();
    final isCarousel = widget.item.str('layout') == 'carousel';
    final title = widget.item.str('title');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title != null || _showAll) _header(title),
        isCarousel ? _carousel(shown) : _grid(shown),
      ],
    );
  }

  // العنوان مع زر عرض الكل
  Widget _header(String? title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textColor),
            ),
          ),
          if (_showAll)
            TextButton(
              onPressed: _openAll,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
              ),
              child: Text(
                tr('assistant_show_all'),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }

  // شبكة تتغير اعمدتها حسب العرض
  Widget _grid(List<ProductModel> items) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final cols = w >= 700 ? 4 : w >= 480 ? 3 : 2;
        return MasonryGridView.count(
          crossAxisCount: cols,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          itemBuilder: (_, i) => NewProductCard(
            item: items[i],
            showNewBadge: _source == 'new',
          ),
        );
      },
    );
  }

  // شريط افقي
  Widget _carousel(List<ProductModel> items) {
    return SizedBox(
      height: 275,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) => SizedBox(
          width: 155,
          child: NewProductCard(
            item: items[i],
            showNewBadge: _source == 'new',
          ),
        ),
      ),
    );
  }
}

// جلب الكتالوج مرة واحدة عند نقص منتجات
class AssistantCatalogFiller {
  AssistantCatalogFiller._();

  // منتج واحد من الكتالوج او السيرفر
  static Future<ProductModel?> byId(int id) async {
    final found = ProductCatalog.instance.byId(id);
    if (found != null) return found;
    await fill();
    return ProductCatalog.instance.byId(id);
  }

  static Future<void>? _running;

  static Future<void> fill() => _running ??= _load().whenComplete(() => _running = null);

  static Future<void> _load() async {
    try {
      final all = await ProductRepo(apiService: ProductService()).fetchAllProductsUnfiltered();
      // لا نستبدل الموجود حتى لا تضيع حالة المفضلة
      final catalog = ProductCatalog.instance;
      catalog.absorb(all.where((p) => catalog.byId(p.pId) == null));
    } catch (e) {
      debugPrint('assistant catalog fill error: $e');
    }
  }
}
