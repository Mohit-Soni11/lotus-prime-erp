class BookingAdvanceBillingModel {
  static const String defaultDocumentPrefix = 'BK';
  static const String bookingTypeOpen = 'OPEN';
  static const String bookingTypeLocked = 'LOCKED';
  static const String defaultTermsAndConditions = _defaultTerms;
  static const String defaultFooterMessage = _defaultFooter;

  static const List<String> bookingTypes = [
    bookingTypeOpen,
    bookingTypeLocked,
  ];

  final String documentPrefix;
  final String defaultBookingType;
  final int defaultDeliveryDays;
  final double minimumAdvancePercent;
  final double minimumAdvanceAmount;
  final bool allowZeroAdvance;
  final String defaultPrintFormat;
  final int printCopies;
  final bool includeCustomerAddress;
  final bool includeRateColumn;
  final bool printTermsAndConditions;
  final bool printFooterMessage;
  final String termsAndConditions;
  final String footerMessage;

  const BookingAdvanceBillingModel({
    this.documentPrefix = defaultDocumentPrefix,
    this.defaultBookingType = bookingTypeOpen,
    this.defaultDeliveryDays = 15,
    this.minimumAdvancePercent = 0.0,
    this.minimumAdvanceAmount = 0.0,
    this.allowZeroAdvance = true,
    this.defaultPrintFormat = 'a4',
    this.printCopies = 1,
    this.includeCustomerAddress = true,
    this.includeRateColumn = true,
    this.printTermsAndConditions = true,
    this.printFooterMessage = true,
    this.termsAndConditions = defaultTermsAndConditions,
    this.footerMessage = defaultFooterMessage,
  });

  factory BookingAdvanceBillingModel.defaults() {
    return const BookingAdvanceBillingModel();
  }

  BookingAdvanceBillingModel copyWith({
    String? documentPrefix,
    String? defaultBookingType,
    int? defaultDeliveryDays,
    double? minimumAdvancePercent,
    double? minimumAdvanceAmount,
    bool? allowZeroAdvance,
    String? defaultPrintFormat,
    int? printCopies,
    bool? includeCustomerAddress,
    bool? includeRateColumn,
    bool? printTermsAndConditions,
    bool? printFooterMessage,
    String? termsAndConditions,
    String? footerMessage,
  }) {
    return BookingAdvanceBillingModel(
      documentPrefix: documentPrefix ?? this.documentPrefix,
      defaultBookingType: defaultBookingType ?? this.defaultBookingType,
      defaultDeliveryDays: defaultDeliveryDays ?? this.defaultDeliveryDays,
      minimumAdvancePercent:
          minimumAdvancePercent ?? this.minimumAdvancePercent,
      minimumAdvanceAmount: minimumAdvanceAmount ?? this.minimumAdvanceAmount,
      allowZeroAdvance: allowZeroAdvance ?? this.allowZeroAdvance,
      defaultPrintFormat: defaultPrintFormat ?? this.defaultPrintFormat,
      printCopies: printCopies ?? this.printCopies,
      includeCustomerAddress:
          includeCustomerAddress ?? this.includeCustomerAddress,
      includeRateColumn: includeRateColumn ?? this.includeRateColumn,
      printTermsAndConditions:
          printTermsAndConditions ?? this.printTermsAndConditions,
      printFooterMessage: printFooterMessage ?? this.printFooterMessage,
      termsAndConditions: termsAndConditions ?? this.termsAndConditions,
      footerMessage: footerMessage ?? this.footerMessage,
    );
  }
}

