import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/assistant_reply.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/subcategory_model.dart';
import '../../../data/repos/category_repo.dart';
import '../../../data/repos/subcategory_repo.dart';
import '../../../logic/cart/cart_cubit.dart';
import '../../../logic/cart/cart_state.dart';
import '../../../logic/categories/category_cubit.dart';
import '../../../logic/categories/category_state.dart';
import '../../../logic/chat/assistant_action_runner.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_endpoints.dart';
import '../../constants/app_shadow.dart';
import '../../di/injection_container.dart' as di;
import '../buttons/app_button.dart';
import '../colors/circleOfColor.dart';
import '../three_dots_loader.dart';
import 'assistant_products_view.dart';

bool _isEn(BuildContext c) => c.locale.languageCode == 'en';

// تشغيل امر من مكون
void _run(BuildContext context, String action, [Map<String, dynamic> data = const {}]) {
  AssistantActionRunner.run(AssistantAction(action, {'action': action, ...data}), context: context);
}

// زر ثانوي بحدود فقط
Widget _outlineButton(String label, VoidCallback onTap) {
  return IntrinsicWidth(
    child: SizedBox(
      height: 38,
      child: AppButton(
        label: label,
        fontSize: 13,
        color: Colors.transparent,
        textColor: AppColors.primary,
        borderColor: AppColors.primary.withOpacity(0.6),
        onTap: onTap,
      ),
    ),
  );
}

Widget _mainButton(String label, VoidCallback onTap) {
  return IntrinsicWidth(
    child: SizedBox(height: 38, child: AppButton(label: label, fontSize: 13, onTap: onTap)),
  );
}

// =============== بطاقة منتج كبيرة ===============
// id
class AssistantProductCardView extends StatefulWidget {
  final AssistantUi item;

  const AssistantProductCardView({super.key, required this.item});

  @override
  State<AssistantProductCardView> createState() => _AssistantProductCardViewState();
}

class _AssistantProductCardViewState extends State<AssistantProductCardView> {
  ProductModel? _product;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = widget.item.integer('id');
    final p = id == null ? null : await AssistantCatalogFiller.byId(id);
    if (!mounted) return;
    setState(() {
      _product = p;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: ThreeDotsLoader()),
      );
    }
    final p = _product;
    if (p == null) {
      return Text(tr('assistant_products_empty'), style: TextStyle(fontSize: 13, color: AppColors.textSecondary));
    }

    final isEn = _isEn(context);
    final name = isEn ? (p.pNameEn ?? p.pName) : p.pName;
    final desc = (isEn ? (p.pDescriptionEn ?? p.pDescription) : p.pDescription) ?? '';
    // نفس حساب الخصم في بطاقات التطبيق
    final discount = p.discount?.discountPerce ?? 0;
    final price = p.pPrice - discount;

    final image = ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: 3 / 4,
        child: CachedNetworkImage(
          imageUrl: ApiEndpoints.productImageUrl(p.pImage),
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(color: AppColors.baseColor),
          errorWidget: (_, __, ___) => Image.asset('assets/images/app icon/icon.png', fit: BoxFit.contain),
        ),
      ),
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textColor)),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(
              '${price.toStringAsFixed(2)} \$',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            if (discount > 0) ...[
              const SizedBox(width: 8),
              Text(
                '${p.pPrice.toStringAsFixed(2)} \$',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ],
          ],
        ),
        if (desc.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            desc,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
          ),
        ],
        if (p.colors.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            children: p.colors
                .take(8)
                .map((c) => CircleOfColor(code: c.colorCode ?? '#000000', width: 18, height: 18))
                .toList(),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _mainButton(tr('add_to_cart'), () => _run(context, 'add_to_cart', {'id': p.pId})),
            _outlineButton(tr('tip_try_on'), () => _run(context, 'try_on', {'id': p.pId})),
            _outlineButton(tr('assistant_details'), () => _run(context, 'open_product', {'id': p.pId})),
          ],
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor.withOpacity(0.6)),
        boxShadow: AppShadow.commonShadow,
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          // جنبا الى جنب في الشاشات الواسعة
          if (c.maxWidth >= 480) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 190, child: image),
                const SizedBox(width: 14),
                Expanded(child: details),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(child: SizedBox(width: 220, child: image)),
              const SizedBox(height: 10),
              details,
            ],
          );
        },
      ),
    );
  }
}

// =============== بيانات الاقسام ===============
class _StoreSections {
  static List<SubcategoryModel>? _subs;

  // كل الاقسام الفرعية مرة واحدة
  static Future<List<SubcategoryModel>> subcategories() async {
    if (_subs != null) return _subs!;
    try {
      _subs = await di.sl<SubcategoryRepo>().getSubcategories();
    } catch (e) {
      debugPrint('assistant subcategories error: $e');
      return const [];
    }
    return _subs!;
  }

  static Future<List<CategoryModel>> categories(BuildContext context) async {
    final s = context.read<CategoryCubit>().state;
    if (s is CategoryLoaded) return s.categories;
    try {
      return await di.sl<CategoryRepo>().getCategories();
    } catch (e) {
      debugPrint('assistant categories error: $e');
      return const [];
    }
  }
}

// =============== بطاقات الاقسام ===============
// ids او all
class AssistantCategoriesView extends StatefulWidget {
  final AssistantUi item;

