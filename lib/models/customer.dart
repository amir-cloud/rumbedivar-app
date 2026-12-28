/// Customer DTO per plugin GET /customer, PUT /customer (Step 6).
double _custDouble(dynamic v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? fallback;
  return fallback;
}

class Customer {
  final int id;
  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final String phone;
  final String nationalCode;
  final String birthDate;
  final Map<String, dynamic> billing;
  final Map<String, dynamic> shipping;

  const Customer({
    this.id = 0,
    this.username = '',
    this.email = '',
    this.firstName = '',
    this.lastName = '',
    this.phone = '',
    this.nationalCode = '',
    this.birthDate = '',
    this.billing = const {},
    this.shipping = const {},
  });

  factory Customer.fromJson(Map<String, dynamic> j) {
    final data = j['data'] is Map<String, dynamic>
        ? j['data'] as Map<String, dynamic>
        : j;
    final c = data['customer'] is Map<String, dynamic>
        ? data['customer'] as Map<String, dynamic>
        : data;
    Map<String, dynamic> mapOf(dynamic v) =>
        v is Map ? Map<String, dynamic>.from(v) : const {};
    return Customer(
      id: ((c['id']) as num?)?.toInt() ?? 0,
      username: (c['username'] ?? '').toString(),
      email: (c['email'] ?? '').toString(),
      firstName:
          (c['first_name'] ?? c['firstName'] ?? '').toString(),
      lastName: (c['last_name'] ?? c['lastName'] ?? '').toString(),
      phone: (c['phone'] ??
              (c['billing'] is Map
                  ? (c['billing'] as Map)['phone']
                  : null) ??
              c['billing_phone'] ??
              '')
          .toString(),
      nationalCode: (c['national_code'] ??
              c['nationalCode'] ??
              c['billing_national_code'] ??
              '')
          .toString(),
      birthDate: (c['date_of_birth'] ??
              c['birth_date'] ??
              c['birthDate'] ??
              '')
          .toString(),
      billing: mapOf(c['billing']),
      shipping: mapOf(c['shipping']),
    );
  }

  Map<String, dynamic> toUpdate() => {
        if (firstName.isNotEmpty) 'first_name': firstName,
        if (lastName.isNotEmpty) 'last_name': lastName,
        if (email.isNotEmpty) 'email': email,
        if (phone.isNotEmpty) 'phone': phone,
        if (nationalCode.isNotEmpty) 'national_code': nationalCode,
        if (birthDate.isNotEmpty) 'date_of_birth': birthDate,
        if (billing.isNotEmpty) 'billing': billing,
        if (shipping.isNotEmpty) 'shipping': shipping,
      };
}

/// Order list/detail DTOs per GET /orders, GET /orders/{id} (Step 6).
/// Server scopes rows to the JWT user — user A never sees user B orders.
class OrderSummary {
  final int id;
  final String number;
  final String status;
  final double total;
  final String date;
  final int itemCount;

  const OrderSummary({
    required this.id,
    this.number = '',
    this.status = '',
    this.total = 0,
    this.date = '',
    this.itemCount = 0,
  });

  factory OrderSummary.fromJson(Map<String, dynamic> j) {
    int items = 0;
    final li = j['line_items'] ?? j['items'];
    if (li is List) items = li.length;
    return OrderSummary(
      id: ((j['id']) as num?)?.toInt() ?? 0,
      number: (j['number'] ?? j['id'] ?? '').toString(),
      status: (j['status'] ?? '').toString(),
      total: _custDouble(j['total']),
      date: (j['date_created'] ?? j['date'] ?? '').toString(),
      itemCount: items,
    );
  }
}

/// Tabs of the «سفارش‌های من» list page, in display order.
enum OrderStatusTab { current, delivered, cancelled, returned }

