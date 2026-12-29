import '../models/blog_post.dart';
import '../models/customer.dart';
import '../models/landing.dart';
import '../models/loyalty.dart';
import '../models/notification.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/store_config.dart';
import '../models/user.dart';

/// Offline seed data for presentation demo (no API).
/// All images point to the bundled logo so the demo works airplane-mode.
/// [DemoImage] renders these as nice placeholders.
const String kDemoAssetImage = 'assets/images/logo.png';

final User demoUser = User(
  id: 1,
  username: 'demo',
  email: 'demo@roombedivar.local',
  displayName: 'کاربر نمایشی',
  roles: ['customer'],
);

const Customer demoCustomer = Customer(
  id: 1,
  username: 'demo',
  email: 'demo@roombedivar.local',
  firstName: 'کاربر',
  lastName: 'نمایشی',
  phone: '09120000000',
  nationalCode: '0012345678',
  birthDate: '1370/01/01',
);

const StoreInfo demoStore = StoreInfo(
  currencySymbol: 'تومان',
  numDecimals: 0,
  minOrderAmount: 0,
  maxQuantityPerItem: 5,
  orderingEnabled: true,
  name: 'روم به دیوار',
  url: '',
);

const AppConfig demoConfig = AppConfig(
  enableRegistration: true,
  orderNotesEnabled: true,
);

const LandingData demoLanding = LandingData(
  heroTitle: '',
  heroSubtitle: 'هرچیزی که روتون نمیشه بخرید!',
  heroImage: kDemoAssetImage,
  ctaText: 'مشاهده کاتالوگ',
  ctaUrl: '/catalog',
  showCategories: true,
  showFeatured: true,
  showBestsellers: true,
  showNewArrivals: false,
  onboardingEnabled: true,
  onboardingSlides: [
    OnboardingSlide(
      image: kDemoAssetImage,
      title: 'به روم به دیوار خوش آمدید',
      content: 'هرچیزی که روتون نمیشه بخرید — راحت، محرمانه و بدون قضاوت.',
    ),
    OnboardingSlide(
      image: kDemoAssetImage,
      title: 'تحویل کاملاً محرمانه',
      content: 'بسته‌بندی ساده و بدون لوگو؛ حریم خصوصی شما خط قرمز ماست.',
    ),
    OnboardingSlide(
      image: kDemoAssetImage,
      title: 'پرداخت امن در محل',
      content: 'پرداخت هنگام تحویل و پیگیری آسان از بخش سفارش‌ها. بزن بریم!',
    ),
  ],
  showSlider: true,
  sliderSlides: [
    HomeSlide(
      image: kDemoAssetImage,
      linkType: 'url',
      linkUrl: '/catalog',
      url: '/catalog',
    ),
    HomeSlide(
      image: kDemoAssetImage,
      linkType: 'url',
      linkUrl: '/search',
      url: '/search',
    ),
    HomeSlide(image: kDemoAssetImage),
  ],
  homeSections: [
    HomeSection(
      title: 'مراقبت شخصی',
      categoryIds: [1],
      categoryNames: ['مراقبت شخصی'],
      cardHeight: 200,
      products: [
        {
          'id': 101,
          'name': 'کرم مرطوب‌کننده آلوئه‌ورا',
          'image': kDemoAssetImage,
          'price': '۱۸۹٬۰۰۰',
          'regular_price': '۲۴۹٬۰۰۰',
          'on_sale': true,
          'rating': 4.5,
          'rating_count': 132,
          'short_description': 'مرطوب‌کننده روزانه — نسخه نمایشی',
          'colors': ['#C30960', '#F5F5F5', '#202333'],
        },
        {
          'id': 105,
          'name': 'ست بهداشتی سفر',
          'image': kDemoAssetImage,
          'price': '۳۲۰٬۰۰۰',
          'regular_price': '۳۲۰٬۰۰۰',
        },
        {
          'id': 112,
          'name': 'ژل شستشوی صورت',
          'image': kDemoAssetImage,
          'price': '۱۳۵٬۰۰۰',
          'regular_price': '۱۳۵٬۰۰۰',
        },
      ],
    ),
    HomeSection(
      type: 'banner',
      image: kDemoAssetImage,
      linkType: 'page',
      page: '/catalog',
      url: '/catalog',
    ),
    HomeSection(
      title: 'آرایشی و عطر',
      categoryIds: [2, 3],
      categoryNames: ['آرایشی', 'عطر و ادکلن'],
      cardHeight: 216,
      products: [
        {
          'id': 103,
          'name': 'رژ لب مات مخملی',
          'image': kDemoAssetImage,
          'price': '۲۲۰٬۰۰۰',
          'regular_price': '۲۹۰٬۰۰۰',
          'sale_price': '۲۲۰٬۰۰۰',
          'on_sale': true,
          'rating': 4.8,
          'rating_count': 210,
          'short_description': 'رژ لب مات مخملی — نسخه نمایشی',
          'colors': ['#E53935', '#EC407A', '#795548'],
        },
        {
          'id': 104,
          'name': 'ادکلن شب ماندگار',
          'image': kDemoAssetImage,
          'price': '۸۹۰٬۰۰۰',
          'regular_price': '۸۹۰٬۰۰۰',
        },
        {
          'id': 106,
          'name': 'عطر خنک روزانه',
          'image': kDemoAssetImage,
          'price': '۶۵۰٬۰۰۰',
          'regular_price': '۷۵۰٬۰۰۰',
          'sale_price': '۶۵۰٬۰۰۰',
          'on_sale': true,
        },
      ],
    ),
    HomeSection(
      type: 'categories',
      title: 'دسته‌بندی‌ها',
      categoryIds: [1, 2, 3, 4],
      categoryNames: ['مراقبت شخصی', 'آرایشی', 'عطر و ادکلن', 'تخفیف‌دارها'],
      layout: 'single',
      categories: [
        {'id': 1, 'name': 'مراقبت شخصی', 'slug': 'personal-care', 'count': 4, 'image': kDemoAssetImage},
        {'id': 2, 'name': 'آرایشی', 'slug': 'cosmetics', 'count': 3, 'image': kDemoAssetImage},
        {'id': 3, 'name': 'عطر و ادکلن', 'slug': 'perfume', 'count': 3, 'image': kDemoAssetImage},
        {'id': 4, 'name': 'تخفیف‌دارها', 'slug': 'sale', 'count': 2, 'image': kDemoAssetImage},
      ],
    ),
    HomeSection(
      type: 'categories',
      title: 'همه دسته‌ها',
      categoryIds: [1, 2, 3, 4],
      categoryNames: ['مراقبت شخصی', 'آرایشی', 'عطر و ادکلن', 'تخفیف‌دارها'],
      layout: 'multi',
      categories: [
        {'id': 1, 'name': 'مراقبت شخصی', 'slug': 'personal-care', 'count': 4, 'image': kDemoAssetImage},
        {'id': 2, 'name': 'آرایشی', 'slug': 'cosmetics', 'count': 3, 'image': kDemoAssetImage},
        {'id': 3, 'name': 'عطر و ادکلن', 'slug': 'perfume', 'count': 3, 'image': kDemoAssetImage},
        {'id': 4, 'name': 'تخفیف‌دارها', 'slug': 'sale', 'count': 2, 'image': kDemoAssetImage},
        {'id': 1, 'name': 'مراقبت شخصی', 'slug': 'personal-care', 'count': 4, 'image': kDemoAssetImage},
        {'id': 2, 'name': 'آرایشی', 'slug': 'cosmetics', 'count': 3, 'image': kDemoAssetImage},
      ],
    ),
  ],
);

