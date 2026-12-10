class GirviInvoicePolicyCopy {
  GirviInvoicePolicyCopy._();

  static const english = '''GIRVI POLICY
01 Original invoice. Please keep your original girvi invoice safe and bring it along at the time of interest payment or redemption. If it is lost, a duplicate invoice will be issued after identity verification, for a fee of Rs 500.
02 Girvi item. The weight, purity, description and loan amount of the item are as recorded on the invoice. You confirm that the jewellery is your own and that all details you have given are true.
03 Interest. Interest is charged at the monthly rate written on the invoice, from the date of girvi to the date of redemption. Any part of a month, even one day, is counted as one full month. Any part payment will first be adjusted against interest, and then against the principal.
04 Compounding. The girvi period is as chosen by you and written on the invoice. If interest is paid every month, it is charged on the principal only. If interest remains unpaid, then after 12 months from the date of girvi, the entire unpaid interest will be added to the principal, and the monthly interest rate will be charged on this new total. The same will repeat after every further 12 months.
05 Release before sale. A girvi item cannot be sold, exchanged or adjusted against a purchase while it is still pledged. Please redeem the item first.
06 Redemption. The jewellery will be returned after full payment of the principal and interest due, against the original invoice and a valid photo ID.
07 Unredeemed jewellery. If the jewellery is not redeemed even after 12 months, and there is no response to our calls, messages or notice, we may sell it and adjust the sale amount against the principal and interest. Any surplus will be paid to you, and any shortfall will remain payable by you. Please inform us of any change in your address or phone number.
08 Customer declaration. I confirm that I have checked the item details, loan amount, monthly interest rate and maturity date on the invoice. I understand and accept the interest, compounding and sale terms (Points 03, 04 and 07), and I agree to all the terms and conditions.''';

  static const hindi = '''गिरवी नीति
01 मूल इनवॉइस। कृपया अपना गिरवी का मूल इनवॉइस संभालकर रखें और ब्याज जमा करते समय या गहने छुड़ाते समय साथ लाएं। इनवॉइस खो जाने पर पहचान की जांच के बाद ₹500 शुल्क लेकर डुप्लीकेट इनवॉइस दिया जाएगा।
02 गिरवी का गहना। गहने का वज़न, शुद्धता, विवरण और ऋण राशि इनवॉइस पर दर्ज है। आप पुष्टि करते हैं कि गहने आपके अपने हैं और आपके दिए सभी विवरण सही हैं।
03 ब्याज। ब्याज इनवॉइस पर लिखी मासिक दर से, गिरवी की तारीख से गहने छुड़ाने की तारीख तक लगेगा। महीने का कोई भी हिस्सा, चाहे एक दिन ही हो, पूरा एक महीना गिना जाएगा। कोई भी आंशिक भुगतान पहले ब्याज में, और फिर मूलधन में समायोजित किया जाएगा।
04 चक्रवृद्धि (कंपाउंडिंग)। गिरवी की अवधि आपकी चुनी हुई होती है और इनवॉइस पर लिखी जाती है। यदि हर महीने ब्याज जमा किया जाता है, तो ब्याज केवल मूलधन पर लगेगा। यदि ब्याज जमा नहीं किया गया, तो गिरवी की तारीख से 12 महीने पूरे होने पर पूरा बकाया ब्याज मूलधन में जोड़ दिया जाएगा, और इस नई कुल राशि पर मासिक ब्याज दर से ब्याज लगेगा। यही हर अगले 12 महीने पर दोहराया जाएगा।
05 पहले छुड़ाएं, फिर बेचें। गिरवी रहते हुए गहने बेचे, एक्सचेंज नहीं किए जा सकते और न ही खरीद में एडजस्ट किए जा सकते हैं। कृपया पहले गहने छुड़ाएं।
06 गहने छुड़ाना। मूलधन और बकाया ब्याज का पूरा भुगतान करने पर, मूल इनवॉइस और वैध फ़ोटो पहचान पत्र दिखाने के बाद गहने वापस मिलेंगे।
07 न छुड़ाए गए गहने। यदि 12 महीने बाद भी गहने नहीं छुड़ाए जाते और हमारे कॉल, मैसेज या नोटिस का जवाब नहीं मिलता, तो हम गहने बेच सकते हैं और बिक्री की राशि मूलधन और ब्याज में समायोजित करेंगे। बची हुई राशि आपको दी जाएगी, और कमी रहने पर वह राशि आपको देनी होगी। कृपया पते या फ़ोन नंबर में बदलाव की सूचना हमें दें।
08 ग्राहक की पुष्टि। मैंने इनवॉइस पर गहने का विवरण, ऋण राशि, मासिक ब्याज दर और परिपक्वता तिथि जांच ली है। मैं ब्याज, चक्रवृद्धि और बिक्री की शर्तें (बिंदु 03, 04 और 07) समझता/समझती हूं और स्वीकार करता/करती हूं, और मैं सभी नियम और शर्तें मानता/मानती हूं।''';

  // The previous built-in policy is recognized when upgrading saved settings.
  static const previousEnglish = '''GIRVI POLICY - ENGLISH
01 Original receipt. Please keep your original girvi receipt safe and bring it at the time of interest payment or redemption.
02 Pledged item. The weight, purity and description of the item are as recorded on the receipt. The customer confirms the item is their own.
03 Interest. Interest will be charged at the percentage mentioned on the invoice, from the date of pledge to the date of redemption. A part month will be counted as a full month.
04 Compounding. If interest is paid every month, no compounding will apply. If interest remains unpaid, compounding will start after completion of 1 year.
05 Lost receipt. If the girvi receipt is lost or forgotten, a fine of Rs 500 will apply. A duplicate receipt will also be issued with a fee of Rs 500.
06 Release before sale. The pledged item can be sold only after it has been released. Sale or settlement of an item while it is still pledged is not allowed. Please redeem the item first.
07 Redemption. The item will be returned after full payment of principal and interest due, against the original receipt and a valid photo ID.
08 Customer declaration. I confirm that I have checked the item details, loan amount and interest rate, and I agree to all the terms.''';

  static const previousHindi = '''गिरवी नीति - HINDI
01 मूल रसीद। कृपया अपनी गिरवी की मूल रसीद संभालकर रखें और ब्याज जमा करते समय या गहना छुड़ाते समय साथ लाएं।
02 गिरवी का गहना। गहने का वज़न, शुद्धता और विवरण रसीद पर दर्ज है। ग्राहक पुष्टि करता है कि गहना उसका अपना है।
03 ब्याज। ब्याज इनवॉइस पर लिखे प्रतिशत के अनुसार, गिरवी की तारीख से गहना छुड़ाने की तारीख तक लगेगा। अधूरा महीना पूरा महीना गिना जाएगा।
04 चक्रवृद्धि (कंपाउंडिंग)। यदि हर महीने ब्याज जमा किया जाता है तो कंपाउंडिंग नहीं लगेगी। यदि ब्याज जमा नहीं किया गया, तो 1 साल पूरा होने के बाद कंपाउंडिंग शुरू हो जाएगी।
05 रसीद खोने पर। गिरवी की रसीद खो जाने या भूल जाने पर ₹500 जुर्माना लगेगा। डुप्लीकेट रसीद के लिए भी ₹500 शुल्क लगेगा।
06 पहले छुड़ाएं, फिर बेचें। गहना छुड़ाने के बाद ही बेचा जा सकता है। गिरवी रहते हुए गहना बेचना या सेटलमेंट करना मान्य नहीं है। कृपया पहले गहना छुड़ाएं।
07 गहना छुड़ाना। मूलधन और बकाया ब्याज का पूरा भुगतान करने पर, मूल रसीद और वैध फोटो पहचान पत्र दिखाने के बाद गहना वापस मिलेगा।
08 ग्राहक की पुष्टि। मैंने गहने का विवरण, ऋण राशि और ब्याज दर जाँच ली है, और सभी शर्तों से सहमत हूँ।''';

  static const legacyEnglishTerms =
      'Interest will be charged per month on the loan amount.\n'
      'Unredeemed pledge accounts will be handled through the overdue recovery process.\n'
      'Customer is responsible for timely repayment.';

  static const legacyHindiTerms = 'ऋण राशि पर ब्याज प्रति माह लिया जाएगा।\n'
      'नोटिस अवधि के बाद न छुड़ाए गए गिरवी खातों पर बकाया वसूली प्रक्रिया लागू की जा सकती है।\n'
      'ग्राहक समय पर भुगतान और ऋण छुड़ाने के लिए जिम्मेदार है।';

  static const legacyEnglishDeclaration =
      'I declare that the pledged articles belong to me, are free from dispute, and the information provided by me is true. '
      'I have verified the item details, loan amount and interest terms, and have received the stated disbursement.';

  static const legacyHindiDeclaration =
      'मैं घोषणा करता/करती हूं कि गिरवी रखी गई वस्तुएं मेरी हैं, किसी विवाद से मुक्त हैं और मेरे द्वारा दी गई जानकारी सत्य है। '
      'मैंने वस्तुओं का विवरण, ऋण राशि और ब्याज की शर्तें जांच ली हैं तथा बताई गई भुगतान राशि प्राप्त कर ली है।';
}