/// Maps a WooCommerce order status to its list tab.
/// `wc-` prefixes (as sent by GET /orders/statuses keys) are stripped.
/// Unknown/custom statuses (pending, processing, on-hold, failed,
/// shipped…) fall back to [OrderStatusTab.current] so no order vanishes.
OrderStatusTab orderStatusTabFor(String status) {
  var s = status.trim().toLowerCase();
  if (s.startsWith('wc-')) s = s.substring(3);
  switch (s) {
    case 'completed':
    case 'delivered':
    case 'fulfilled':
      return OrderStatusTab.delivered;
    case 'cancelled':
    case 'canceled':
    case 'trash':
      return OrderStatusTab.cancelled;
    case 'refunded':
    case 'partially-refunded':
    case 'partially_refunded':
    case 'returned':
      return OrderStatusTab.returned;
    default:
      return OrderStatusTab.current;
  }
}

class OrderItem {
  final String name;
  final int quantity;
  final double total;

  /// WooCommerce product id of this line (0 when the server omits it).
  /// Used by the order-detail "ثبت نظر" action — reviews are per product.
  final int productId;

  /// Product thumbnail URL ('' when the server omits it → placeholder).
  final String image;
  const OrderItem({
    this.name = '',
    this.quantity = 0,
    this.total = 0,
    this.productId = 0,
    this.image = '',
  });

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        name: (j['name'] ?? '').toString(),
        quantity: ((j['quantity']) as num?)?.toInt() ?? 0,
        total: _custDouble(j['total']),
        productId: ((j['product_id'] ?? j['productId']) as num?)?.toInt() ?? 0,
        image: (j['image'] ?? j['image_url'] ?? j['thumbnail'] ?? '')
            .toString(),
      );
}

/// Shipping/billing address of an order (WC `get_address()` shape).
class OrderAddress {
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String address1;
  final String address2;
  final String city;
  final String state;
  final String postcode;
  final String country;

  const OrderAddress({
    this.firstName = '',
    this.lastName = '',
    this.email = '',
    this.phone = '',
    this.address1 = '',
    this.address2 = '',
    this.city = '',
    this.state = '',
    this.postcode = '',
    this.country = '',
  });

  factory OrderAddress.fromJson(dynamic j) {
    if (j is! Map) return const OrderAddress();
    final m = Map<String, dynamic>.from(j);
    String s(String a, [String b = '']) =>
        (m[a] ?? (b.isNotEmpty ? m[b] : null) ?? '').toString().trim();
    return OrderAddress(
      firstName: s('first_name', 'firstName'),
      lastName: s('last_name', 'lastName'),
      email: s('email'),
      phone: s('phone'),
      address1: s('address_1', 'address'),
      address2: s('address_2'),
      city: s('city'),
      state: s('state'),
      postcode: s('postcode', 'zip'),
      country: s('country'),
    );
  }

  String get fullName =>
      [firstName, lastName].where((e) => e.isNotEmpty).join(' ').trim();

  /// One-line address: «address_1, address_2, city, state, postcode, country».
  String get formatted => [
        address1,
        address2,
        city,
        state,
        postcode,
        country,
      ].where((e) => e.isNotEmpty).join('، ');

  bool get isEmpty =>
      fullName.isEmpty &&
      email.isEmpty &&
      phone.isEmpty &&
      formatted.isEmpty;

  bool sameAs(OrderAddress other) =>
      fullName == other.fullName &&
      phone == other.phone &&
      formatted == other.formatted;
}

/// One entry of the order payment/transaction history.
/// `type`: created | paid | completed | refunded | payment | free text.
class OrderTransaction {
  final String type;
  final String date;
  final double amount;
  final String status;
  final String method;
  final String reference;
  final String note;

  const OrderTransaction({
    this.type = '',
    this.date = '',
    this.amount = 0,
    this.status = '',
    this.method = '',
    this.reference = '',
    this.note = '',
  });

  factory OrderTransaction.fromJson(Map<String, dynamic> j) =>
      OrderTransaction(
        type: (j['type'] ?? j['kind'] ?? j['event'] ?? '').toString(),
        date: (j['date'] ?? j['date_created'] ?? '').toString(),
        amount: _custDouble(j['amount'] ?? j['total']),
        status: (j['status'] ?? '').toString(),
        method: (j['method'] ??
                j['payment_method_title'] ??
                j['payment_method'] ??
                '')
            .toString(),
        reference: (j['reference'] ??
                j['transaction_id'] ??
                j['ref'] ??
                '')
            .toString(),
        note: (j['note'] ?? j['label'] ?? j['title'] ?? '').toString(),
      );
}