const AppDiscount demoDiscount = AppDiscount(
  label: '۱۰٪ تخفیف اپلیکیشن (نمایشی)',
  amount: 50000,
);

final List<ProductCategory> demoCategories = const [
  ProductCategory(id: 1, name: 'مراقبت شخصی', slug: 'personal-care', count: 4, image: kDemoAssetImage),
  ProductCategory(id: 2, name: 'آرایشی', slug: 'cosmetics', count: 3, image: kDemoAssetImage),
  ProductCategory(id: 3, name: 'عطر و ادکلن', slug: 'perfume', count: 3, image: kDemoAssetImage),
  ProductCategory(id: 4, name: 'تخفیف‌دارها', slug: 'sale', count: 2, image: kDemoAssetImage),
];

final List<Product> demoProducts = [
  const Product(
    id: 101, name: 'کرم مرطوب‌کننده آلوئه‌ورا', slug: 'aloe-moisturizer',
    type: 'simple', price: '۱۸۹٬۰۰۰', regularPrice: '۲۴۹٬۰۰۰',
    onSale: true, rating: 4.5, ratingCount: 132,
    inStock: true, stockQuantity: 20, stockStatus: 'instock',
    gallery: [kDemoAssetImage], image: kDemoAssetImage,
    images: [kDemoAssetImage],
    description: 'کرم مرطوب‌کننده سبک با عصاره آلوئه‌ورا، مناسب استفاده روزانه. (داده نمایشی)',
    shortDescription: 'مرطوب‌کننده روزانه — نسخه نمایشی',
    categoryIds: [1], relatedIds: [102, 103],
    sku: 'ALOE-101', brand: 'آلوئه‌لند', subtitle: 'مناسب پوست خشک و حساس',
    intro: 'کرم مرطوب‌کننده آلوئه‌ورا با عصاره طبیعی آلوئه‌ورا، رطوبت پوست را حفظ کرده و خشکی آن را کاهش می‌دهد. (نمایشی)',
    usage: 'مقدار کمی از کرم را صبح و شب روی پوست تمیز صورت و گردن بمالید و به‌آرامی ماساژ دهید. (نمایشی)',
    services: [
      ProductService(
          title: 'نصب و راه‌اندازی رایگان',
          description: 'تکنسین در محل حاضر شده و محصول را راه‌اندازی می‌کند.'),
      ProductService(title: 'گارانتی ۱۸ ماهه', description: 'پوشش کامل قطعات و خدمات پس از فروش.'),
    ],
    vendorName: 'فروشگاه نمونه', vendorUrl: '#', salesCount: 132,
    shippingTime: '۳ روز کاری', clubPoints: 15,
    categoryNames: ['مراقبت شخصی'],
    ribbons: [
      {'title': 'فروش ویژه', 'color': '#E11D48', 'icon': ''},
    ],
    colors: ['#C30960', '#F5F5F5', '#202333'],
  ),
  const Product(
    id: 102, name: 'شامپو بدن لاکچری', slug: 'luxury-bodywash',
    type: 'simple', price: '۱۴۵٬۰۰۰', regularPrice: '۱۴۵٬۰۰۰',
    rating: 4.2, ratingCount: 87,
    inStock: true, stockQuantity: 35, stockStatus: 'instock',
    gallery: [kDemoAssetImage], image: kDemoAssetImage,
    images: [kDemoAssetImage],
    description: 'شامپو بدن با رایحه ملایم و ماندگار. (داده نمایشی)',
    shortDescription: 'شامپو بدن — نسخه نمایشی',
    categoryIds: [1], relatedIds: [101, 104],
  ),
  const Product(
    id: 103, name: 'رژ لب مات مخملی', slug: 'velvet-lipstick',
    type: 'simple', price: '۲۲۰٬۰۰۰', regularPrice: '۲۹۰٬۰۰۰', salePrice: '۲۲۰٬۰۰۰',
    onSale: true, rating: 4.8, ratingCount: 210,
    inStock: true, stockQuantity: 15, stockStatus: 'instock',
    gallery: [kDemoAssetImage], image: kDemoAssetImage,
    images: [kDemoAssetImage],
    description: 'رژ لب مات با پوشش مخملی و ماندگاری بالا. (داده نمایشی)',
    shortDescription: 'رژ لب مات — نسخه نمایشی',
    categoryIds: [2], relatedIds: [101, 105],
    sku: 'LIP-103', brand: 'مخملی', subtitle: 'ماندگاری ۱۲ ساعته',
    vendorName: 'فروشگاه آرایشی', vendorUrl: '#', salesCount: 210,
    shippingTime: '۲ روز کاری', clubPoints: 25,
    categoryNames: ['آرایشی'],
    ribbons: [
      {'title': 'پرفروش', 'color': '#C30960', 'icon': ''},
    ],
    colors: ['#E53935', '#EC407A', '#795548'],
  ),
  const Product(
    id: 104, name: 'ادکلن شب ماندگار', slug: 'night-perfume',
    type: 'simple', price: '۸۹۰٬۰۰۰', regularPrice: '۸۹۰٬۰۰۰',
    rating: 4.9, ratingCount: 64,
    inStock: true, stockQuantity: 8, stockStatus: 'instock',
    gallery: [kDemoAssetImage], image: kDemoAssetImage,
    images: [kDemoAssetImage],
    description: 'ادکلن گرم و ماندگار مناسب مهمانی شب. (داده نمایشی)',
    shortDescription: 'ادکلن شب — نسخه نمایشی',
    categoryIds: [3], relatedIds: [103, 106],
  ),
  const Product(
    id: 105, name: 'ست بهداشتی سفر', slug: 'travel-kit',
    type: 'simple', price: '۳۲۰٬۰۰۰', regularPrice: '۳۲۰٬۰۰۰',
    rating: 4.0, ratingCount: 41,
    inStock: true, stockQuantity: 25, stockStatus: 'instock',
    gallery: [kDemoAssetImage], image: kDemoAssetImage,
    images: [kDemoAssetImage],
    description: 'ست مسافرتی شامل شامپو، لوسیون و کیف. (داده نمایشی)',
    shortDescription: 'ست سفر — نسخه نمایشی',
    categoryIds: [1, 2], relatedIds: [101, 102],
  ),
  const Product(
    id: 106, name: 'عطر خنک روزانه', slug: 'fresh-daily',
    type: 'simple', price: '۶۵۰٬۰۰۰', regularPrice: '۷۵۰٬۰۰۰', salePrice: '۶۵۰٬۰۰۰',
    onSale: true, rating: 4.6, ratingCount: 98,
    inStock: true, stockQuantity: 12, stockStatus: 'instock',
    gallery: [kDemoAssetImage], image: kDemoAssetImage,
    images: [kDemoAssetImage],
    description: 'عطر خنک مرکباتی مناسب استفاده روزانه. (داده نمایشی)',
    shortDescription: 'عطر روزانه — نسخه نمایشی',
    categoryIds: [3], relatedIds: [104, 102],
  ),
  const Product(
    id: 107, name: 'ماسک صورت خاک رس', slug: 'clay-mask',
    type: 'simple', price: '۱۷۵٬۰۰۰', regularPrice: '۱۷۵٬۰۰۰',
    rating: 3.9, ratingCount: 55,
    inStock: false, stockQuantity: 0, stockStatus: 'outofstock',
    gallery: [kDemoAssetImage], image: kDemoAssetImage,
    images: [kDemoAssetImage],
    description: 'ماسک پاکسازی عمیق پوست (ناموجود — برای نمایش حالت اتمام موجودی).',
    shortDescription: 'ماسک خاک رس — ناموجود',
    categoryIds: [1], relatedIds: [101, 105],
    sku: 'CLAY-107', brand: 'پاک‌کن', subtitle: 'پاکسازی عمیق منافذ',
    vendorName: 'فروشگاه نمونه', salesCount: 41,
    shippingTime: '۵ روز کاری', clubPoints: 5,
    categoryNames: ['مراقبت شخصی'],
    ribbons: [
      {'title': 'ناموجود', 'color': '#999', 'icon': 'fi fi-sr-x'},
    ],
  ),
  const Product(
    id: 108, name: 'لوسیون بدن وانیلی', slug: 'vanilla-lotion',
    type: 'simple', price: '۱۹۵٬۰۰۰', regularPrice: '۱۹۵٬۰۰۰',
    rating: 4.3, ratingCount: 73,
    inStock: true, stockQuantity: 30, stockStatus: 'instock',
    gallery: [kDemoAssetImage], image: kDemoAssetImage,
    images: [kDemoAssetImage],
    description: 'لوسیون بدن با رایحه وانیل. (داده نمایشی)',
    shortDescription: 'لوسیون وانیلی — نسخه نمایشی',
    categoryIds: [1], relatedIds: [102, 106],
  ),
  const Product(
    id: 109, name: 'خط چشم ضدآب', slug: 'waterproof-eyeliner',
    type: 'simple', price: '۱۱۰٬۰۰۰', regularPrice: '۱۴۰٬۰۰۰', salePrice: '۱۱۰٬۰۰۰',
    onSale: true, rating: 4.1, ratingCount: 88,
    inStock: true, stockQuantity: 40, stockStatus: 'instock',
    gallery: [kDemoAssetImage], image: kDemoAssetImage,
    images: [kDemoAssetImage],
    description: 'خط چشم ضدآب با نوک دقیق. (داده نمایشی)',
    shortDescription: 'خط چشم — نسخه نمایشی',
    categoryIds: [2], relatedIds: [103, 105],
  ),
  const Product(
    id: 110, name: 'اسپری بدن خنک', slug: 'cool-body-spray',
    type: 'simple', price: '۹۸٬۰۰۰', regularPrice: '۹۸٬۰۰۰',
    rating: 3.8, ratingCount: 29,
    inStock: true, stockQuantity: 50, stockStatus: 'instock',
    gallery: [kDemoAssetImage], image: kDemoAssetImage,
    images: [kDemoAssetImage],
    description: 'اسپری بدن خنک تابستانه. (داده نمایشی)',
    shortDescription: 'اسپری بدن — نسخه نمایشی',
    categoryIds: [3], relatedIds: [104, 106],
  ),
  const Product(
    id: 111, name: 'پک هدیه ویژه', slug: 'gift-pack',
    type: 'simple', price: '۴۹۰٬۰۰۰', regularPrice: '۵۹۰٬۰۰۰', salePrice: '۴۹۰٬۰۰۰',
    onSale: true, rating: 4.7, ratingCount: 150,
    inStock: true, stockQuantity: 10, stockStatus: 'instock',
    gallery: [kDemoAssetImage], image: kDemoAssetImage,
    images: [kDemoAssetImage],
    description: 'پک هدیه شامل سه محصول پرفروش با جعبه کادویی. (داده نمایشی)',
    shortDescription: 'پک هدیه — نسخه نمایشی',
    categoryIds: [2, 3], relatedIds: [103, 104],
  ),
  const Product(
    id: 112, name: 'ژل شستشوی صورت', slug: 'face-wash',
    type: 'simple', price: '۱۳۵٬۰۰۰', regularPrice: '۱۳۵٬۰۰۰',
    rating: 4.4, ratingCount: 66,
    inStock: true, stockQuantity: 22, stockStatus: 'instock',
    gallery: [kDemoAssetImage], image: kDemoAssetImage,
    images: [kDemoAssetImage],
    description: 'ژل شستشوی ملایم مناسب پوست حساس. (داده نمایشی)',
    shortDescription: 'ژل شستشو — نسخه نمایشی',
    categoryIds: [1], relatedIds: [101, 108],
  ),
  const Product(
    id: 999, name: 'کرم ضدآفتاب رنگی', slug: 'tinted-sunscreen',
    type: 'variable', price: '۲۵۰٬۰۰۰', regularPrice: '۲۵۰٬۰۰۰',
    rating: 4.6, ratingCount: 41,
    inStock: true, stockQuantity: 6, stockStatus: 'instock',
    gallery: [kDemoAssetImage], image: kDemoAssetImage,
    images: [kDemoAssetImage],
    description: 'ضدآفتاب رنگی با پوشش طبیعی و SPF پنجاه. (داده نمایشی)',
    shortDescription: 'ضدآفتاب رنگی — نسخه نمایشی',
    categoryIds: [1], relatedIds: [101],
    sku: 'SUN-999',
    categoryNames: ['مراقبت شخصی'],
    colors: ['#D32F2F', '#1976D2'],
    attributes: {
      'attribute_pa_color': {
        'name': 'رنگ',
        'options': ['red', 'blue'],
        'visible': true,
        'variation': true,
      },
      'attribute_pa_size': {
        'name': 'حجم',
        'options': ['30ml', '50ml'],
        'visible': true,
        'variation': true,
      },
    },
    variations: [
      {
        'id': 9001,
        'price': '۲۵۰٬۰۰۰',
        'regular_price': '۲۵۰٬۰۰۰',
        'sale_price': '',
        'stock_status': 'instock',
        'stock_quantity': 5,
        'attributes': {'attribute_pa_color': 'red', 'attribute_pa_size': '30ml'},
        'image': '',
        'gallery': <String>[],
      },
      {
        'id': 9002,
        'price': '۳۵۰٬۰۰۰',
        'regular_price': '۳۵۰٬۰۰۰',
        'sale_price': '',
        'stock_status': 'instock',
        'stock_quantity': 1,
        'attributes': {'attribute_pa_color': 'blue', 'attribute_pa_size': '50ml'},
        'image': '',
        'gallery': <String>[],
      },
      {
        'id': 9003,
        'price': '۲۹۰٬۰۰۰',
        'regular_price': '۳۹۰٬۰۰۰',
        'sale_price': '۲۹۰٬۰۰۰',
        'stock_status': 'outofstock',
        'stock_quantity': 0,
        'attributes': {'attribute_pa_color': 'red', 'attribute_pa_size': '50ml'},
        'image': '',
        'gallery': <String>[],
      },
    ],
  ),
];

