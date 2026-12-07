import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'jewellery_invoice_policy_copy.dart';

class SilverInvoicePolicyCopy {
  SilverInvoicePolicyCopy._();

  // Fingerprint of the previous six-clause default, never of custom terms.
  static const previousDefaultSha256 =
      '75108e7397f3db48f8d88cb82af31c2590a2d68638d3e7b2301b6510713819e6';

  static bool isSupersededDefaultTerms(String value) =>
      value == legacyTerms ||
      sha256.convert(utf8.encode(value.replaceAll('\r\n', '\n'))).toString() ==
          previousDefaultSha256;

  static const legacyTerms =
      'Silver items once sold will not be taken back or exchanged.\n'
      'चांदी की वस्तु बिक्री के बाद वापस या एक्सचेंज नहीं की जाएगी.\n'
      'Exchange subject to purity verification.\n'
      'एक्सचेंज शुद्धता जांच पर निर्भर करेगा.\n'
      'Original bill is mandatory for any service claim.\n'
      'किसी भी सेवा दावे के लिए मूल बिल आवश्यक है.';

  static const legacyReturnPolicy =
      'Silver items can be exchanged within 7 days with the original invoice.\n'
      'चांदी की वस्तु मूल बिल के साथ 7 दिनों के अंदर एक्सचेंज की जा सकती है.\n'
      'Tarnish, usage marks, damage or customised orders are not covered under return.\n'
      'दाग, उपयोग के निशान, टूट-फूट या कस्टम ऑर्डर रिटर्न में शामिल नहीं होंगे.';

  static const legacyBuybackPolicy =
      'Silver buyback is based on current silver rate, purity test and applicable deductions.\n'
      'चांदी का बायबैक मौजूदा दर, शुद्धता जांच और लागू कटौती पर आधारित होगा.\n'
      'Original invoice is recommended for faster valuation.\n'
      'तेज मूल्यांकन के लिए मूल बिल साथ लाना बेहतर है.';

