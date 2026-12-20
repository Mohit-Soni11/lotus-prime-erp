part of '../tax_gst_tab.dart';

extension _DocumentActions on _EnterpriseDocumentWidgetState {
  Future<void> _handleDocumentUpload() async {
    _updateView(() => _isProcessing = true);

    try {
      File? originalFile = await _logic.pickDocumentFromGallery();

      if (originalFile == null) {
        if (mounted) _updateView(() => _isProcessing = false);
        return;
      }

      if (_logic.isPdfDocument(originalFile)) {
        if (mounted) {
          _updateView(() => _isProcessing = false);
          widget.onImageSaved(originalFile);
        }
        return;
      }

      bool isDesktop =
          Platform.isWindows || Platform.isMacOS || Platform.isLinux;

      if (isDesktop) {
        final bytes = await originalFile.readAsBytes();
        if (mounted) {
          _updateView(() => _isProcessing = false);
          _showDesktopCropDialog(bytes);
        }
      } else {
        File? croppedFile = await _logic.cropDocumentMobile(
            originalFile, TaxGstColors.goldAccent);
        if (mounted) {
          _updateView(() => _isProcessing = false);
          if (croppedFile != null) widget.onImageSaved(croppedFile);
        }
      }
    } on FormatException catch (e) {
      if (mounted) {
        _updateView(() => _isProcessing = false);
        if (e.message == "FILE_TOO_LARGE") {
          AppFeedback.show(
            context,
            type: AppFeedbackType.error,
            message: TaxGstStrings.errFileTooLarge,
          );
        } else if (e.message == "UNSUPPORTED_FILE") {
          AppFeedback.show(
            context,
            type: AppFeedbackType.error,
            message: TaxGstStrings.errUnsupportedDocument,
          );
        }
      }
    } catch (e) {
      if (mounted) _updateView(() => _isProcessing = false);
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
              backgroundColor: TaxGstColors.overlayDark,
              appBar: AppBar(
                backgroundColor: TaxGstColors.overlayDark,
                elevation: 0,
                leading: IconButton(
                    icon: const Icon(TaxGstIcons.close,
                        color: TaxGstColors.cardBg),
                    onPressed: () => Navigator.pop(context)),
                title: const Text(TaxGstStrings.dlgCropDoc,
                    style: TextStyle(
                        color: TaxGstColors.cardBg,
                        fontWeight: FontWeight.bold)),
                actions: [
                  if (isLocallyProcessing)
                    const Center(
                        child: Padding(
                            padding: EdgeInsets.only(right: 20.0),
                            child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    color: TaxGstColors.goldAccent,
                                    strokeWidth: 2))))
                  else
                    IconButton(
                        icon: const Icon(TaxGstIcons.check,
                            color: TaxGstColors.goldAccent, size: 28),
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
                        File savedFile =
                            await _logic.saveCroppedBitmap(croppedData);
                        if (!context.mounted) return;
                        Navigator.pop(context);
                        widget.onImageSaved(savedFile);
                      } else {
                        setStateInternal(() => isLocallyProcessing = false);
                      }
                    },
                    aspectRatio: null,
                    baseColor: TaxGstColors.overlayDark,
                    maskColor: TaxGstColors.overlayDark80,
                    interactive: true,
                    cornerDotBuilder: (size, edgeAlignment) =>
                        const DotControl(color: TaxGstColors.goldAccent),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showPreviewDialog() {
    if (!_hasCurrentFile) return;
    if (_isCurrentPdf) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: TaxGstColors.cardBg,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(TaxGstIcons.filePdf,
                  size: 48, color: TaxGstColors.goldAccent),
              const SizedBox(height: 14),
              Text(
                _documentFileName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: TaxGstColors.textDark,
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => GestureDetector(
        onTap: () => Navigator.pop(ctx),
        child: Container(
          color: TaxGstColors.overlayDark90,
          child: Center(
            child: InteractiveViewer(
              panEnabled: true,
              minScale: 1,
              maxScale: 4,
              child: Image.file(widget.currentFile!, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }

  void _showDocumentOptions() {
    if (_isLocked) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: TaxGstColors.cardBg,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(TaxGstStyles.rBottomSheet))),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                    width: 40, height: 4, color: TaxGstColors.borderLight),
                const SizedBox(height: 20),
                const Text(TaxGstStrings.dlgDocOptions,
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: TaxGstColors.textDark)),
                const SizedBox(height: 20),
                _buildOptionTile(
                    icon: TaxGstIcons.uploadFile,
                    label: TaxGstStrings.optUploadNew,
                    color: TaxGstColors.goldAccent,
                    onTap: () {
                      Navigator.pop(context);
                      _handleDocumentUpload();
                    }),
                if (_hasCurrentFile)
                  _buildOptionTile(
                      icon: TaxGstIcons.previewEye,
                      label: TaxGstStrings.optPreview,
                      color: TaxGstColors.iconSuccess,
                      onTap: () {
                        Navigator.pop(context);
                        _showPreviewDialog();
                      }),
                if (_hasCurrentFile)
                  _buildOptionTile(
                      icon: TaxGstIcons.removeTrash,
                      label: TaxGstStrings.optRemove,
                      color: TaxGstColors.btnDanger,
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
      title: Text(label,
          style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: TaxGstColors.textBody,
              fontSize: 15)),
      trailing: const Icon(TaxGstIcons.arrowRight,
          size: 16, color: TaxGstColors.textHint),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