final List<ProductReview> demoReviews = [
  const ProductReview(id: 1, productId: 101, reviewer: 'سارا', rating: 5, review: 'بافت سبکی داره و زود جذب میشه. راضی‌ام. (نمایشی)', date: '۱۴۰۳/۰۸/۰۱'),
  const ProductReview(id: 2, productId: 101, reviewer: 'نگار', rating: 4, review: 'بوش ملایمه، برای پوست خشک خوبه. (نمایشی)', date: '۱۴۰۳/۰۷/۲۰'),
  const ProductReview(id: 3, productId: 103, reviewer: 'مریم', rating: 5, review: 'رنگش عالیه و موندگاریش بالاست. (نمایشی)', date: '۱۴۰۳/۰۸/۰۵'),
  const ProductReview(id: 4, productId: 104, reviewer: 'علی', rating: 5, review: 'پخش بوی فوق‌العاده برای مهمونی. (نمایشی)', date: '۱۴۰۳/۰۷/۱۵'),
];

final List<PaymentGateway> demoGateways = const [
  PaymentGateway(
      id: 'cod',
      title: 'پرداخت در محل (نمایشی)',
      description: 'هزینه سفارش را هنگام تحویل کالا به پیک پرداخت می‌کنید.',
      enabled: true),
  PaymentGateway(
      id: 'bacs',
      title: 'کارت به کارت (نمایشی)',
      description: 'پس از ثبت سفارش، مبلغ را کارت به کارت واریز می‌کنید.',
      enabled: true),
];

