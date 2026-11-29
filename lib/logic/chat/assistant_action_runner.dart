import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/bloc/theme_bloc.dart';
import '../../core/theme/bloc/theme_event.dart';
import '../../core/constants/app_endpoints.dart';
import '../../core/utils/local_notification_helper.dart';
import '../../core/widgets/assistant/assistant_products_view.dart';
import '../../core/widgets/heart_overlay_notifier.dart';
import '../../data/models/assistant_reply.dart';
import '../../views/screens/address/user_addresses_screen.dart';
import '../../views/screens/cart/cart_screen.dart';
import '../../views/screens/discounts/discounts_screen.dart';
import '../../views/screens/favorites/favorites_screen.dart';
import '../../views/screens/notifications/notifications_screen.dart';
import '../../views/screens/orders/orders_screen.dart';
import '../../views/screens/product/product_details_screen.dart';
import '../../views/screens/product/products_screen.dart';
import '../../views/screens/profile/profile_screen.dart';
import '../../views/screens/try_on/virtual_try_on_screen.dart';
import '../../views/widgets/login/login.dart';
import '../../views/widgets/product/productdetailsheet.dart';
import '../live_try_on/live_try_on_cubit.dart';
import '../login/login_cubit.dart';
import '../navigation/navigation_cubit.dart';
import '../products/product_cubit.dart';
import 'chat_cubit.dart';

// منفذ اوامر المساعد داخل التطبيق
// n8n للقراءة فقط وكل تغيير بيانات يتم من هنا عبر لارافيل
class AssistantActionRunner {
  AssistantActionRunner._();

  // اوامر مسموح تنفيذها تلقائيا بدون ضغط العميل
  static const Set<String> _autoAllowed = {
    'open_page',
    'open_product',
    'open_category',
    'set_theme',
    'set_language',
  };

  // تبويبات الواجهة الرئيسية
  static const Map<String, int> _tabs = {'reels': 0, 'new': 1, 'home': 2};

  // صفحات تحتاج تسجيل دخول
  static const Set<String> _loginPages = {'orders', 'addresses', 'profile'};

  // تنفيذ اوامر auto القادمة مع الرد
  static Future<void> runAuto(List<AssistantAction> actions) async {
    for (final a in actions) {
      if (!_autoAllowed.contains(a.name)) continue;
      await run(a);
    }
  }

  // تنفيذ امر واحد من زر او تلقائيا
  static Future<void> run(AssistantAction a, {BuildContext? context}) async {
    final ctx = context ?? navigatorKey.currentContext;
    if (ctx == null || !ctx.mounted) return;

    switch (a.name) {
      case 'open_page':
        _openPage(ctx, a.str('page') ?? a.str('value') ?? '');
        break;
      case 'open_product':
        await _openProduct(a.integer('id'));
        break;
      case 'open_category':
        _openCategory(a.integer('category_id'), a.integer('subcategory_id'));
        break;
      case 'set_theme':
        await _setTheme(ctx, a.str('value') ?? 'toggle');
        break;
      case 'set_language':
        final lang = a.str('value');
        if (lang == 'ar' || lang == 'en') {
          await ctx.setLocale(Locale(lang!));
          _rebuildAll();
        }
        break;
      case 'send':
        final text = a.str('text')?.trim() ?? '';
        if (text.isNotEmpty) await ChatCubit().sendText(text);
        break;
      case 'login':
        if (!isLoggedIn(ctx)) Login().loginDialog(ctx);
        break;
      case 'add_to_cart':
        await _addToCart(ctx, a.integer('id'));
        break;
      case 'try_on':
        await _tryOn(ctx, a.integer('id'));
        break;
      case 'toggle_favorite':
        await _favorite(ctx, a);
        break;
      default:
        // بقية الاوامر تضاف في الخطوات القادمة
        debugPrint('assistant action not supported yet: ${a.name}');
    }
  }

  static bool isLoggedIn(BuildContext ctx) {
    final session = Supabase.instance.client.auth.currentSession;
    return session != null && ctx.read<LoginCubit>().state;
  }

