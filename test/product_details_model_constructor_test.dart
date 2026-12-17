import 'package:flutter_sixvalley_ecommerce/data/model/image_full_url.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart'
    as product_model;
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/seller_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/domain/models/product_details_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('constructor keeps every provided value and derives the product number',
      () {
    final reviews = [
      Reviews(
        id: 3,
        productId: 4,
        customerId: 5,
        comment: 'comment',
        attachment: 'attachment',
        rating: 4,
        status: 1,
        createdAt: '2026-01-01',
        updatedAt: '2026-01-02',
        customer: Customer(
          id: 6,
          fName: 'First',
          lName: 'Last',
          phone: '0100',
          image: 'image.png',
          email: 'c@example.com',
        ),
        attachmentFullUrl: [
          ImageFullUrl(key: 'k', path: 'https://example.test/a.png', status: 200),
        ],
      ),
    ];
    final clearanceSale = product_model.ClearanceSale(
      id: 8,
      discountType: 'percent',
      discountAmount: 10,
    );
    final product = ProductDetailsModel(
      id: 42,
      addedBy: 'admin',
      userId: 9,
      name: 'Product',
      slug: 'product',
      productType: 'physical',
      categoryIds: [CategoryIds(id: 'c1', position: 1)],
      brandId: 2,
      unit: 'pc',
      minQty: 1,
      refundable: 1,
      digitalProductType: 'ready_after_sell',
      digitalFileReady: 'file',
      images: ['i.png'],
      imagesFullUrl: [
        ImageFullUrl(key: 'i', path: 'https://example.test/i.png', status: 200),
      ],
      colorImage: [ColorImage(color: 'red', imageName: 'r.png')],
      colorImagesFullUrl: [
        ColorImagesFullUrl(
          color: 'blue',
          imageName:
              ImageFullUrl(key: 'b', path: 'https://example.test/b.png', status: 200),
        ),
      ],
      thumbnail: 't.png',
      thumbnailFullUrl:
          ImageFullUrl(key: 't', path: 'https://example.test/t.png', status: 200),
      featured: 1,
      videoProvider: 'youtube',
      videoUrl: 'https://example.test/video',
      colors: [ColorModel.fromJson({'name': 'Red', 'code': '#f00'})],
      variantProduct: 1,
      attributes: [1, 2],
      choiceOptions: [
        product_model.ChoiceOptions.fromJson({
          'title': 'Size',
          'options': ['S', 'M'],
        }),
      ],
      variation: [
        product_model.Variation.fromJson({
          'type': 'Size',
          'price': 10,
          'sku': 'sku-1',
          'qty': 2,
        }),
      ],
      published: 1,
      unitPrice: 100.5,
      purchasePrice: 80.25,
      tax: 14,
      taxModel: 'exclude',
      taxType: 'percent',
      discount: 5,
      discountType: 'flat',
      currentStock: 20,
      minimumOrderQty: 2,
      details: 'details',
      freeShipping: 1,
      createdAt: 'created',
      updatedAt: 'updated',
      status: 1,
      featuredStatus: 1,
      metaTitle: 'meta title',
      metaDescription: 'meta description',
      metaImage: 'meta.png',
      requestStatus: 1,
      deniedNote: 'denied',
      shippingCost: 15.5,
      multiplyQty: 1,
      code: 'SKU',
      reviewsCount: 2,
      averageReview: '4.5',
      reviews: reviews,
      seller: Seller(id: 7, fName: 'Seller'),
      digitalProductFileTypes: ['pdf'],
      digitalProductExtensions: {
        'pdf': ['pdf'],
      },
      digitalVariation: [
        DigitalVariation(
          id: 1,
          productId: 42,
          variantKey: 'key',
          sku: 'sku',
          price: 100,
          file: 'file',
          createdAt: 'created',
          updatedAt: 'updated',
        ),
      ],
      productImagesNull: false,
      previewFileFullUrl: ImageFullUrl(
        key: 'p',
        path: 'https://example.test/p.png',
        status: 200,
      ),
      authors: ['Author'],
      publishingHouse: ['House'],
      restockRequestedList: ['variant'],
      isRestockRequested: 1,
      clearanceSale: clearanceSale,
    );

    expect(product.id, 42);
    expect(product.productNumber, 'P42');
    expect(product.addedBy, 'admin');
    expect(product.userId, 9);
    expect(product.name, 'Product');
    expect(product.slug, 'product');
    expect(product.productType, 'physical');
    expect(product.categoryIds!.single.id, 'c1');
    expect(product.categoryIds!.single.position, 1);
    expect(product.brandId, 2);
    expect(product.unit, 'pc');
    expect(product.minQty, 1);
    expect(product.refundable, 1);
    expect(product.digitalProductType, 'ready_after_sell');
    expect(product.digitalFileReady, 'file');
    expect(product.images, ['i.png']);
    expect(product.imagesFullUrl!.single.path, 'https://example.test/i.png');
    expect(product.colorImage!.single.imageName, 'r.png');
    expect(product.colorImagesFullUrl!.single.color, 'blue');
    expect(product.colorImagesFullUrl!.single.imageName!.path,
        'https://example.test/b.png');
    expect(product.thumbnail, 't.png');
    expect(product.thumbnailFullUrl!.path, 'https://example.test/t.png');
    expect(product.featured, 1);
    expect(product.videoProvider, 'youtube');
    expect(product.videoUrl, 'https://example.test/video');
    expect(product.colors!.single.name, 'Red');
    expect(product.variantProduct, 1);
    expect(product.attributes, [1, 2]);
    expect(product.choiceOptions!.single.title, 'Size');
    expect(product.variation!.single.sku, 'sku-1');
    expect(product.published, 1);
    expect(product.unitPrice, 100.5);
    expect(product.purchasePrice, 80.25);
    expect(product.tax, 14);
    expect(product.taxModel, 'exclude');
    expect(product.taxType, 'percent');
    expect(product.discount, 5);
    expect(product.discountType, 'flat');
    expect(product.currentStock, 20);
    expect(product.minimumOrderQty, 2);
    expect(product.details, 'details');
    expect(product.freeShipping, 1);
    expect(product.createdAt, 'created');
    expect(product.updatedAt, 'updated');
    expect(product.status, 1);
    expect(product.featuredStatus, 1);
    expect(product.metaTitle, 'meta title');
    expect(product.metaDescription, 'meta description');
    expect(product.metaImage, 'meta.png');
    expect(product.requestStatus, 1);
    expect(product.deniedNote, 'denied');
    expect(product.shippingCost, 15.5);
    expect(product.multiplyQty, 1);
    expect(product.code, 'SKU');
    expect(product.reviewsCount, 2);
    expect(product.averageReview, '4.5');
    expect(product.reviews!.single.comment, 'comment');
    expect(product.reviews!.single.customer!.fName, 'First');
    expect(product.reviews!.single.attachmentFullUrl!.single.key, 'k');
    expect(product.seller!.fName, 'Seller');
    expect(product.digitalProductFileTypes, ['pdf']);
    expect(product.digitalProductExtensions, {
      'pdf': ['pdf'],
    });
    expect(product.digitalVariation!.single.variantKey, 'key');
    expect(product.productImagesNull, isFalse);
    expect(product.previewFileFullUrl!.path, 'https://example.test/p.png');
    expect(product.authors, ['Author']);
    expect(product.publishingHouse, ['House']);
    expect(product.restockRequestedList, ['variant']);
    expect(product.isRestockRequested, 1);
    expect(product.clearanceSale!.id, 8);
    expect(product.isMedicalDevice, isFalse);
    expect(product.wishList, isNull);
  });

  test('constructor with no arguments leaves optional fields unset', () {
    final product = ProductDetailsModel();

    expect(product.id, isNull);
    expect(product.productNumber, isNull);
    expect(product.name, isNull);
    expect(product.imagesFullUrl, isNull);
    expect(product.thumbnailFullUrl, isNull);
    expect(product.unitPrice, isNull);
    expect(product.shippingCost, isNull);
    expect(product.restockRequestedList, isNull);
    expect(product.clearanceSale, isNull);
    expect(product.isMedicalDevice, isFalse);
    expect(product.wishList, isNull);
  });
}
