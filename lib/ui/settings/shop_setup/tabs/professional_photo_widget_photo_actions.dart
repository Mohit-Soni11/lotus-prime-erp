part of 'professional_photo_widget.dart';

extension _ProfessionalPhotoWidgetPhotoActions
    on _ProfessionalPhotoUploadSystemState {
  Future<void> _handleImagePick([File? existing]) async {
    if (_isProcessing || _isLocked) return;
    _updateView(() => _isProcessing = true);
    try {
      final original = existing ?? await _logic.pickImageFromGallery();
      if (!mounted || original == null) return;
      if (kIsWeb) {
        _showShapeSelectionDialog(original, onEdit: () => _handleImagePick());
        return;
      }
      final bytes = await original.readAsBytes();
      if (!mounted) return;
      final result = await showDialog<ShopImageResult>(
        context: context,
        barrierDismissible: false,
        builder: (_) => ShopImageCropDialog(
          bytes: bytes,
          isSignature: widget.isSignature,
          initialShape: _currentShape,
          reEditing: existing != null,
        ),
      );
      if (result == null || !mounted) return;
      final file = await _logic.saveCroppedBitmap(result.bytes);
      try {
        if (mounted) await _saveImage(file, result.shape);
      } finally {
        if (_selectedImage?.path != file.path) {
          try {
            await file.delete();
            await file.parent.delete();
          } on FileSystemException {
            // The normal cache cleanup will retry any locked staging files.
          }
        }
      }
    } catch (error) {
      _reportError(error);
    } finally {
      if (mounted) _updateView(() => _isProcessing = false);
    }
  }

  void _reportError(Object error) {
    if (!mounted) return;
    AppFeedback.show(
      context,
      type: AppFeedbackType.error,
      message: error is FileSystemException
          ? 'Cannot read or save this image. Check file access and available storage.'
          : error.toString(),
    );
  }

  Future<void> _saveImage(File? file, String shape) async {
    final save = widget.onImageSaved;
    final saved = save == null ? file : await save(file, shape);
    if (!mounted) return;
    _logic.clearImageCache(_selectedImage);
    _updateView(() {
      _selectedImage = saved;
      _currentShape = shape;
    });
  }

  Future<void> _updateImage(File? file, {String? shape}) async {
    if (_isProcessing) return;
    _updateView(() => _isProcessing = true);
    try {
      await _saveImage(file, shape ?? _currentShape);
    } catch (error) {
      _reportError(error);
    } finally {
      if (mounted) _updateView(() => _isProcessing = false);
    }
  }

  void _showImageOptions() {
    if (_isLocked || _isProcessing) return;
    if (_selectedImage == null) {
      _handleImagePick();
      return;
    }

    showModalBottomSheet(
      isScrollControlled: true,
      context: context,
      backgroundColor: BasicInfoColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
            top: Radius.circular(BasicInfoStyles.rStatusPill)),
      ),
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: BasicInfoStyles.padAll20,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                    width: 40, height: 4, color: BasicInfoColors.borderGrey300),
                const SizedBox(height: 20),
                Text(widget.title,
                    style: const TextStyle(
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
                if (!kIsWeb)
                  _buildOptionTile(
                    icon: BasicInfoIcons.cropAction,
                    label:
                        widget.isSignature ? 'Adjust signature' : 'Adjust logo',
                    color: BasicInfoColors.textDark,
                    onTap: () {
                      Navigator.pop(context);
                      _handleImagePick(_selectedImage);
                    },
                  ),
                _buildOptionTile(
                    icon: BasicInfoIcons.previewEye,
                    label: BasicInfoStrings.photoOptPreview,
                    color: BasicInfoColors.actionBlue,
                    onTap: () {
                      Navigator.pop(context);
                      _showPreviewDialog();
                    }),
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
              title: const Text(BasicInfoStrings.photoFinalizeTitle,
                  style: TextStyle(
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
                                tempImage), // 🚀 UPGRADE: Web-Safe
                            fit: BoxFit.contain),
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
                  const Text(BasicInfoStrings.photoShapeLabel,
                      style: TextStyle(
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
                        await _updateImage(tempImage, shape: tempShape);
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
              tag: _dynamicHeroTag, // 🚀 UPGRADE: Dynamic Tag
              child: Container(
                width:
                    widget.isSignature && _currentShape != 'circle' ? 640 : 300,
                height: 300,
                decoration: BoxDecoration(
                    color: BasicInfoColors.surfaceWhite,
                    shape: _currentShape == 'circle'
                        ? BoxShape.circle
                        : BoxShape.rectangle,
                    borderRadius:
                        widget.isSignature && _currentShape == 'square'
                            ? BorderRadius.circular(BasicInfoStyles.rCard)
                            : null,
                    image: DecorationImage(
                        image: _getSafeImageProvider(
                            _selectedImage!), // 🚀 UPGRADE: Web-Safe
                        fit: BoxFit.contain),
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
