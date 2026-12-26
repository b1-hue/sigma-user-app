import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/image_full_url.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/domain/models/product_details_model.dart'
    show Reviews;

void main() {
  test('product prices accept decimal strings and missing shipping data', () {
    final product = Product.fromJson({
      'unit_price': '12.50', 'purchase_price': '10', 'tax': '2.5',
      'discount': '1', 'shipping_cost': 'unknown',
    });
    expect(product.unitPrice, 12.5);
    expect(product.purchasePrice, 10);
    expect(product.tax, 2.5);
    expect(product.discount, 1);
    expect(product.shippingCost, isNull);
  });

  group('ProductModel', () {
    test('constructor stores every field and toJson maps them', () {
      final product = Product(id: 9, name: 'Mask', unitPrice: 12.5);
      final model = ProductModel(
        totalSize: 42,
        limit: 10,
        offset: 2,
        minPrice: 15.5,
        maxPrice: 99.5,
        products: [product],
      );

      expect(model.totalSize, 42);
      expect(model.limit, 10);
      expect(model.offset, 2);
      expect(model.minPrice, 15.5);
      expect(model.maxPrice, 99.5);
      expect(model.products, [product]);

      final json = model.toJson();
      expect(json['total_size'], 42);
      expect(json['limit'], 10);
      expect(json['offset'], 2);
      expect(json['min_price'], 15.5);
      expect(json['max_price'], 99.5);
      expect((json['products'] as List).single['id'], 9);
      expect((json['products'] as List).single['name'], 'Mask');
    });

    test('fromJson parses int and string numeric metadata plus products', () {
      final model = ProductModel.fromJson({
        'total_size': '17',
        'limit': 20,
        'offset': '3',
        'min_price': '5.25',
        'max_price': 80,
        'products': [
          {'id': 1, 'name': 'Thermometer', 'unit_price': 20},
          {'id': 2, 'name': 'Glucometer', 'unit_price': 35.5},
        ],
      });

      expect(model.totalSize, 17);
      expect(model.limit, 20);
      expect(model.offset, 3);
      expect(model.minPrice, 5.25);
      expect(model.maxPrice, 80.0);
      expect(model.products!.map((p) => p.name), ['Thermometer', 'Glucometer']);
      expect(model.products!.last.unitPrice, 35.5);
    });

    test('fromJson tolerates missing collections and malformed numbers', () {
      final model = ProductModel.fromJson({
        'total_size': 'not-a-number',
        'min_price': 'bad',
      });

      expect(model.totalSize, isNull);
      expect(model.limit, isNull);
      expect(model.offset, isNull);
      expect(model.minPrice, isNull);
      expect(model.maxPrice, isNull);
      expect(model.products, isNull);
      expect(model.toJson().containsKey('products'), isFalse);
    });

    test('fromJson with empty product list keeps an empty list', () {
      final model = ProductModel.fromJson({'products': []});
      expect(model.products, isNotNull);
      expect(model.products, isEmpty);
    });
  });

  group('Product constructor', () {
    test('assigns every supported constructor field', () {
      final categoryIds = [CategoryIds(position: 1)];
      final imagesFullUrl = [
        ImageFullUrl(key: 'k', path: 'https://cdn/x.png', status: 200),
      ];
      final thumbnailFullUrl =
          ImageFullUrl(key: 't', path: 'https://cdn/t.png', status: 200);
      final colors = [ProductColors(name: 'Red', code: 'f00')];
      final choiceOptions = [
        ChoiceOptions(name: 'Size', title: 'Size', options: ['S', 'M']),
      ];
      final variation = [
        Variation(type: 'S', price: 12.5, sku: 'SKU-1', qty: 4),
      ];
      final rating = [Rating(average: '4.5')];
      final reviews = [
        Reviews(
          id: 7,
          productId: 11,
          comment: 'ok',
          rating: 5,
          createdAt: '2026-01-01',
        ),
      ];

      final product = Product(
        id: 11,
        addedBy: 'admin',
        userId: 3,
        name: 'Stethoscope',
        slug: 'stethoscope',
        productType: 'physical',
        categoryIds: categoryIds,
        unit: 'pc',
        minQty: 1,
        refundable: 1,
        digitalProductType: 'ready',
        digitalFileReady: 'file.zip',
        images: const ['https://cdn/1.png'],
        imagesFullUrl: imagesFullUrl,
        thumbnail: 'thumb.png',
        thumbnailFullUrl: thumbnailFullUrl,
        colors: colors,
        variantProduct: 'variant',
        attributes: const ['a', 'b'],
        choiceOptions: choiceOptions,
        variation: variation,
        unitPrice: 120.5,
        purchasePrice: 100.25,
        tax: 14.0,
        taxModel: 'include',
        taxType: 'percent',
        discount: 5.5,
        discountType: 'flat',
        currentStock: 9,
        details: 'details text',
        attachment: 'att.pdf',
        createdAt: '2026-01-01',
        updatedAt: '2026-01-02',
        featuredStatus: 1,
        rating: rating,
        shippingCost: 25.0,
        isMultiPly: 1,
        reviewCount: 8,
        videoUrl: 'https://video/1.mp4',
        minimumOrderQty: 2,
        wishList: 4,
        brand: Brand(name: 'Sigma'),
        status: 1,
        reviews: reviews,
        reviewsAvgRating: '4.8',
      );

      expect(product.id, 11);
      expect(product.productNumber, 'P11');
      expect(product.addedBy, 'admin');
      expect(product.userId, 3);
      expect(product.name, 'Stethoscope');
      expect(product.slug, 'stethoscope');
      expect(product.categoryIds, same(categoryIds));
      expect(product.unit, 'pc');
      expect(product.minQty, 1);
      expect(product.refundable, 1);
      expect(product.digitalProductType, 'ready');
      expect(product.digitalFileReady, 'file.zip');
      expect(product.images, ['https://cdn/1.png']);
      expect(product.imagesFullUrl, same(imagesFullUrl));
      expect(product.thumbnail, 'thumb.png');
      expect(product.thumbnailFullUrl, same(thumbnailFullUrl));
      expect(product.colors, same(colors));
      expect(product.attributes, ['a', 'b']);
      expect(product.choiceOptions, same(choiceOptions));
      expect(product.variation, same(variation));
      expect(product.unitPrice, 120.5);
      expect(product.purchasePrice, 100.25);
      expect(product.tax, 14.0);
      expect(product.taxModel, 'include');
      expect(product.taxType, 'percent');
      expect(product.discount, 5.5);
      expect(product.discountType, 'flat');
      expect(product.currentStock, 9);
      expect(product.details, 'details text');
      expect(product.createdAt, '2026-01-01');
      expect(product.updatedAt, '2026-01-02');
      expect(product.rating, same(rating));
      expect(product.shippingCost, 25.0);
      expect(product.isMultiPly, 1);
      expect(product.reviewCount, 8);
      expect(product.videoUrl, 'https://video/1.mp4');
      expect(product.minimumOrderQuantity, 2);
      expect(product.status, 1);
      expect(product.reviews, same(reviews));
      expect(product.reviewsAvgRating, '4.8');
    });

    test('keeps optional fields null and derives productNumber', () {
      final bare = Product();
      expect(bare.id, isNull);
      expect(bare.productNumber, isNull);
      expect(bare.refundable, isNull);
      expect(bare.digitalProductType, isNull);
      expect(bare.digitalFileReady, isNull);
      expect(bare.videoUrl, isNull);
      expect(bare.reviews, isNull);
      expect(bare.reviewsAvgRating, isNull);
      expect(bare.unitPrice, isNull);
      expect(bare.minimumOrderQuantity, isNull);

      final withId = Product(id: 5, refundable: 0, videoUrl: 'v');
      expect(withId.productNumber, 'P5');
      expect(withId.refundable, 0);
      expect(withId.videoUrl, 'v');
      expect(withId.reviews, isNull);
      expect(withId.reviewsAvgRating, isNull);
    });
  });

  group('Product.fromJson', () {
    Map<String, dynamic> fullProductJson() => {
          'id': 21,
          'administrative_reference': 'SIG-21',
          'added_by': 'vendor',
          'user_id': 4,
          'name': 'Oximeter',
          'slug': 'oximeter',
          'product_type': 'physical',
          'category_ids': [
            {'position': 1},
            {'position': 2},
          ],
          'unit': 'pc',
          'min_qty': 2,
          'refundable': '1',
          'digital_product_type': 'ready',
          'digital_file_ready': 'file.pdf',
          'images': ['a.png', 'b.png'],
          'images_full_url': [
            {'key': 'img', 'path': 'https://cdn/a.png', 'status': 200},
            {'key': 'bad', 'path': 'https://cdn/b.png', 'status': 404},
          ],
          'thumbnail': 'thumb.png',
          'colors_formatted': [
            {'name': 'Blue', 'code': '00f'},
          ],
          'attributes': ['x', 'y'],
          'choice_options': [
            {'name': 'size', 'title': 'Size', 'options': ['S', 'L']},
          ],
          'variation': [
            {'type': 'S', 'price': 10, 'sku': 'S-1', 'qty': 3},
          ],
          'unit_price': 120,
          'purchase_price': 90.5,
          'tax': 14,
          'tax_model': 'include',
          'tax_type': 'percent',
          'discount': 5,
          'discount_type': 'flat',
          'current_stock': 12,
          'details': '<p>details</p>',
          'created_at': '2026-01-01',
          'updated_at': '2026-01-02',
          'rating': [
            {'average': 4.5},
          ],
          'shipping_cost': '15.5',
          'multiply_qty': '1',
          'reviews_count': '6',
          'video_url': 'https://video/2.mp4',
          'minimum_order_qty': 3,
          'wish_list_count': '7',
          'brand': {'name': 'SigmaMed'},
          'thumbnail_full_url': {'key': 't', 'path': 'https://cdn/t.png', 'status': 200},
          'digital_file_ready_full_url': {'key': 'd', 'path': 'https://cdn/d.pdf', 'status': 200},
          'preview_file_full_url': {'key': 'p', 'path': 'https://cdn/p.png', 'status': 200},
          'clearance_sale': {
            'id': 1,
            'added_by': 'admin',
            'product_id': 21,
            'setup_id': '5',
            'user_id': 1,
            'shop_id': 2,
            'is_active': 1,
            'discount_type': 'flat',
            'discount_amount': '12.5',
            'created_at': '2026-01-03',
            'updated_at': '2026-01-04',
          },
          'status': 1,
          'reviews': [
            {
              'id': 9,
              'product_id': 21,
              'customer_id': 3,
              'comment': 'great',
              'rating': 5,
            },
          ],
          'reviews_avg_rating': '4.9',
        };

    test('parses nested identity, media, options, pricing and related data', () {
      final product = Product.fromJson(fullProductJson());

      expect(product.id, 21);
      expect(product.productNumber, 'SIG-21');
      expect(product.addedBy, 'vendor');
      expect(product.userId, 4);
      expect(product.name, 'Oximeter');
      expect(product.slug, 'oximeter');
      expect(product.productType, 'physical');
      expect(product.categoryIds!.map((c) => c.position), [1, 2]);
      expect(product.unit, 'pc');
      expect(product.minQty, 2);
      expect(product.refundable, 1);
      expect(product.digitalProductType, 'ready');
      expect(product.digitalFileReady, 'file.pdf');
      expect(product.images, ['a.png', 'b.png']);
      expect(product.imagesFullUrl!.map((i) => i.path),
          ['https://cdn/a.png', '']);
      expect(product.thumbnail, 'thumb.png');
      expect(product.colors!.single.code, '00f');
      expect(product.attributes, ['x', 'y']);
      expect(product.choiceOptions!.single.options, ['S', 'L']);
      expect(product.variation!.single.price, 10.0);
      expect(product.variation!.single.sku, 'S-1');
      expect(product.variation!.single.qty, 3);
      expect(product.unitPrice, 120.0);
      expect(product.purchasePrice, 90.5);
      expect(product.tax, 14.0);
      expect(product.taxModel, 'include');
      expect(product.taxType, 'percent');
      expect(product.discount, 5.0);
      expect(product.discountType, 'flat');
      expect(product.currentStock, 12);
      expect(product.details, '<p>details</p>');
      expect(product.createdAt, '2026-01-01');
      expect(product.updatedAt, '2026-01-02');
      expect(product.rating!.single.average, '4.5');
      expect(product.shippingCost, 15.5);
      expect(product.isMultiPly, 1);
      expect(product.reviewCount, 6);
      expect(product.videoUrl, 'https://video/2.mp4');
      expect(product.minimumOrderQuantity, 3);
      expect(product.brand!.name, 'SigmaMed');
      expect(product.thumbnailFullUrl!.path, 'https://cdn/t.png');
      expect(product.digitalFileReadyFullUrl!.path, 'https://cdn/d.pdf');
      expect(product.previewFileFullUrl!.path, 'https://cdn/p.png');
      expect(product.clearanceSale!.setupId, 5);
      expect(product.clearanceSale!.discountAmount, 12.5);
      expect(product.status, 1);
      expect(product.reviews!.single.comment, 'great');
      expect(product.wishList, 7);
      expect(product.reviewsAvgRating, '4.9');
      expect(product.toJson()['administrative_reference'], 'SIG-21');
      expect(product.toJson()['brand'], {'name': 'SigmaMed'});
    });

    test('decodes JSON-encoded string collections and applies defaults', () {
      final product = Product.fromJson({
        'id': 30,
        'category_ids': '[{"position":3}]',
        'images': '["x.png"]',
        'attributes': '["a"]',
        'colors_formatted': '[{"name":"Green","code":"0f0"}]',
        'choice_options': '[{"name":"n","title":"T","options":["1"]}]',
        'variation': '[{"type":"v","price":2.5,"sku":"s","qty":1}]',
        'minimum_order_qty': '4',
        'wish_list_count': 2,
      });

      expect(product.categoryIds!.single.position, 3);
      expect(product.images, ['x.png']);
      expect(product.attributes, ['a']);
      expect(product.colors!.single.name, 'Green');
      expect(product.choiceOptions!.single.options, ['1']);
      expect(product.variation!.single.price, 2.5);
      expect(product.taxModel, 'exclude');
      expect(product.currentStock, 0);
      expect(product.minimumOrderQuantity, 4);
      expect(product.wishList, 2);
      expect(product.productNumber, 'P30');
      expect(product.shippingCost, isNull);
      expect(product.isMultiPly, isNull);
      expect(product.reviewCount, isNull);
      expect(product.reviews, isNull);
    });

    test('defaults minimum order quantity when key is absent', () {
      final product = Product.fromJson({'id': 31});
      expect(product.minimumOrderQuantity, 1);
      expect(product.taxModel, 'exclude');
    });
  });

  group('nested product models', () {
    test('CategoryIds and ProductColors round trip', () {
      final categoryIds = CategoryIds.fromJson({'position': 2});
      final colors = ProductColors.fromJson({'name': 'Red', 'code': 'f00'});
      expect(categoryIds.toJson(), {'position': 2});
      expect(colors.name, 'Red');
      expect(colors.code, 'f00');
      expect(colors.toJson(), {'name': 'Red', 'code': 'f00'});
    });

    test('ChoiceOptions parses options only when present', () {
      final withOptions = ChoiceOptions.fromJson({
        'name': 'size',
        'title': 'Size',
        'options': ['S', 'M'],
      });
      final withoutOptions = ChoiceOptions.fromJson({'name': 'color'});
      expect(withOptions.options, ['S', 'M']);
      expect(withOptions.toJson(),
          {'name': 'size', 'title': 'Size', 'options': ['S', 'M']});
      expect(withoutOptions.options, isNull);
    });

    test('Variation, Rating and Brand round trip values', () {
      final variation =
          Variation.fromJson({'type': 'M', 'price': 9, 'sku': 'M-9', 'qty': 2});
      expect(variation.type, 'M');
      expect(variation.price, 9.0);
      expect(variation.sku, 'M-9');
      expect(variation.qty, 2);
      expect(variation.toJson(),
          {'type': 'M', 'price': 9.0, 'sku': 'M-9', 'qty': 2});

      final rating = Rating.fromJson({'average': 4});
      expect(rating.average, '4');
      expect(rating.toJson(), {'average': '4'});

      final brand = Brand.fromJson({'name': 'BrandX'});
      expect(brand.name, 'BrandX');
      expect(brand.toJson(), {'name': 'BrandX'});
    });

    test('ClearanceSale parses numeric strings and serializes', () {
      final sale = ClearanceSale.fromJson({
        'id': 1,
        'added_by': 'admin',
        'product_id': 2,
        'setup_id': '3',
        'user_id': 4,
        'shop_id': 5,
        'is_active': 1,
        'discount_type': 'percent',
        'discount_amount': '10.5',
        'created_at': 'c',
        'updated_at': 'u',
      });
      expect(sale.setupId, 3);
      expect(sale.discountAmount, 10.5);
      expect(sale.toJson()['setup_id'], 3);
      expect(sale.toJson()['discount_amount'], 10.5);

      final nullSale = ClearanceSale.fromJson({});
      expect(nullSale.discountAmount, isNull);
      expect(nullSale.setupId, isNull);
    });
  });
}
