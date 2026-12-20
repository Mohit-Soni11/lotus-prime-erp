part of '../banking_tab.dart';

// ==========================================
// UPGRADED QR WIDGET
// ==========================================
class QrDocumentWidget extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final File? currentFile;
  final Function(File?) onImageSaved;
  final bool isInitiallyLocked;
  final DocumentCropLogic cropLogic;

  const QrDocumentWidget(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.icon,
      required this.currentFile,
      required this.onImageSaved,
      this.isInitiallyLocked = true,
      required this.cropLogic});

  @override
  State<QrDocumentWidget> createState() => _QrDocumentWidgetState();
}

class _QrDocumentWidgetState extends State<QrDocumentWidget> {
  late bool _isLocked;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _isLocked = widget.isInitiallyLocked;
  }

  @override
  void didUpdateWidget(covariant QrDocumentWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isInitiallyLocked != oldWidget.isInitiallyLocked) {
      _isLocked = widget.isInitiallyLocked;
    }
  }

  Future<void> _handleDocumentUpload() async {
    setState(() => _isProcessing = true);

    try {
      File? originalFile = await widget.cropLogic.pickDocumentFromGallery();

      if (originalFile == null) {
        if (mounted) setState(() => _isProcessing = false);
        return;
      }

      bool isDesktop =
          Platform.isWindows || Platform.isMacOS || Platform.isLinux;
      if (isDesktop) {
        final bytes = await originalFile.readAsBytes();
        if (mounted) {
          setState(() => _isProcessing = false);
          _showDesktopCropDialog(bytes);
        }
      } else {
        File? croppedFile = await widget.cropLogic
            .cropDocumentMobile(originalFile, BankingColors.goldAccent);
        if (mounted) {
          setState(() => _isProcessing = false);
          if (croppedFile != null) widget.onImageSaved(croppedFile);
        }
      }
    } catch (e) {
      if (mounted) setState(() => _isProcessing = false);
      if (e is FormatException && e.message == "FILE_TOO_LARGE") {
        if (mounted) {
          AppFeedback.show(
            context,
            type: AppFeedbackType.error,
            message: BankingStrings.errFileSize,
          );
        }
      }
    }
  }

  void _showDesktopCropDialog(Uint8List originalImageBytes) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final CropController localController = CropController();
        bool isLocallyProcessing = false;
        return StatefulBuilder(
          builder: (context, setStateInternal) {
            return Scaffold(
              backgroundColor: BankingColors.overlayDark,
              appBar: AppBar(
                backgroundColor: BankingColors.overlayDark,
                elevation: 0,
                leading: IconButton(
                    icon: const Icon(BankingIcons.close,
                        color: BankingColors.cardBg),
                    onPressed: () => Navigator.pop(context)),
                title: Text(BankingStrings.qrCropTitle,
                    style: BankingStyles.cropDialogTitle),
                actions: [
                  if (isLocallyProcessing)
                    const Center(
                        child: Padding(
                            padding: EdgeInsets.only(right: 20.0),
                            child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    color: BankingColors.goldAccent,
                                    strokeWidth: 2))))
                  else
                    IconButton(
                        icon: const Icon(BankingIcons.check,
                            color: BankingColors.goldAccent, size: 28),
                        onPressed: () {
                          setStateInternal(() => isLocallyProcessing = true);
                          localController.crop();
                        })
                ],
              ),
              body: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Center(
                  child: Crop(
                    image: originalImageBytes,
                    controller: localController,
                    onCropped: (croppedData) async {
                      if (croppedData.isNotEmpty) {
                        File savedFile = await widget.cropLogic
                            .saveCroppedBitmap(croppedData);
                        if (!context.mounted) return;
                        Navigator.pop(context);
                        widget.onImageSaved(savedFile);
                      } else {
                        setStateInternal(() => isLocallyProcessing = false);
                      }
                    },
                    aspectRatio: 1 / 1,
                    baseColor: BankingColors.overlayDark,
                    maskColor: BankingColors.overlayDark.withValues(alpha: 0.8),
                    interactive: true,
                    cornerDotBuilder: (size, edgeAlignment) =>
                        const DotControl(color: BankingColors.goldAccent),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildOptionTile(
      {required IconData icon,
      required String label,
      required Color color,
      required VoidCallback onTap}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 22)),
      title: Text(label, style: BankingStyles.listTileText),
      trailing: const Icon(BankingIcons.arrowRight,
          size: 16, color: BankingColors.textHint),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  void _showOptions() {
    if (_isLocked) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: BankingColors.cardBg,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.0))),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                    width: 40, height: 4, color: BankingColors.borderLight),
                const SizedBox(height: 20),
                Text(BankingStrings.qrOptionsTitle,
                    style: BankingStyles.bottomSheetTitle),
                const SizedBox(height: 20),
                _buildOptionTile(
                    icon: BankingIcons.uploadFile,
                    label: BankingStrings.qrUploadNew,
                    color: BankingColors.goldAccent,
                    onTap: () {
                      Navigator.pop(context);
                      _handleDocumentUpload();
                    }),
                if (_hasCurrentFile)
                  _buildOptionTile(
                      icon: BankingIcons.removeTrash,
                      label: BankingStrings.qrRemove,
                      color: BankingColors.btnDanger,
                      onTap: () {
                        Navigator.pop(context);
                        widget.onImageSaved(null);
                      }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool hasFile = _hasCurrentFile;
    return Container(
      width: 220,
      height: 220,
      decoration: BankingStyles.uploadZoneDecoration.copyWith(
        border: Border.all(
            color: isActive()
                ? BankingColors.goldAccent
                : BankingColors.borderLight),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          InkWell(
            onTap: _isLocked ? null : _showOptions,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(16),
              width: double.infinity,
              height: double.infinity,
              child: hasFile
                  ? Image.file(widget.currentFile!, fit: BoxFit.contain)
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(BankingIcons.qrPlaceholder,
                            size: 50,
                            color: _isLocked
                                ? BankingColors.textHint
                                : BankingColors.goldAccent),
                        const SizedBox(height: 12),
                        Text(BankingStrings.qrUpload,
                            style: BankingStyles.qrUploadText(_isLocked)),
                      ],
                    ),
            ),
          ),
          if (_isProcessing)
            Container(
              decoration: BoxDecoration(
                  color: BankingColors.cardBg.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12)),
              child: const Center(
                  child: CircularProgressIndicator(
                      color: BankingColors.goldAccent)),
            )
        ],
      ),
    );
  }

  bool isActive() => !_isLocked;

  bool get _hasCurrentFile {
    final file = widget.currentFile;
    return file != null && file.existsSync();
  }
}
