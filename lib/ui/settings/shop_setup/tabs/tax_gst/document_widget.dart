part of '../tax_gst_tab.dart';

class EnterpriseDocumentWidget extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final File? currentFile;
  final Function(File?) onImageSaved;
  final bool isInitiallyLocked;
  final bool useTallPreview;

  const EnterpriseDocumentWidget({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.currentFile,
    required this.onImageSaved,
    this.isInitiallyLocked = true,
    this.useTallPreview = false,
  });

  @override
  State<EnterpriseDocumentWidget> createState() =>
      _EnterpriseDocumentWidgetState();
}

class _EnterpriseDocumentWidgetState extends State<EnterpriseDocumentWidget> {
  void _updateView(VoidCallback change) => setState(change);

  final DocumentCropLogic _logic = DocumentCropLogic();
  late bool _isLocked;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _isLocked = widget.isInitiallyLocked;
  }

  @override
  void didUpdateWidget(covariant EnterpriseDocumentWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isInitiallyLocked != oldWidget.isInitiallyLocked) {
      _isLocked = widget.isInitiallyLocked;
    }
  }

  @override
  Widget build(BuildContext context) {
    bool hasFile = _hasCurrentFile;
    final hasPdf = _isCurrentPdf;
    final isDesktop = MediaQuery.sizeOf(context).width >= 1000;
    final previewHeight = widget.useTallPreview && isDesktop ? 300.0 : 220.0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: TaxGstStyles.cardDecoration,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: TaxGstColors.goldAccent10,
                    borderRadius: BorderRadius.circular(12)),
                child:
                    Icon(widget.icon, size: 22, color: TaxGstColors.goldAccent),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.title,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: TaxGstColors.textDark)),
                    const SizedBox(height: 2),
                    Text(widget.subtitle,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: TaxGstColors.textMuted)),
                  ],
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(TaxGstStyles.rStatusPill),
                onTap: () => setState(() => _isLocked = !_isLocked),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                      color: _isLocked
                          ? TaxGstColors.uploadZoneBg
                          : TaxGstColors.goldAccent10,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                          color: _isLocked
                              ? TaxGstColors.borderLight
                              : TaxGstColors.goldAccent30)),
                  child: Row(
                    children: [
                      Icon(_isLocked ? TaxGstIcons.lock : TaxGstIcons.unlock,
                          size: 16,
                          color: _isLocked
                              ? TaxGstColors.lockedIcon
                              : TaxGstColors.goldAccent),
                      const SizedBox(width: 6),
                      Text(
                          _isLocked
                              ? TaxGstStrings.btnLocked
                              : TaxGstStrings.btnEdit,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: _isLocked
                                  ? TaxGstColors.lockedIcon
                                  : TaxGstColors.goldAccent)),
                    ],
                  ),
                ),
              )
            ],
          ),
          const Divider(height: 36, color: TaxGstColors.borderLight),
          SizedBox(
            height: previewHeight,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Opacity(
                  opacity: _isLocked ? 0.6 : 1.0,
                  child: InkWell(
                    onTap: hasFile ? _showPreviewDialog : null,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: hasFile
                            ? TaxGstColors.transparent
                            : TaxGstColors.uploadZoneBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: TaxGstColors.borderLight, width: 1),
                        image: hasFile && !hasPdf
                            ? DecorationImage(
                                image: FileImage(widget.currentFile!),
                                fit: BoxFit.contain)
                            : null,
                      ),
                      child: !hasFile
                          ? const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(TaxGstIcons.filePdf,
                                    size: 40, color: TaxGstColors.textHint),
                                SizedBox(height: 12),
                                Text(TaxGstStrings.docEmpty,
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: TaxGstColors.textHint))
                              ],
                            )
                          : hasPdf
                              ? Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(TaxGstIcons.filePdf,
                                        size: 42,
                                        color: TaxGstColors.goldAccent),
                                    const SizedBox(height: 12),
                                    Text(
                                      _documentFileName,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: TaxGstColors.textBody,
                                      ),
                                    ),
                                  ],
                                )
                              : null,
                    ),
                  ),
                ),
                if (_isProcessing)
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                        color: TaxGstColors.overlayDark60,
                        borderRadius: BorderRadius.circular(12)),
                    child: const Center(
                        child: CircularProgressIndicator(
                            color: TaxGstColors.goldAccent)),
                  )
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            child: _isLocked
                ? const SizedBox.shrink()
                : Column(
                    children: [
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed:
                              _isProcessing ? null : _showDocumentOptions,
                          icon: Icon(
                              hasFile
                                  ? TaxGstIcons.edit
                                  : TaxGstIcons.uploadFile,
                              size: 18,
                              color: TaxGstColors.cardBg),
                          label: Text(
                              hasFile
                                  ? TaxGstStrings.btnManageDoc
                                  : TaxGstStrings.btnUploadDoc,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: TaxGstColors.cardBg)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: TaxGstColors.goldAccent,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                            elevation: 2,
                            shadowColor: TaxGstColors.goldAccent40,
                          ),
                        ),
                      ),
                    ],
                  ),
          )
        ],
      ),
    );
  }

  bool get _hasCurrentFile {
    final file = widget.currentFile;
    return file != null && file.existsSync();
  }

  bool get _isCurrentPdf {
    final file = widget.currentFile;
    return file != null && _logic.isPdfDocument(file);
  }

  String get _documentFileName {
    final path = widget.currentFile?.path;
    if (path == null || path.trim().isEmpty) return 'PDF Document';
    return p.basename(path);
  }
}