final List<ShippingRate> demoShippingRates = const [
  ShippingRate(id: 'flat_rate', label: 'پست پیشتاز (نمایشی)', cost: 45000),
  ShippingRate(id: 'free_shipping', label: 'ارسال عادی (نمایشی)', cost: 0),
];

final Map<String, String> demoOrderStatuses = const {
  'pending': 'در انتظار پرداخت',
  'processing': 'در حال پردازش',
  'completed': 'تکمیل شده',
  'cancelled': 'لغو شده',
};

final List<OrderSummary> demoOrders = [
  const OrderSummary(id: 9001, number: '9001', status: 'completed', total: 520000, date: '۱۴۰۳/۰۸/۰۱', itemCount: 2),
  const OrderSummary(id: 9002, number: '9002', status: 'processing', total: 890000, date: '۱۴۰۳/۰۸/۰۵', itemCount: 1),
  const OrderSummary(id: 9003, number: '9003', status: 'pending', total: 334000, date: '۱۴۰۳/۰۸/۰۸', itemCount: 3),
  const OrderSummary(id: 9004, number: '9004', status: 'cancelled', total: 210000, date: '۱۴۰۳/۰۸/۱۰', itemCount: 1),
  const OrderSummary(id: 9005, number: '9005', status: 'refunded', total: 465000, date: '۱۴۰۳/۰۸/۱۲', itemCount: 2),
];

