import 'jewellery_invoice_policy_copy.dart';

class GoldInvoicePolicyCopy {
  GoldInvoicePolicyCopy._();

  static const legacyTerms =
      'Gold items once sold will not be taken back or exchanged.\n'
      'सोने की वस्तु बिक्री के बाद वापस या एक्सचेंज नहीं की जाएगी.\n'
      'Guarantee is provided as per BIS Hallmark standards.\n'
      'गारंटी BIS Hallmark मानकों के अनुसार दी जाएगी.\n'
      'HUID is mandatory for all gold items as per Govt. norms.\n'
      'सरकारी नियमों के अनुसार सोने की वस्तु में HUID आवश्यक है.\n'
      'Original bill is mandatory for any service claim.\n'
      'किसी भी सेवा दावे के लिए मूल बिल आवश्यक है.';

  static const legacyReturnPolicy =
      'Gold jewellery is eligible for exchange within 7 days with the original invoice.\n'
      'सोने की ज्वेलरी मूल बिल के साथ 7 दिनों के अंदर एक्सचेंज के लिए मान्य है.\n'
      'Used, damaged, altered or custom-made items are not eligible for return.\n'
      'उपयोग की गई, टूटी, बदली हुई या कस्टम वस्तु रिटर्न के लिए मान्य नहीं होगी.';

  static const legacyBuybackPolicy =
      'Gold buyback is calculated on the current market rate after purity verification.\n'
      'सोने का बायबैक शुद्धता जांच के बाद मौजूदा बाजार दर पर calculated होगा.\n'
      'HUID/original invoice may be required for compliance and valuation.\n'
      'नियमों और मूल्यांकन के लिए HUID या मूल बिल मांगा जा सकता है.';

