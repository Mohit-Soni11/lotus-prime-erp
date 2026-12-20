part of 'professional_photo_widget.dart';

extension _ProfessionalPhotoWidgetPhotoActions
    on _ProfessionalPhotoUploadSystemState {
  Future<void> _handleImagePick() async {
    _updateView(() => _isProcessing = true);

    try {
      File? originalFile = await _logic.pickImageFromGallery();

      if (originalFile == null) {
        if (mounted) _updateView(() => _isProcessing = false);
        return;
      }

      // ðŸš€ UPGRADE: Safe Platform Check
      bool isDesktopOrWeb = kIsWeb ||
          (!kIsWeb &&
              (Platform.isWindows || Platform.isMacOS || Platform.isLinux));

      if (isDesktopOrWeb) {
        // Skip custom desktop crop on Web to prevent byte-saving errors
        if (kIsWeb) {
          if (mounted) {
            _updateView(() => _isProcessing = false);
            _showShapeSelectionDialog(originalFile,
                onEdit: () => _handleImagePick());
          }
        } else {
          final bytes = await originalFile.readAsBytes();
          if (mounted) {
            _updateView(() => _isProcessing = false);
            _showDesktopCropDialog(bytes, originalFile);
          }
        }
      } else {
        File? croppedFile = await _logic.cropImageMobile(
            originalFile, BasicInfoColors.goldAccent);
        if (mounted) {
          _updateView(() => _isProcessing = false);
          if (croppedFile != null) {
            _showShapeSelectionDialog(croppedFile,
                onEdit: () => _handleImagePick());
          }
        }
      }
    } catch (e) {
      if (mounted) {
        _updateView(() => _isProcessing = false);
        AppFeedback.show(
          context,
          type: AppFeedbackType.error,
          message: e.toString(),
        );
      }
    }
  }

  Future<void> _updateImage(File? newFile) async {
    if (_isProcessing) return;

    _updateView(() => _isProcessing = true);
    try {
      if (widget.onImageSaved != null) {
        await widget.onImageSaved!(newFile, _currentShape);
      }
      _logic.clearImageCache(_selectedImage);
      if (!mounted) return;
      _updateView(() => _selectedImage = newFile);
    } finally {
      if (mounted) _updateView(() => _isProcessing = false);
    }
  }

  void _showImageOptions() {
    if (_isLocked) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: BasicInfoColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
            top: Radius.circular(BasicInfoStyles.rStatusPill)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: BasicInfoStyles.padAll20,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                    width: 40, height: 4, color: BasicInfoColors.borderGrey300),
                const SizedBox(height: 20),
                Text(BasicInfoStrings.photoOptTitle,
                    style: GoogleFonts.manrope(
                        fontSize: BasicInfoStyles.szHeader18,
                        fontWeight: FontWeight.bold,
                        color: BasicInfoColors.surfaceBlack)),
                const SizedBox(height: 20),
                _buildOptionTile(
                    icon: BasicInfoIcons.uploadFile,
                    label: BasicInfoStrings.photoOptUpload,
                    color: BasicInfoColors.goldAccent,
                    onTap: () {
                      Navigator.pop(context);
                      _handleImagePick();
                    }),
                if (_selectedImage != null)
                  _buildOptionTile(
                      icon: BasicInfoIcons.previewEye,
                      label: BasicInfoStrings.photoOptPreview,
                      color: BasicInfoColors.actionBlue,
                      onTap: () {
                        Navigator.pop(context);
                        _showPreviewDialog();
                      }),
                if (_selectedImage != null)
                  _buildOptionTile(
                      icon: BasicInfoIcons.removeTrash,
                      label: BasicInfoStrings.photoOptRemove,
                      color: BasicInfoColors.btnDanger,
                      onTap: () async {
                        Navigator.pop(context);
                        await _updateImage(null);
                      }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDesktopCropDialog(
      Uint8List originalImageBytes, File originalFileReference) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final CropController localController = CropController();
        bool isLocallyProcessing = false;

        return StatefulBuilder(
          builder: (context, setStateInternal) {
            return Scaffold(
              backgroundColor: BasicInfoColors.surfaceBlack,
              appBar: AppBar(
                backgroundColor: BasicInfoColors.surfaceBlack,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(BasicInfoIcons.closeAction,
                      color: BasicInfoColors.surfaceWhite),
                  onPressed: () => Navigator.pop(context),
                ),
                title: const Text(BasicInfoStrings.photoAdjustTitle,
                    style: TextStyle(
                        color: BasicInfoColors.surfaceWhite,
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
                              color: BasicInfoColors.goldAccent,
                              strokeWidth: 2),
                        ),
                      ),
                    )
                  else
                    IconButton(
                      icon: const Icon(BasicInfoIcons.checkAction,
                          color: BasicInfoColors.goldAccent, size: 28),
                      onPressed: () {
                        setStateInternal(() => isLocallyProcessing = true);
                        localController.crop();
                      },
                    )
                ],
              ),
              body: Padding(
                padding: BasicInfoStyles.padAll24,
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
                        _showShapeSelectionDialog(savedFile,
                            onEdit: () => _showDesktopCropDialog(
                                originalImageBytes, originalFileReference));
                      } else {
                        setStateInternal(() => isLocallyProcessing = false);
                      }
                    },
                    aspectRatio: 1,
                    baseColor: BasicInfoColors.surfaceBlack,
                    maskColor: BasicInfoColors.overlayDark,
                    radius: 0,
                    interactive: true,
                    cornerDotBuilder: (size, edgeAlignment) =>
                        const DotControl(color: BasicInfoColors.goldAccent),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showShapeSelectionDialog(File tempImage,
      {required VoidCallback onEdit}) {
    String tempShape = _currentShape;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              backgroundColor: BasicInfoColors.surfaceWhite,
              surfaceTintColor: BasicInfoColors.transparent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(BasicInfoStyles.rCard)),
              title: Text(BasicInfoStrings.photoFinalizeTitle,
                  style: GoogleFonts.manrope(
                      fontWeight: FontWeight.w800,
                      color: BasicInfoColors.surfaceBlack,
                      fontSize: BasicInfoStyles.szTitle20)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: BasicInfoStyles.imgUploadSize,
                    height: BasicInfoStyles.imgUploadSize,
                    decoration: BoxDecoration(
                        shape: tempShape == 'circle'
                            ? BoxShape.circle
                            : BoxShape.rectangle,
                        borderRadius: tempShape == 'square'
                            ? BorderRadius.circular(BasicInfoStyles.rCard)
                            : null,
                        image: DecorationImage(
                            image: _getSafeImageProvider(
                                tempImage), // ðŸš€ UPGRADE: Web-Safe
                            fit: BoxFit.cover),
                        border: Border.all(
                            color: BasicInfoColors.goldAccent, width: 3),
                        boxShadow: [
                          BoxShadow(
                              color: BasicInfoColors.surfaceBlack
                                  .withValues(alpha: 0.15),
                              blurRadius: 15,
                              spreadRadius: 2,
                              offset: const Offset(0, 4))
                        ]),
                  ),
                  const SizedBox(height: 24),
                  Text(BasicInfoStrings.photoShapeLabel,
                      style: GoogleFonts.inter(
                          fontSize: BasicInfoStyles.szFieldLabel,
                          fontWeight: FontWeight.w600,
                          color: BasicInfoColors.textGrey700)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildDialogShapeBtn(
                          BasicInfoStrings.photoShapeCircle,
                          "circle",
                          tempShape,
                          (val) => setStateDialog(() => tempShape = val)),
                      const SizedBox(width: 12),
                      _buildDialogShapeBtn(
                          BasicInfoStrings.photoShapeSquare,
                          "square",
                          tempShape,
                          (val) => setStateDialog(() => tempShape = val)),
                    ],
                  )
                ],
              ),
              actionsPadding: BasicInfoStyles.padAll20,
              actions: [
                Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text(BasicInfoStrings.btnCancel,
                          style: TextStyle(
                              color: BasicInfoColors.textGrey600,
                              fontWeight: FontWeight.bold)),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        onEdit();
                      },
                      icon: const Icon(BasicInfoIcons.cropAction,
                          size: 16, color: BasicInfoColors.actionBlue),
                      label: const Text(BasicInfoStrings.btnRecrop,
                          style: TextStyle(
                              color: BasicInfoColors.actionBlue,
                              fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: BasicInfoColors.goldAccent,
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(BasicInfoStyles.rBtn)),
                        padding: BasicInfoStyles.padActionBtn,
                        elevation: 2,
                      ),
                      onPressed: () async {
                        Navigator.pop(context);
                        _updateView(() {
                          _currentShape = tempShape;
                        });
                        await _updateImage(tempImage);
                      },
                      child: const Text(BasicInfoStrings.btnSavePhoto,
                          style: TextStyle(
                              color: BasicInfoColors.surfaceWhite,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showPreviewDialog() {
    if (_selectedImage == null) return;
    showDialog(
      context: context,
      builder: (ctx) => GestureDetector(
        onTap: () => Navigator.pop(ctx),
        child: Container(
          color: BasicInfoColors.overlayDark,
          child: Center(
            child: Hero(
              tag: _dynamicHeroTag, // ðŸš€ UPGRADE: Dynamic Tag
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                    color: BasicInfoColors.surfaceWhite,
                    shape: _currentShape == 'circle'
                        ? BoxShape.circle
                        : BoxShape.rectangle,
                    borderRadius: _currentShape == 'square'
                        ? BorderRadius.circular(BasicInfoStyles.rCard)
                        : null,
                    image: DecorationImage(
                        image: _getSafeImageProvider(
                            _selectedImage!), // ðŸš€ UPGRADE: Web-Safe
                        fit: BoxFit.cover),
                    boxShadow: const [
                      BoxShadow(
                          color: Colors.black45,
                          blurRadius: 30,
                          spreadRadius: 5)
                    ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