final List<BlogPost> demoBlogPosts = const [
  BlogPost(
    id: 201,
    title: 'روتین مراقبت پوستی در فصل جدید',
    slug: 'new-season-care-routine',
    excerpt: 'مراحل ساده مراقبت روزانه برای پوستی شاداب و مرطوب در فصل جدید.',
    content:
        'برای داشتن پوستی شاداب، روز را با یک شوینده ملایم شروع کنید، بعد مرطوب‌کننده بزنید و در طول روز حتماً ضدآفتاب استفاده کنید. شب‌ها هم پوست را از آلودگی و آرایش پاک کنید تا نفس بکشد. (متن نمایشی)',
    date: '۱۴۰۳/۰۸/۱۲',
    image: kDemoAssetImage,
    author: 'تیم روم به دیوار',
    categories: ['مجله'],
  ),
  BlogPost(
    id: 202,
    title: 'چطور مرطوب‌کننده مناسب نوع پوست‌مان را انتخاب کنیم؟',
    slug: 'choose-moisturizer',
    excerpt: 'پوست خشک، چرب یا حساس دارید؟ مواد مؤثره را با نوع پوست‌تان هماهنگ کنید.',
    content:
        'برای پوست خشک سراغ ترکیبات آبرسان مثل هیالورونیک اسید بروید و برای پوست چرب بافت‌های ژلی سبک را انتخاب کنید. پوست‌های حساس هم به محصولات بدون عطر واکنش بهتری نشان می‌دهند. (متن نمایشی)',
    date: '۱۴۰۳/۰۸/۰۵',
    image: kDemoAssetImage,
    author: 'تیم روم به دیوار',
    categories: ['مجله'],
  ),
  BlogPost(
    id: 203,
    title: 'خبر فروشگاه: ارسال سریع‌تر سفارش‌ها در این ماه',
    slug: 'faster-delivery-news',
    excerpt: 'سفارش‌های این ماه در روزهای کاری حداکثر ظرف ۲۴ ساعت ارسال می‌شوند.',
    content:
        'با تقویت تیم بسته‌بندی، بیشتر سفارش‌ها در اولین روز کاری آماده و ارسال می‌شوند. زمان دقیق آماده‌سازی هر محصول روی صفحه آن نوشته شده است. (متن نمایشی)',
    date: '۱۴۰۳/۰۷/۲۸',
    image: kDemoAssetImage,
    author: 'تیم روم به دیوار',
    categories: ['خبرها'],
  ),
];

