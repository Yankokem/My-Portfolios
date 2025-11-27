class ReceiptTemplate {
  // Header
  String cafeName;
  String tagline;

  // Print Options
  bool showDateTime;
  bool showOrderType;
  bool showOrderNumber;
  bool showPaymentMethod;
  bool showItemDetails;
  bool showChangeAmount;

  // Footer
  List<String> footerLines;

  // Paper
  String paperSize;

  ReceiptTemplate({
    this.cafeName = 'Drink Your Wine Cafe',
    this.tagline = 'Your Neighborhood Coffee Shop',
    this.showDateTime = true,
    this.showOrderType = true,
    this.showOrderNumber = true,
    this.showPaymentMethod = true,
    this.showItemDetails = true,
    this.showChangeAmount = true,
    this.footerLines = const [
      'Thank you for your purchase!',
      'Please come again'
    ],
    this.paperSize = '80mm',
  });

  // Convert to JSON for storage
  Map<String, dynamic> toJson() {
    return {
      'cafeName': cafeName,
      'tagline': tagline,
      'showDateTime': showDateTime,
      'showOrderType': showOrderType,
      'showOrderNumber': showOrderNumber,
      'showPaymentMethod': showPaymentMethod,
      'showItemDetails': showItemDetails,
      'showChangeAmount': showChangeAmount,
      'footerLines': footerLines,
      'paperSize': paperSize,
    };
  }

  // Create from JSON
  factory ReceiptTemplate.fromJson(Map<String, dynamic> json) {
    return ReceiptTemplate(
      cafeName: json['cafeName'] ?? 'Drink Your Wine Cafe',
      tagline: json['tagline'] ?? 'Your Neighborhood Coffee Shop',
      showDateTime: json['showDateTime'] ?? true,
      showOrderType: json['showOrderType'] ?? true,
      showOrderNumber: json['showOrderNumber'] ?? true,
      showPaymentMethod: json['showPaymentMethod'] ?? true,
      showItemDetails: json['showItemDetails'] ?? true,
      showChangeAmount: json['showChangeAmount'] ?? true,
      footerLines: List<String>.from(json['footerLines'] ??
          ['Thank you for your purchase!', 'Please come again']),
      paperSize: json['paperSize'] ?? '80mm',
    );
  }

  // Create a copy with modifications
  ReceiptTemplate copyWith({
    String? cafeName,
    String? tagline,
    bool? showDateTime,
    bool? showOrderType,
    bool? showOrderNumber,
    bool? showPaymentMethod,
    bool? showItemDetails,
    bool? showChangeAmount,
    List<String>? footerLines,
    String? paperSize,
  }) {
    return ReceiptTemplate(
      cafeName: cafeName ?? this.cafeName,
      tagline: tagline ?? this.tagline,
      showDateTime: showDateTime ?? this.showDateTime,
      showOrderType: showOrderType ?? this.showOrderType,
      showOrderNumber: showOrderNumber ?? this.showOrderNumber,
      showPaymentMethod: showPaymentMethod ?? this.showPaymentMethod,
      showItemDetails: showItemDetails ?? this.showItemDetails,
      showChangeAmount: showChangeAmount ?? this.showChangeAmount,
      footerLines: footerLines ?? this.footerLines,
      paperSize: paperSize ?? this.paperSize,
    );
  }
}