/// Shipment (مرسوله) of an order: fulfilment status + tracking info.
/// `status`: awaiting | preparing | shipped | delivered | returned |
/// cancelled. Server (plugin `format_shipment`) may send it explicitly;
/// when absent the app derives it from the order status/shipping metas.
class OrderShipment {
  final String status;
  final String trackingNumber;
  final String carrier;
  final String method;
  final String deliveryTime;
  final String deliveryMethod;
  final String shippedAt;
  final String estimatedDelivery;

  const OrderShipment({
    this.status = '',
    this.trackingNumber = '',
    this.carrier = '',
    this.method = '',
    this.deliveryTime = '',
    this.deliveryMethod = '',
    this.shippedAt = '',
    this.estimatedDelivery = '',
  });

  factory OrderShipment.fromJson(dynamic j) {
    if (j is! Map) return const OrderShipment();
    final m = Map<String, dynamic>.from(j);
    String s(String a, [String b = '']) =>
        (m[a] ?? (b.isNotEmpty ? m[b] : null) ?? '').toString().trim();
    return OrderShipment(
      status: s('status'),
      trackingNumber: s('tracking_number', 'trackingNumber'),
      carrier: s('carrier', 'provider'),
      method: s('method', 'shipping_method'),
      deliveryTime: s('delivery_time'),
      deliveryMethod: s('delivery_method'),
      shippedAt: s('shipped_at'),
      estimatedDelivery: s('estimated_delivery'),
    );
  }

  bool get isEmpty =>
      status.isEmpty &&
      trackingNumber.isEmpty &&
      carrier.isEmpty &&
      method.isEmpty &&
      deliveryTime.isEmpty &&
      deliveryMethod.isEmpty &&
      shippedAt.isEmpty &&
      estimatedDelivery.isEmpty;
}

/// Derives a shipment status from an order status when the server sends
/// no explicit shipment (mirrors the plugin's `format_shipment`).
String deriveShipmentStatus(String orderStatus) {
  var s = orderStatus.trim().toLowerCase();
  if (s.startsWith('wc-')) s = s.substring(3);
  switch (s) {
    case 'completed':
    case 'delivered':
      return 'delivered';
    case 'refunded':
    case 'returned':
      return 'returned';
    case 'cancelled':
    case 'canceled':
      return 'cancelled';
    case 'processing':
      return 'preparing';
    default:
      return 'awaiting';
  }
}

class OrderDetail {
  final int id;
  final String number;
  final String status;
  final double total;
  final String date;
  final String paymentMethod;
  final List<OrderItem> items;
  final bool appDiscountApplied;

  /// Amount breakdown + recipient/shipping/billing + payment history.
  /// All optional: older servers / mock payloads may omit them and the
  /// detail page only renders the sections that have data.
  final double subtotal;
  final double shippingTotal;
  final double discountTotal;
  final double totalTax;
  final String dateModified;
  final String transactionId;
  final String datePaid;
  final String dateCompleted;
  final String customerNote;
  final OrderAddress shipping;
  final OrderAddress billing;
  final List<OrderTransaction> transactions;
  final OrderShipment shipment;

  const OrderDetail({
    required this.id,
    this.number = '',
    this.status = '',
    this.total = 0,
    this.date = '',
    this.paymentMethod = '',
    this.items = const [],
    this.appDiscountApplied = false,
    this.subtotal = 0,
    this.shippingTotal = 0,
    this.discountTotal = 0,
    this.totalTax = 0,
    this.dateModified = '',
    this.transactionId = '',
    this.datePaid = '',
    this.dateCompleted = '',
    this.customerNote = '',
    this.shipping = const OrderAddress(),
    this.billing = const OrderAddress(),
    this.transactions = const [],
    this.shipment = const OrderShipment(),
  });