final List<AppNotification> demoNotifications = [
  const AppNotification(
    id: 1,
    title: 'تخفیف ویژه اپلیکیشن',
    body: '۱۰٪ تخفیف روی سفارش بالای ۵۰۰ هزار تومان، فقط امروز. (نمایشی)',
    date: 'امروز',
    type: 'promo',
    link: '/search?on_sale=1',
  ),
  const AppNotification(
    id: 2,
    title: 'سفارش 9002 در حال پردازش است',
    body: 'سفارش شما آماده‌سازی شده و به‌زودی ارسال می‌شود. (نمایشی)',
    date: 'امروز',
    type: 'order',
    link: '/orders/9002',
  ),
  const AppNotification(
    id: 3,
    title: 'خوش آمدید',
    body: 'به فروشگاه روم به دیوار خوش آمدید. خریدی محرمانه و امن داشته باشید. (نمایشی)',
    date: 'دیروز',
    isRead: true,
    type: 'info',
  ),
];

const OrderDetail demoOrderDetail = OrderDetail(
  id: 9001,
  number: '9001',
  status: 'completed',
  total: 520000,
  date: '۱۴۰۳/۰۸/۰۱',
  paymentMethod: 'پرداخت در محل (نمایشی)',
  items: [
    OrderItem(
        name: 'کرم مرطوب‌کننده آلوئه‌ورا',
        quantity: 2,
        total: 378000,
        productId: 101,
        image: 'https://picsum.photos/seed/demo101/200/200'),
    OrderItem(
        name: 'شامپو بدن لاکچری',
        quantity: 1,
        total: 145000,
        productId: 102,
        image: 'https://picsum.photos/seed/demo102/200/200'),
  ],
  appDiscountApplied: true,
  subtotal: 523000,
  shippingTotal: 45000,
  discountTotal: 48000,
  transactionId: 'TRX-9001-DEMO',
  datePaid: '۱۴۰۳/۰۸/۰۱',
  dateCompleted: '۱۴۰۳/۰۸/۰۳',
  shipping: OrderAddress(
    firstName: 'کاربر',
    lastName: 'نمایشی',
    phone: '09120000000',
    email: 'demo@roombedivar.local',
    address1: 'خیابان ولیعصر، پلاک ۱۲، واحد ۳ (نمایشی)',
    city: 'تهران',
    state: 'تهران',
    postcode: '1234567890',
    country: 'IR',
  ),
  billing: OrderAddress(
    firstName: 'کاربر',
    lastName: 'نمایشی',
    phone: '09120000000',
    email: 'demo@roombedivar.local',
    address1: 'خیابان ولیعصر، پلاک ۱۲، واحد ۳ (نمایشی)',
    city: 'تهران',
    state: 'تهران',
    postcode: '1234567890',
    country: 'IR',
  ),
  shipment: OrderShipment(
    status: 'delivered',
    trackingNumber: 'SHIP-9001-DEMO',
    carrier: 'پست پیشتاز (نمایشی)',
    method: 'پست پیشتاز (نمایشی)',
    deliveryMethod: 'courier_no_logo',
    shippedAt: '۱۴۰۳/۰۸/۰۲',
    estimatedDelivery: '۱۴۰۳/۰۸/۰۳',
  ),
  transactions: [
    OrderTransaction(
        type: 'created',
        date: '۱۴۰۳/۰۸/۰۱',
        amount: 520000,
        status: 'completed',
        method: 'پرداخت در محل (نمایشی)'),
    OrderTransaction(
        type: 'paid',
        date: '۱۴۰۳/۰۸/۰۱',
        amount: 520000,
        status: 'completed',
        method: 'پرداخت در محل (نمایشی)',
        reference: 'TRX-9001-DEMO'),
    OrderTransaction(
        type: 'completed',
        date: '۱۴۰۳/۰۸/۰۳',
        amount: 520000,
        status: 'completed',
        method: 'پرداخت در محل (نمایشی)'),
  ],
);

