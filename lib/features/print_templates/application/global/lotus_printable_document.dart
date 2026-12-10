import '../../../../features/settings/billing_setup/shop_info/domain/shop_print_information.dart';
import '../../domain/print_template_pdf_profile.dart';
import '../../domain/print_template_registry.dart';

class LotusPrintableDocument {
  final ShopPrintDocumentProfile shopProfile;
  final PrintTemplateDefinition template;
  final PrintTemplatePdfProfile profile;
  final String title;
  final String subtitle;
  final String documentNumberLabel;
  final String documentNumber;
  final String documentDateLabel;
  final String documentDate;
  final String badgeLabel;
  final LotusPrintablePanel primaryPanel;
  final LotusPrintablePanel secondaryPanel;
  final List<LotusPrintableTable> preItemTables;
  final LotusPrintableTable itemTable;
  final List<LotusPrintablePanel> settlementPanels;
  final List<LotusPrintablePolicySection> policySections;
  final String footerMessage;
  final String amountInWords;
  final String amountInWordsLabel;
  final String customerDeclaration;
  final String customerDeclarationTitle;
  final String customerPhotoPath;
  final bool showHeaderDocumentMeta;
  final bool showHeaderBadge;
  final bool showShopGstin;
  final bool useFallbackShopName;
  final bool renderPolicySectionsAsPages;
  final bool startPolicySectionsOnNewPage;
  final bool showLegalSignatureFooter;
  final bool showCustomerSignature;
  final bool showShopHeader;
  final bool showFooter;
  final bool interestReceiptLayout;
  final bool releaseReceiptLayout;
  final bool policyPageChrome;

  const LotusPrintableDocument({
    required this.shopProfile,
    required this.template,
    required this.profile,
    required this.title,
    required this.subtitle,
    required this.documentNumberLabel,
    required this.documentNumber,
    required this.documentDateLabel,
    required this.documentDate,
    required this.badgeLabel,
    required this.primaryPanel,
    required this.secondaryPanel,
    this.preItemTables = const [],
    required this.itemTable,
    required this.settlementPanels,
    required this.policySections,
    required this.footerMessage,
    this.amountInWords = '',
    this.amountInWordsLabel = 'AMOUNT IN WORDS',
    this.customerDeclaration = '',
    this.customerDeclarationTitle = 'CUSTOMER DECLARATION',
    this.customerPhotoPath = '',
    this.showHeaderDocumentMeta = true,
    this.showHeaderBadge = true,
    this.showShopGstin = true,
    this.useFallbackShopName = true,
    this.renderPolicySectionsAsPages = false,
    this.startPolicySectionsOnNewPage = true,
    this.showLegalSignatureFooter = false,
    this.showCustomerSignature = false,
    this.showShopHeader = true,
    this.showFooter = true,
    this.interestReceiptLayout = false,
    this.releaseReceiptLayout = false,
    this.policyPageChrome = false,
  });
}

class LotusPrintablePanel {
  final String title;
  final List<LotusPrintableDetail> details;
  final String photoPath;
  final String photoLabel;
  final bool extractPhotoProof;
  final bool compactDetailDividers;
  final bool prominentFirstDetailValue;
  final bool alignPhotoTitleWithPanel;

  const LotusPrintablePanel({
    required this.title,
    required this.details,
    this.photoPath = '',
    this.photoLabel = '',
    this.extractPhotoProof = true,
    this.compactDetailDividers = false,
    this.prominentFirstDetailValue = false,
    this.alignPhotoTitleWithPanel = false,
  });
}

class LotusPrintableDetail {
  final String iconKey;
  final String label;
  final String value;
  final bool multiline;
  final bool highlight;
  final bool danger;

  const LotusPrintableDetail({
    required this.iconKey,
    required this.label,
    required this.value,
    this.multiline = false,
    this.highlight = false,
    this.danger = false,
  });
}

class LotusPrintableTable {
  final String title;
  final List<String> headers;
  final List<List<String>> rows;

  const LotusPrintableTable({
    required this.title,
    required this.headers,
    required this.rows,
  });
}

class LotusPrintablePolicySection {
  final String title;
  final String hindiTitle;
  final String body;
  final bool inlineHindiClauseTitle;

  const LotusPrintablePolicySection({
    required this.title,
    required this.body,
    this.hindiTitle = '',
    this.inlineHindiClauseTitle = false,
  });
}
