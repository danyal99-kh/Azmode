/// یک ردیف از سفارش، دقیقاً همان اسنپ‌شاتی که بک‌اند لحظه‌ی ثبت سفارش
/// ذخیره کرده (نام و قیمت لحظه‌ی خرید، نه وضعیت فعلی محصول در فروشگاه).
class ProformaOrderItem {
  final int id;
  final int? productId;
  final String productName;
  final double unitPrice;
  final int quantity;
  final String? selectedColor;

  /// درصد تخفیف این ردیف — لحظه‌ی تایید فاکتور توسط ادمین تعیین می‌شود.
  /// ۰ یعنی بدون تخفیف.
  double discountPercent;

  ProformaOrderItem({
    required this.id,
    this.productId,
    required this.productName,
    required this.unitPrice,
    required this.quantity,
    this.selectedColor,
    this.discountPercent = 0,
  });

  /// قیمت واحد قبل از تخفیف × تعداد — همان قیمت اصلی ردیف.
  double get originalTotalPrice => unitPrice * quantity;

  /// قیمت واحد بعد از اعمال درصد تخفیف (با ۲ رقم اعشار، مثل بک‌اند).
  double get discountedUnitPrice {
    final value = unitPrice * (100 - discountPercent) / 100;
    return double.parse(value.toStringAsFixed(2));
  }

  /// مبلغ ردیف بعد از تخفیف — چیزی که در فاکتور حساب می‌شود.
  double get totalPrice => discountedUnitPrice * quantity;

  bool get hasDiscount => discountPercent > 0;

  factory ProformaOrderItem.fromJson(Map<String, dynamic> json) {
    return ProformaOrderItem(
      id: json['id'] as int? ?? 0,
      productId: json['product'] as int?,
      productName: json['product_name_snapshot']?.toString() ?? '',
      unitPrice:
          double.tryParse(json['unit_price_snapshot']?.toString() ?? '') ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      selectedColor: json['selected_color']?.toString(),
      discountPercent: (json['discount_percent'] as num?)?.toDouble() ?? 0,
    );
  }
}