// Customer club seed (mirrors the plugin GET /loyalty defaults).
const List<LoyaltyMission> demoLoyaltyMissions = [
  LoyaltyMission(
    id: 'welcome',
    title: 'خوش‌آمدگویی به باشگاه',
    description: 'به باشگاه مشتریان روم به دیوار خوش آمدید',
    points: 50,
    progress: 1,
    target: 1,
    status: MissionStatus.claimed,
    icon: 'gift',
  ),
  LoyaltyMission(
    id: 'profile-complete',
    title: 'تکمیل پروفایل',
    description: 'اطلاعات حساب کاربری و آدرس خود را کامل کنید',
    points: 30,
    progress: 1,
    target: 1,
    status: MissionStatus.claimable,
    link: '/profile/info',
    icon: 'profile',
  ),
  LoyaltyMission(
    id: 'first-order',
    title: 'اولین خرید',
    description: 'اولین سفارش خود را ثبت کنید',
    points: 100,
    progress: 1,
    target: 1,
    status: MissionStatus.claimable,
    link: '/catalog',
    icon: 'order',
  ),
  LoyaltyMission(
    id: 'loyal-customer',
    title: 'مشتری وفادار',
    description: '۳ سفارش تکمیل‌شده داشته باشید',
    points: 200,
    progress: 1,
    target: 3,
    status: MissionStatus.inProgress,
    link: '/catalog',
    icon: 'order',
  ),
  LoyaltyMission(
    id: 'reviewer',
    title: 'منتقد فروشگاه',
    description: 'برای ۲ محصول دیدگاه ثبت کنید',
    points: 40,
    progress: 0,
    target: 2,
    status: MissionStatus.inProgress,
    link: '/catalog',
    icon: 'review',
  ),
];