const _defaultTerms =
    '01 Original receipt. Please keep your original advance receipt safe and bring it along at the time of delivery, cancellation or adjustment.\n'
    '02 Advance & rate lock. The advance will be adjusted against the final invoice. The advance receipt is not a final invoice. If the gold or silver rate is locked at the time of booking, the locked rate applies to the booked weight and purity until the validity date on the receipt. Otherwise, the rate on the billing date applies.\n'
    '03 Weight, charges & taxes. The weight mentioned at booking is approximate. The final invoice will be based on the actual weight and purity, and any extra weight will be charged at the billing-date rate. Making charges, wastage, hallmarking charges (where applicable), stones, other materials and taxes will be charged as agreed or as applicable at final billing.\n'
    '04 Payment & delivery. The balance must be paid in full before delivery. Please collect your jewellery within the agreed delivery period.\n'
    '05 Cancellation & refund. If you cancel within 24 hours of booking, the full advance recorded on the receipt will be refunded. After 24 hours, the making, customisation, non-recoverable stone and material, and hallmarking costs already incurred will be deducted. For rate-locked orders, any actual loss that cannot be recovered on metal bought for your order may also be deducted. If we are unable to fulfil the order, the full advance will be refunded. All refunds will be made within 1 to 2 days.\n'
    '06 Old gold & silver exchange. The exchange value is as per our Gold and Silver Policy. Once the old metal is accepted and its value is recorded on the receipt, the exchange is final. If the order is cancelled, the exchanged metal will not be returned; the recorded value will be refunded after applicable deductions. Later changes in the metal rate will not affect it.\n'
    '07 Customer declaration. I confirm that I have checked the design, size, approximate weight, purity, metal rate, advance amount, exchange value (where applicable), delivery date and all booking details, and I agree to all the terms. Statutory consumer rights remain unaffected.\n'
    '\n'
    '01 मूल रसीद। कृपया अपनी एडवांस की मूल रसीद संभालकर रखें। गहने लेते समय, बुकिंग कैंसिल करते समय या एडवांस एडजस्ट कराते समय इसे साथ लाएं।\n'
    '02 एडवांस और रेट लॉक। जमा की गई एडवांस राशि अंतिम बिल में एडजस्ट होगी। एडवांस रसीद अंतिम बिल नहीं है। बुकिंग के समय सोने या चांदी का भाव लॉक होने पर, रसीद पर लिखी वैधता की तारीख तक बुक किए गए वज़न और शुद्धता पर वही भाव लागू होगा। अन्यथा बिलिंग के दिन का भाव लागू होगा।\n'
    '03 वज़न, शुल्क और टैक्स। बुकिंग के समय बताया गया वज़न अनुमानित है। अंतिम बिल वास्तविक वज़न और शुद्धता के अनुसार बनेगा, और अतिरिक्त वज़न का मूल्य बिलिंग के दिन के भाव से लिया जाएगा। मेकिंग चार्ज, वेस्टेज, हॉलमार्किंग शुल्क (जहां लागू हो), पत्थर, अन्य सामग्री और टैक्स तय शर्तों या अंतिम बिलिंग के समय लागू नियमों के अनुसार लिए जाएंगे।\n'
    '04 भुगतान और डिलीवरी। गहने लेने से पहले बाकी का पूरा भुगतान करना होगा। कृपया तय समय के अंदर अपने गहने ले लें।\n'
    '05 कैंसिल और रिफंड। बुकिंग के 24 घंटे के अंदर कैंसिल करने पर रसीद में दर्ज पूरी एडवांस राशि वापस होगी। 24 घंटे के बाद, हो चुका मेकिंग चार्ज, कस्टमाइज़ेशन शुल्क, वापस न हो सकने वाले पत्थर और सामग्री का खर्च और हॉलमार्किंग शुल्क काटा जाएगा। रेट लॉक वाले ऑर्डर में, आपके ऑर्डर के लिए खरीदे गए सोने या चांदी पर हुआ वास्तविक नुकसान, जिसकी भरपाई नहीं हो सकती, वह भी काटा जा सकता है। यदि हम ऑर्डर पूरा नहीं कर पाते, तो पूरी एडवांस राशि वापस होगी। सभी रिफंड 1 से 2 दिन के अंदर किए जाएंगे।\n'
    '06 पुराने सोने और चांदी का एक्सचेंज। एक्सचेंज मूल्य हमारी सोने और चांदी की नीति के अनुसार तय होगा। पुराना सोना या चांदी स्वीकार होने और उसका मूल्य रसीद में दर्ज होने के बाद एक्सचेंज अंतिम माना जाएगा। ऑर्डर कैंसिल होने पर एक्सचेंज किया गया सोना या चांदी वापस नहीं होगा; रसीद में दर्ज मूल्य ही लागू कटौती के बाद वापस होगा। बाद में भाव बदलने से यह मूल्य नहीं बदलेगा।\n'
    '07 ग्राहक की पुष्टि। मैंने गहनों का डिज़ाइन, साइज़, अनुमानित वज़न, शुद्धता, भाव, एडवांस राशि, एक्सचेंज मूल्य (जहां लागू हो), डिलीवरी की तारीख और बुकिंग की सभी जानकारी जांच ली है, और सभी शर्तों से सहमत हूं। उपभोक्ता कानून के तहत मेरे अधिकार सुरक्षित रहेंगे।';
const _defaultFooter = 'Thank you for choosing Anjali Jewellers.\n'
    'Your Trust. Our Commitment.\n'
    'Please retain this receipt for future transactions.';