  factory OrderDetail.fromJson(Map<String, dynamic> j) {
    final data = j['data'] is Map<String, dynamic>
        ? j['data'] as Map<String, dynamic>
        : j;
    final o = data['order'] is Map<String, dynamic>
        ? data['order'] as Map<String, dynamic>
        : data;
    final li = o['line_items'] ?? o['items'];
    bool appFee = (data['app_discount'] ?? o['app_discount']) != null;
    final fees = o['fee_lines'] ?? o['fees'];
    if (fees is List) {
      for (final f in fees) {
        if (f is Map &&
            (f['name'] ?? '').toString().toLowerCase().contains('app discount')) {
          appFee = true;
          break;
        }
      }
    }
    final total = _custDouble(o['total']);
    final status = (o['status'] ?? '').toString();
    final dateCreated = (o['date_created'] ?? o['date'] ?? '').toString();
    final methodTitle =
        (o['payment_method_title'] ?? o['payment_method'] ?? '').toString();
    final transactionId = (o['transaction_id'] ?? '').toString();
    final datePaid = (o['date_paid'] ?? '').toString();
    final dateCompleted = (o['date_completed'] ?? '').toString();

    // Transaction history: server-sent when available; otherwise derived
    // from the fields every format_order has always sent, so older
    // servers still show a truthful history (created/paid/completed).
    final rawTx = o['transactions'] ?? o['payment_history'];
    var transactions = rawTx is List
        ? rawTx
            .whereType<Map<String, dynamic>>()
            .map(OrderTransaction.fromJson)
            .toList()
        : <OrderTransaction>[];
    if (transactions.isEmpty) {
      transactions = [
        OrderTransaction(
          type: 'created',
          date: dateCreated,
          amount: total,
          status: status,
          method: methodTitle,
        ),
        if (datePaid.isNotEmpty || transactionId.isNotEmpty)
          OrderTransaction(
            type: 'paid',
            date: datePaid.isNotEmpty ? datePaid : dateCreated,
            amount: total,
            status: status,
            method: methodTitle,
            reference: transactionId,
          ),
        if (dateCompleted.isNotEmpty)
          OrderTransaction(
            type: 'completed',
            date: dateCompleted,
            amount: total,
            status: status,
            method: methodTitle,
          ),
      ];
    }

    return OrderDetail(
      id: ((o['id']) as num?)?.toInt() ?? 0,
      number: (o['number'] ?? o['id'] ?? '').toString(),
      status: status,
      total: total,
      date: dateCreated,
      paymentMethod: methodTitle,
      items: li is List
          ? li
              .whereType<Map<String, dynamic>>()
              .map(OrderItem.fromJson)
              .toList()
          : const [],
      appDiscountApplied: appFee,
      subtotal: _custDouble(o['subtotal']),
      shippingTotal: _custDouble(o['shipping_total'] ?? o['shipping']),
      discountTotal: _custDouble(o['discount_total']),
      totalTax: _custDouble(o['total_tax']),
      dateModified: (o['date_modified'] ?? '').toString(),
      transactionId: transactionId,
      datePaid: datePaid,
      dateCompleted: dateCompleted,
      customerNote: (o['customer_note'] ?? '').toString(),
      shipping: OrderAddress.fromJson(o['shipping']),
      billing: OrderAddress.fromJson(o['billing']),
      transactions: transactions,
      shipment: _parseShipment(o, status),
    );
  }
}

/// Server `shipment` object when present; otherwise derived from the
/// order status + fields every format_order has always sent.
OrderShipment _parseShipment(Map<String, dynamic> o, String orderStatus) {
  final raw = o['shipment'];
  final parsed = OrderShipment.fromJson(raw);
  if (raw != null && !parsed.isEmpty) return parsed;

  final tracking = (o['tracking_number'] ?? '').toString().trim();
  var status = deriveShipmentStatus(orderStatus);
  if (tracking.isNotEmpty &&
      (status == 'awaiting' || status == 'preparing')) {
    status = 'shipped';
  }
  return OrderShipment(
    status: status,
    trackingNumber: tracking,
    carrier: (o['carrier'] ?? '').toString(),
    method: (o['shipping_method_selected'] ?? o['shipping_method'] ?? '')
        .toString(),
    deliveryTime: (o['delivery_time'] ?? '').toString(),
    deliveryMethod: (o['delivery_method'] ?? '').toString(),
    shippedAt: (o['shipped_at'] ?? '').toString(),
    estimatedDelivery: (o['estimated_delivery'] ?? '').toString(),
  );
}
