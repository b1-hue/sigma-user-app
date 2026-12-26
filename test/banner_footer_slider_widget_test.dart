import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/image_full_url.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/controllers/banner_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/domain/models/banner_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/widgets/footer_banner_slider_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/banner/widgets/single_banner_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _FakeBannerController extends Fake
    with ChangeNotifier
    implements BannerController {
  _FakeBannerController(this._footerBannerList);
  final List<BannerModel>? _footerBannerList;
  int _footerIndex = 0;
  final List<Map<String, dynamic>> redirects = [];
  final List<int> pageChanges = [];

  @override
  List<BannerModel>? get footerBannerList => _footerBannerList;

  @override
  int? get footerBannerIndex => _footerIndex;

  @override
  void onChangeFooterBannerIndex(int index) {
    _footerIndex = index;
    pageChanges.add(index);
    notifyListeners();
  }

  @override
  void clickBannerRedirect(BuildContext context, int? id, Product? product,
      String? type, {String? url}) {
    redirects.add({
      'id': id,
      'product': product,
      'type': type,
      'url': url,
    });
  }
}

BannerModel _banner(int id, {int? resourceId, String? resourceType, Product? product}) {
  return BannerModel(
    id: id,
    resourceId: resourceId,
    resourceType: resourceType,
    product: product,
    photoFullUrl: ImageFullUrl(key: 'b$id', path: 'https://example.test/$id.png', status: 200),
  );
}

Widget _wrap(_FakeBannerController controller) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<BannerController>.value(value: controller),
      ChangeNotifierProvider<ThemeController>.value(value: _FakeTheme()),
    ],
    child: const MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: FooterBannerSliderWidget())),
    ),
  );
}

void main() {
  testWidgets('renders nothing for zero or one footer banner', (tester) async {
    final none = _FakeBannerController(null);
    addTearDown(none.dispose);
    await tester.pumpWidget(_wrap(none));
    expect(find.byType(CarouselSlider), findsNothing);
    expect(find.byType(SingleBannersWidget), findsNothing);

    final single = _FakeBannerController([_banner(1)]);
    addTearDown(single.dispose);
    await tester.pumpWidget(_wrap(single));
    expect(find.byType(CarouselSlider), findsNothing);
    expect(find.byType(SingleBannersWidget), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('renders the remaining single banner when there are two footer banners',
      (tester) async {
    final controller = _FakeBannerController([_banner(1), _banner(2, resourceId: 9)]);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_wrap(controller));

    final single = tester.widget<SingleBannersWidget>(find.byType(SingleBannersWidget));
    expect(single.bannerModel!.id, 2);
    expect(find.byType(CarouselSlider), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('carousel shows indicator, page changes and redirects tapped banners',
      (tester) async {
    final product = Product(id: 5, name: 'P', slug: 'p', status: 1);
    final controller = _FakeBannerController([
      _banner(1),
      _banner(2, resourceId: 20, resourceType: 'category'),
      _banner(3, resourceId: 30, resourceType: 'product', product: product),
    ]);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_wrap(controller));

    expect(find.byType(CarouselSlider), findsOneWidget);
    expect(find.text('1/ 2'), findsOneWidget);

    final carousel = tester.widget<CarouselSlider>(find.byType(CarouselSlider));
    carousel.options.onPageChanged!.call(1, CarouselPageChangedReason.manual);
    await tester.pump();
    expect(controller.pageChanges, [1]);
    expect(find.text('2/ 2'), findsOneWidget);

    final item0 = carousel.itemBuilder!(
      tester.element(find.byType(CarouselSlider)),
      0,
      0,
    ) as InkWell;
    item0.onTap!.call();
    expect(controller.redirects, [
      {
        'id': 20,
        'product': null,
        'type': 'category',
        'url': null,
      }
    ]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('banner with product resource forwards the product and null id skips tap',
      (tester) async {
    final product = Product(id: 7, name: 'Item', slug: 'item', status: 1);
    final controller = _FakeBannerController([
      _banner(1),
      _banner(2, resourceId: null, resourceType: 'product', product: product),
      _banner(3, resourceId: 33, resourceType: 'product', product: product),
    ]);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_wrap(controller));

    final carousel = tester.widget<CarouselSlider>(find.byType(CarouselSlider));
    final context = tester.element(find.byType(CarouselSlider));
    final item0 = carousel.itemBuilder!(context, 0, 0) as InkWell;
    final item1 = carousel.itemBuilder!(context, 1, 1) as InkWell;
    item0.onTap!.call();
    expect(controller.redirects, isEmpty);
    item1.onTap!.call();
    expect(controller.redirects.single['id'], 33);
    expect(controller.redirects.single['product'], same(product));
    expect(controller.redirects.single['type'], 'product');
    await tester.pumpWidget(const SizedBox());
  });
}