  const AssistantCategoriesView({super.key, required this.item});

  @override
  State<AssistantCategoriesView> createState() => _AssistantCategoriesViewState();
}

class _AssistantCategoriesViewState extends State<AssistantCategoriesView> {
  List<CategoryModel> _cats = const [];
  List<SubcategoryModel> _subs = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await _StoreSections.categories(context);
    final subs = await _StoreSections.subcategories();
    final ids = widget.item.ids;
    if (!mounted) return;
    setState(() {
      _cats = ids.isEmpty ? all : all.where((c) => ids.contains(c.id)).toList();
      _subs = subs;
      _loading = false;
    });
  }

  // صورة القسم من اول قسم فرعي له صورة
  String? _imageOf(int catId) {
    for (final s in _subs) {
      if (s.catId == catId && (s.subcatImage ?? '').isNotEmpty) return s.subcatImage;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: ThreeDotsLoader()),
      );
    }
    if (_cats.isEmpty) return const SizedBox.shrink();

    final isEn = _isEn(context);
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 700 ? 4 : c.maxWidth >= 480 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.5,
          ),
          itemCount: _cats.length,
          itemBuilder: (_, i) {
            final cat = _cats[i];
            final img = _imageOf(cat.id);
            final name = isEn ? (cat.nameEn ?? cat.name) : cat.name;
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _run(context, 'open_category', {'category_id': cat.id}),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (img != null)
                      CachedNetworkImage(
                        imageUrl: ApiEndpoints.subCategoryImageUrl(img),
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => Container(color: AppColors.primary.withOpacity(0.2)),
                      )
                    else
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [Color(0xFF03C383), Color(0xFF25F5FC)]),
                        ),
                      ),
                    // تدرج لوضوح الاسم
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xAA000000)],
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      start: 10,
                      end: 10,
                      bottom: 8,
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// =============== شرائح الاقسام الفرعية ===============
// category_id, ids او all
class AssistantSubcategoriesView extends StatefulWidget {
  final AssistantUi item;

  const AssistantSubcategoriesView({super.key, required this.item});

  @override
  State<AssistantSubcategoriesView> createState() => _AssistantSubcategoriesViewState();
}

class _AssistantSubcategoriesViewState extends State<AssistantSubcategoriesView> {
  List<SubcategoryModel> _subs = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await _StoreSections.subcategories();
    final catId = widget.item.integer('category_id');
    final ids = widget.item.ids;
    if (!mounted) return;
    setState(() {
      _subs = all
          .where((s) => catId == null || s.catId == catId)
          .where((s) => ids.isEmpty || ids.contains(s.subcatId))
          .toList();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: ThreeDotsLoader()),
      );
    }
    if (_subs.isEmpty) return const SizedBox.shrink();

    final isEn = _isEn(context);
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _subs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final s = _subs[i];
          final name = isEn ? (s.subcatNameEn ?? s.subcatName) : s.subcatName;
          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _run(context, 'open_category', {'category_id': s.catId, 'subcategory_id': s.subcatId}),
            child: SizedBox(
              width: 78,
              child: Column(
                children: [
                  Container(
                    width: 66,
                    height: 66,
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [Color(0xFF03C383), Color(0xFF25F5FC)]),
                    ),
                    child: ClipOval(
                      child: CachedNetworkImage(
                        imageUrl: ApiEndpoints.subCategoryImageUrl(s.subcatImage),
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => Container(
                          color: AppColors.backgroundSecondary,
                          child: Icon(CupertinoIcons.square_grid_2x2, color: AppColors.primary, size: 22),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textColor),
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

// =============== ملخص السلة ===============
class AssistantCartView extends StatefulWidget {
  final AssistantUi item;

  const AssistantCartView({super.key, required this.item});

  @override
  State<AssistantCartView> createState() => _AssistantCartViewState();
}

class _AssistantCartViewState extends State<AssistantCartView> {
  @override
  void initState() {
    super.initState();
    // تحديث السلة بدون حالة تحميل
    if (AssistantActionRunner.isLoggedIn(context)) {
      context.read<CartCubit>().fetchCart(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartCubit, CartState>(
      builder: (context, state) {
        final cubit = context.read<CartCubit>();
        final items = cubit.allProducts;

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.backgroundSecondary,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderColor),
          ),
          child: items.isEmpty
              ? Row(
                  children: [
                    Icon(CupertinoIcons.cart, color: AppColors.textSecondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tr('assistant_cart_empty'),
                        style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // صور اول المنتجات
                    SizedBox(
                      height: 64,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: items.length > 6 ? 6 : items.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) => ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: CachedNetworkImage(
                            imageUrl: ApiEndpoints.productImageUrl(items[i].productImage),
                            width: 50,
                            height: 64,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Container(width: 50, color: AppColors.baseColor),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr('assistant_cart_items', args: ['${cubit.itemCount}']),
                                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${tr('total')}: ${(cubit.totalPrice - cubit.totalDiscount).toStringAsFixed(2)} \$',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textColor),
                              ),
                            ],
                          ),
                        ),
                        _mainButton(tr('assistant_open_cart'), () => _run(context, 'open_page', {'page': 'cart'})),
                      ],
                    ),
                  ],
                ),
        );
      },
    );
  }
}
