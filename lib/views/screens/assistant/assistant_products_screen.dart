import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/icons/arrow_back_icon.dart';
import '../../../data/models/product_model.dart';
import '../../widgets/new/new_product_card.dart';

// كل المنتجات التي ارسلها المساعد عند الضغط على عرض الكل
class AssistantProductsScreen extends StatelessWidget {
  final String title;
  final List<ProductModel> products;
  final bool isNew;

  const AssistantProductsScreen({
    super.key,
    required this.title,
    required this.products,
    this.isNew = false,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final cols = width > 900 ? 5 : width > 450 ? 4 : 2;

    return SafeArea(
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          scrolledUnderElevation: 0,
          elevation: 0,
          automaticallyImplyLeading: false,
          titleSpacing: 12,
          title: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textColor),
          ),
          actions: const [ArrowBack(), SizedBox(width: 6)],
        ),
        body: MasonryGridView.count(
          padding: const EdgeInsets.all(12),
          crossAxisCount: cols,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          itemCount: products.length,
          itemBuilder: (_, i) => NewProductCard(item: products[i], showNewBadge: isNew),
        ),
      ),
    );
  }
}