  static const clauses = <JewelleryInvoicePolicyClause>[
    JewelleryInvoicePolicyClause(
      number: '01',
      englishTitle: 'Original invoice.',
      englishBody: 'Please keep your original invoice safe and bring it along '
          'with the jewellery for any future service, exchange or buyback.',
      hindiTitle: 'मूल बिल।',
      hindiBody: 'कृपया अपना मूल बिल संभालकर रखें। भविष्य में सर्विस, '
          'एक्सचेंज या बायबैक के समय गहनों के साथ यह बिल ज़रूर लाएं।',
    ),
    JewelleryInvoicePolicyClause(
      number: '02',
      englishTitle: 'Silver exchange & buyback.',
      englishBody: 'At the time of exchange or buyback, we will check the '
          'jewellery, its net silver weight and invoice details. The silver '
          'value will be calculated on the net silver weight at the silver '
          'rate on that day. The following deductions apply to the silver value:',
      hindiTitle: 'चांदी एक्सचेंज और बायबैक।',
      hindiBody: 'एक्सचेंज या बायबैक के समय गहने, चांदी का नेट वज़न और बिल '
          'की जानकारी जांची जाएगी। चांदी का मूल्य नेट चांदी के वज़न पर, '
          'उस दिन के चांदी के भाव से निकाला जाएगा। चांदी के मूल्य पर नीचे '
          'दी गई कटौती लागू होगी:',
    ),
    JewelleryInvoicePolicyClause(
      number: '03',
      englishTitle: 'Non-silver weight & charges.',
      englishBody: 'The weight of stones, pearls, lac, wax, enamel, thread '
          'and other non-silver materials will be excluded. Exchange and '
          'buyback value is based only on the silver content. Making charges, '
          'wastage, GST, other purchase charges and discounts given on the '
          'original invoice are not considered.',
      hindiTitle: 'चांदी के अलावा वज़न और शुल्क।',
      hindiBody: 'पत्थर, मोती, लाख (लाह), मोम, मीना, धागा और चांदी के अलावा '
          'अन्य सामग्री का वज़न घटाया जाएगा। एक्सचेंज और बायबैक का मूल्य '
          'केवल चांदी के आधार पर तय होगा। मेकिंग चार्ज, वेस्टेज, GST, '
          'खरीद के अन्य शुल्क और मूल बिल में दी गई छूट इसमें शामिल नहीं '
          'की जाएगी।',
    ),
    JewelleryInvoicePolicyClause(
      number: '04',
      englishTitle: 'Repair, polish & care.',
      englishBody: 'Repair and maintenance services are available for the '
          'lifetime of the jewellery, at chargeable rates. Free repair is '
          'provided only when a manufacturing defect is confirmed on '
          'inspection. Repairs due to wear, misuse, accidents or alterations '
          'are chargeable, and any additional silver, stones or materials '
          'will be charged separately. Silver naturally tarnishes over time, '
          'which is not a defect; cleaning and polishing are available at '
          'chargeable rates. Plating, oxidised and antique finishes may fade '
          'with use and are not covered under free repair. Damaged jewellery '
          'may be accepted for buyback as per the terms above.',
      hindiTitle: 'मरम्मत, पॉलिश और देखभाल।',
      hindiBody: 'गहनों की मरम्मत और देखभाल की सुविधा आजीवन उपलब्ध रहेगी, '
          'लेकिन इसके लिए शुल्क लगेगा। मरम्मत तभी निःशुल्क होगी, जब '
          'जांच में निर्माण संबंधी खराबी (मैन्युफैक्चरिंग डिफ़ेक्ट) पाई जाए। '
          'सामान्य घिसावट, गलत इस्तेमाल, दुर्घटना या डिज़ाइन में बदलाव '
          'के कारण होने वाली मरम्मत पर शुल्क लगेगा। अतिरिक्त चांदी, पत्थर '
          'या अन्य सामग्री का शुल्क अलग से लिया जाएगा। चांदी समय के साथ '
          'स्वाभाविक रूप से काली पड़ जाती है, यह कोई खराबी नहीं है। सफ़ाई '
          'और पॉलिश शुल्क लेकर की जाती है। प्लेटिंग, ऑक्सिडाइज़्ड और '
          'एंटीक फ़िनिश इस्तेमाल से फीकी पड़ सकती है और निःशुल्क मरम्मत '
          'में शामिल नहीं है। क्षतिग्रस्त गहने बायबैक के लिए स्वीकार किए '
          'जा सकते हैं।',
    ),
    JewelleryInvoicePolicyClause(
      number: '05',
      englishTitle: 'Customer declaration.',
      englishBody: 'I confirm that I have checked the jewellery, including '
          'its weight, condition and all invoice details, before taking '
          'delivery. I have received the jewellery in good condition, with '
          'no visible damage or breakage. Any damage reported after delivery '
          'will be handled as per Point 04.',
      hindiTitle: 'ग्राहक की पुष्टि।',
      hindiBody: 'मैंने गहने लेने से पहले उनका वज़न, हालत और बिल की सभी '
          'जानकारी जांच ली है। मुझे गहने अच्छी हालत '
          'में मिले हैं और उनमें कोई टूट-फूट या नुकसान दिखाई नहीं देता। '
          'डिलीवरी के बाद बताई गई क्षति पर बिंदु 04 के नियम लागू होंगे।',
    ),
  ];

  static const deductions = <JewelleryInvoicePolicyDeduction>[
    JewelleryInvoicePolicyDeduction(
      englishText: '50% DEDUCTION  Exchange for new silver jewellery',
      hindiText: '50% कटौती: नए चांदी के गहनों से एक्सचेंज पर',
    ),
    JewelleryInvoicePolicyDeduction(
      englishText: '40% DEDUCTION  Cash buyback',
      hindiText: '40% कटौती: कैश बायबैक पर',
    ),
  ];

  static final text = [
    for (final clause in clauses)
      '${clause.number} ${clause.englishTitle} ${clause.englishBody}'
          '${clause.number == '02' ? '\n- 50% deduction: Exchange for new silver jewellery\n- 40% deduction: Cash buyback' : ''}',
    '',
    for (final clause in clauses)
      '${clause.number} ${clause.hindiTitle} ${clause.hindiBody}'
          '${clause.number == '02' ? '\n- 50% कटौती: नए चांदी के गहनों से एक्सचेंज पर\n- 40% कटौती: कैश बायबैक पर' : ''}',
  ].join('\n\n');

  static final policy = JewelleryInvoicePolicyCopy(
    text: text,
    englishSectionTitle: 'SILVER POLICY',
    hindiSectionTitle: 'चांदी के गहने: नियम और शर्तें',
    bodyFontSize: 9,
    clauses: clauses,
    deductions: deductions,
  );
}