  static const englishDeduction =
      '3% deduction: Old gold exchange | 5% deduction: Cash buyback';
  static const hindiDeduction =
      '3% कटौती: पुराने सोने के एक्सचेंज पर | 5% कटौती: कैश बायबैक पर';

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
      englishTitle: 'Gold exchange & buyback.',
      englishBody: 'At the time of exchange or buyback, we will verify the '
          'jewellery, its net weight, purity, hallmark/HUID (where applicable) '
          'and invoice details. The gold value will be calculated at the gold '
          'rate on that day, based on the verified weight and purity. The '
          'following deductions apply to the gold value:',
      hindiTitle: 'गोल्ड एक्सचेंज और बायबैक।',
      hindiBody: 'एक्सचेंज या बायबैक के समय गहने, नेट वज़न, शुद्धता, '
          'हॉलमार्क/HUID (जहां लागू हो) और बिल की जानकारी जांची जाएगी। '
          'जांचे गए वज़न और शुद्धता के आधार पर, उस दिन के सोने के भाव से '
          'सोने का मूल्य निकाला जाएगा। सोने के मूल्य पर नीचे दी गई कटौती '
          'लागू होगी:',
    ),
    JewelleryInvoicePolicyClause(
      number: '03',
      englishTitle: 'Non-gold weight & charges.',
      englishBody: 'The weight of stones, pearls, lac and other non-gold '
          'materials will be excluded. Exchange and buyback value is based '
          'only on the gold content. Making charges, wastage, GST, other '
          'purchase charges and discounts given on the original invoice '
          'are not considered.',
      hindiTitle: 'सोने के अलावा वज़न और शुल्क।',
      hindiBody: 'पत्थर, मोती, लाख (लाह) और सोने के अलावा अन्य सामग्री का '
          'वज़न घटाया जाएगा। एक्सचेंज और बायबैक का मूल्य केवल सोने के '
          'आधार पर तय होगा। मेकिंग चार्ज, वेस्टेज, GST, खरीद के अन्य शुल्क '
          'और मूल बिल में दी गई छूट इसमें शामिल नहीं की जाएगी।',
    ),
    JewelleryInvoicePolicyClause(
      number: '04',
      englishTitle: 'Repair & maintenance.',
      englishBody: 'Repair and maintenance services are available for the '
          'lifetime of the jewellery, at chargeable rates. Free repair is '
          'provided only when a manufacturing defect is confirmed on '
          'inspection. Repairs due to wear, misuse, accidents or alterations '
          'are chargeable, and any additional gold, stones or materials will '
          'be charged separately. Damaged jewellery may be accepted for '
          'buyback as per the terms above.',
      hindiTitle: 'मरम्मत और देखभाल।',
      hindiBody: 'गहनों की मरम्मत और देखभाल की सुविधा आजीवन उपलब्ध रहेगी, '
          'लेकिन इसके लिए शुल्क लगेगा। मरम्मत तभी निःशुल्क होगी, जब जांच '
          'में निर्माण संबंधी खराबी (मैन्युफैक्चरिंग डिफ़ेक्ट) पाई जाए। '
          'सामान्य घिसावट, गलत इस्तेमाल, दुर्घटना या डिज़ाइन में बदलाव के '
          'कारण होने वाली मरम्मत पर शुल्क लगेगा। अतिरिक्त सोना, पत्थर या '
          'अन्य सामग्री का शुल्क अलग से लिया जाएगा। क्षतिग्रस्त गहने '
          'बायबैक के लिए स्वीकार किए जा सकते हैं।',
    ),
    JewelleryInvoicePolicyClause(
      number: '05',
      englishTitle: 'Hallmark & purity.',
      englishBody: 'You can verify the HUID on the BIS Care app. The purity '
          'of hallmarked jewellery can be tested at any BIS-recognised '
          'Assaying & Hallmarking Centre. Your statutory consumer rights '
          'remain unaffected.',
      hindiTitle: 'हॉलमार्क और शुद्धता।',
      hindiBody: 'आप HUID की जांच BIS Care ऐप पर कर सकते हैं। हॉलमार्क '
          'वाले गहनों की शुद्धता किसी भी BIS-मान्यता प्राप्त असेइंग एवं '
          'हॉलमार्किंग सेंटर पर करा सकते हैं। उपभोक्ता कानून के तहत आपके '
          'अधिकार सुरक्षित रहेंगे।',
    ),
    JewelleryInvoicePolicyClause(
      number: '06',
      englishTitle: 'Customer declaration.',
      englishBody: 'I confirm that I have checked the jewellery, including '
          'its weight, purity, hallmark/HUID (where applicable), condition '
          'and all invoice details, before taking delivery. I have received '
          'the jewellery in good condition, with no visible damage or '
          'breakage. Any damage reported after delivery will be handled '
          'as per Point 04.',
      hindiTitle: 'ग्राहक की पुष्टि।',
      hindiBody: 'मैंने गहने लेने से पहले उनका वज़न, शुद्धता, हॉलमार्क/HUID '
          '(जहां लागू हो), हालत और बिल की सभी जानकारी जांच ली है। मुझे '
          'गहने अच्छी हालत में मिले हैं और उनमें कोई टूट-फूट या नुकसान '
          'दिखाई नहीं देता। डिलीवरी के बाद बताई गई क्षति पर बिंदु 04 के '
          'नियम लागू होंगे।',
    ),
  ];

  static final text = [
    for (final clause in clauses)
      '${clause.number} ${clause.englishTitle} ${clause.englishBody}'
          '${clause.number == '02' ? '\n$englishDeduction' : ''}',
    '',
    for (final clause in clauses)
      '${clause.number} ${clause.hindiTitle} ${clause.hindiBody}'
          '${clause.number == '02' ? '\n$hindiDeduction' : ''}',
  ].join('\n\n');

  static final policy = JewelleryInvoicePolicyCopy(
    text: text,
    englishSectionTitle: 'GOLD POLICY',
    hindiSectionTitle: 'सोने की नीति',
    bodyFontSize: 9,
    clauses: clauses,
    deductions: const [
      JewelleryInvoicePolicyDeduction(
        englishText: '3% DEDUCTION  Old gold exchange',
        hindiText: '3% कटौती: पुराने सोने के एक्सचेंज पर',
      ),
      JewelleryInvoicePolicyDeduction(
        englishText: '5% DEDUCTION  Cash buyback',
        hindiText: '5% कटौती: कैश बायबैक पर',
      ),
    ],
  );
}