  static void _push(Widget page) {
    navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => page));
  }

  static void _openPage(BuildContext ctx, String page) {
    if (_loginPages.contains(page) && !isLoggedIn(ctx)) {
      Login().loginDialog(ctx);
      return;
    }

    // تبويب في الواجهة الرئيسية
    final tab = _tabs[page];
    if (tab != null) {
      // نقرأ الكيوبت قبل اغلاق الصفحات
      final nav = ctx.read<NavigationCubit>();
      navigatorKey.currentState?.popUntil((r) => r.isFirst);
      nav.updateIndex(tab);
      return;
    }

    switch (page) {
      case 'cart':
        _push(const CartScreen(screenOnly: true));
        break;
      case 'favorites':
        _push(const FavoritesScreen(screenOnly: true));
        break;
      case 'orders':
        _push(const OrdersScreen());
        break;
      case 'addresses':
        _push(const UsrAddress());
        break;
      case 'profile':
        _push(const ProfileScreen());
        break;
      case 'notifications':
        _push(const NotificationsScreen());
        break;
      case 'discounts':
        _push(const DiscountsScreen());
        break;
      default:
        debugPrint('assistant unknown page: $page');
    }
  }

  // صفحة تفاصيل المنتج نفسه
  static Future<void> _openProduct(int? id) async {
    if (id == null) return;
    final p = await AssistantCatalogFiller.byId(id);
    if (p == null) return;
    _push(ProductDetailsScreen(product: p, subCategoryID: p.subCatId));
  }

  static void _openCategory(int? categoryId, int? subId) {
    if (categoryId == null && subId == null) return;
    _push(ProductScreens(categoryID: categoryId, subCategoryID: subId));
  }

  static Future<void> _setTheme(BuildContext ctx, String value) async {
    final bloc = ctx.read<ThemeBloc>();
    final wantDark = value == 'toggle' ? !bloc.state.isDark : value == 'dark';
    if (wantDark == bloc.state.isDark) return;
    bloc.add(ToggleThemeEvent());
    // ننتظر تغير الحالة ثم نعيد رسم كل الصفحات المفتوحة
    try {
      await bloc.stream.firstWhere((s) => s.isDark == wantDark).timeout(const Duration(seconds: 3));
    } catch (_) {}
    _rebuildAll();
  }

  // الوان AppColors ثابتة فالصفحات المفتوحة فوق الرئيسية لا تتحدث وحدها
  static void _rebuildAll() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final root = navigatorKey.currentContext;
      if (root is! Element) return;
      void mark(Element e) {
        e.markNeedsBuild();
        e.visitChildren(mark);
      }
      root.visitChildren(mark);
    });
  }

  // المفضلة عبر نفس كيوبت التطبيق ولارافيل
  // value: true للاضافة و false للحذف والافتراضي اضافة
  static Future<void> _favorite(BuildContext ctx, AssistantAction a) async {
    final id = a.integer('id');
    if (id == null) return;
    if (!isLoggedIn(ctx)) {
      Login().loginDialog(ctx);
      return;
    }
    final p = await AssistantCatalogFiller.byId(id);
    if (p == null || !ctx.mounted) return;

    final want = a.data['value'] != false && a.str('value') != 'false';
    if (p.isFavorite == want) return;

    final cubit = ctx.read<ProductCubit>();
    try {
      HeartOverlayNotifier.show(ctx, isLike: want);
    } catch (_) {}
    await cubit.toggleProductFavorite(product: p);
  }

  // التجربة الحية ان كانت مفتوحة والا تجربة الصورة
  static Future<void> _tryOn(BuildContext ctx, int? id) async {
    if (id == null) return;
    final p = await AssistantCatalogFiller.byId(id);
    if (p == null || !ctx.mounted) return;
    if (ctx.read<LiveTryOnCubit>().handleProductTap(p)) return;
    _push(VirtualTryOnScreen(garmentUrl: ApiEndpoints.productImageUrl(p.pImage)));
  }

  // نافذة اللون والمقاس الحالية هي التأكيد
  static Future<void> _addToCart(BuildContext ctx, int? id) async {
    if (id == null) return;
    final p = await AssistantCatalogFiller.byId(id);
    if (p == null || !ctx.mounted) return;
    ProductDetailsDialog.show(ctx, p);
  }
}