const List<LoyaltyReward> demoLoyaltyRewards = [
  LoyaltyReward(
    id: 'off-fixed-50k',
    title: '۵۰ هزار تومان تخفیف خرید بعدی',
    description: 'قابل استفاده روی همه سفارش‌ها',
    pointsCost: 250,
    discountType: 'fixed_cart',
    amount: 50000,
    expiresDays: 30,
    icon: 'discount',
  ),
  LoyaltyReward(
    id: 'off-10',
    title: '۱۰٪ تخفیف خرید بعدی',
    description: 'بدون سقف تخفیف',
    pointsCost: 400,
    discountType: 'percent',
    amount: 10,
    expiresDays: 30,
    icon: 'percent',
  ),
  LoyaltyReward(
    id: 'free-shipping',
    title: 'ارسال رایگان یک سفارش',
    description: 'هزینه ارسال سفارش بعدی رایگان می‌شود',
    pointsCost: 800,
    discountType: 'free_shipping',
    freeShipping: true,
    expiresDays: 30,
    icon: 'shipping',
  ),
];

const List<LoyaltyCode> demoLoyaltyCodes = [
  LoyaltyCode(
    id: 2,
    code: 'RBD-CLUB50-DEMO2',
    title: '۵۰ هزار تومان تخفیف خرید بعدی',
    rewardId: 'off-fixed-50k',
    status: LoyaltyCodeStatus.used,
    claimedAt: '۱۴۰۳/۰۸/۰۲',
    expiresAt: '۱۴۰۳/۰۹/۰۱',
    amount: 50000,
    discountType: 'fixed_cart',
  ),
  LoyaltyCode(
    id: 1,
    code: 'RBD-FREESHIP-DEMO1',
    title: 'ارسال رایگان یک سفارش',
    rewardId: 'free-shipping',
    status: LoyaltyCodeStatus.active,
    claimedAt: '۱۴۰۳/۰۸/۰۱',
    expiresAt: '۱۴۰۳/۰۹/۱۵',
    discountType: 'free_shipping',
    freeShipping: true,
  ),
];

const List<PointsHistoryEntry> demoPointsHistory = [
  PointsHistoryEntry(
    id: 4,
    type: 'order',
    title: 'امتیاز خرید سفارش ۹۰۰۱',
    points: 240,
    balanceAfter: 340,
    date: '۱۴۰۳/۰۸/۰۳',
    reference: '9001',
  ),
  PointsHistoryEntry(
    id: 3,
    type: 'order',
    title: 'امتیاز خرید سفارش ۹۰۰۰',
    points: 100,
    balanceAfter: 100,
    date: '۱۴۰۳/۰۸/۰۱',
    reference: '9000',
  ),
  PointsHistoryEntry(
    id: 2,
    type: 'redeem',
    title: 'ارسال رایگان یک سفارش',
    points: -680,
    balanceAfter: 0,
    date: '۱۴۰۳/۰۸/۰۱',
    reference: 'free-shipping',
  ),
  PointsHistoryEntry(
    id: 1,
    type: 'mission',
    title: 'خوش‌آمدگویی به باشگاه',
    points: 680,
    balanceAfter: 680,
    date: '۱۴۰۳/۰۸/۰۱',
    reference: 'welcome',
  ),
];
