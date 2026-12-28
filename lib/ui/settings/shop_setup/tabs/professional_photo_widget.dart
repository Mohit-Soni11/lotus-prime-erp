// -----------------------------------------------------------------------------
// FILE: professional_photo_widget.dart
// TYPE: Presentation Layer (UI Component)
// AUTHOR: Senior UI/UX Engineer & System Architect
// DESCRIPTION: 🚀 UPGRADED: Fixed Platform crashes on Web. Added unique
//              dynamic Hero Tags. Added Web-safe Blob Image Provider.
// -----------------------------------------------------------------------------

import 'dart:io';
import 'package:flutter/foundation.dart'; // 🚀 UPGRADE: For kIsWeb
import 'package:flutter/material.dart';
import 'shop_image_crop_dialog.dart';

// NOTE: Adjust paths according to your actual folder structure
import '../../../../logic/setting/shop_setup/tabs/basic_info/photo_logic.dart';
import '../../../../theme/settings/shop_setup/tabs/basic_info_tab/basic_info_theme.dart';
import 'package:lotus_erp/core/feedback/app_feedback.dart';
part 'professional_photo_widget_photo_actions.dart';

class ProfessionalPhotoUploadSystem extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String defaultShape;
  final String? initialImagePath;
  final String heroTag;
  final Future<File?> Function(File?, String)? onImageSaved;
  final bool isSignature;
  final bool isInitiallyLocked;

  const ProfessionalPhotoUploadSystem({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.defaultShape,
    this.initialImagePath,
    required this.heroTag,
    this.onImageSaved,
    this.isSignature = false,
    this.isInitiallyLocked = true,
  });

  @override
  State<ProfessionalPhotoUploadSystem> createState() =>
      _ProfessionalPhotoUploadSystemState();
}

class _ProfessionalPhotoUploadSystemState
    extends State<ProfessionalPhotoUploadSystem> {
  void _updateView(VoidCallback change) => setState(change);

  final PhotoUploadLogic _logic = PhotoUploadLogic();

  File? _selectedImage;
  late String _currentShape;
  late bool _isLocked;
  bool _isProcessing = false;

  // 🚀 UPGRADE: Dynamic Hero Tag to prevent collisions
  late String _dynamicHeroTag;

  @override
  void initState() {
    super.initState();
    _currentShape = widget.defaultShape;
    _isLocked = widget.isInitiallyLocked;
    final initialPath = widget.initialImagePath?.trim() ?? '';
    if (!kIsWeb && initialPath.isNotEmpty) {
      final file = File(initialPath);
      if (file.existsSync()) _selectedImage = file;
    }

    // Appending a unique identifier to prevent Hero animation crashes
    _dynamicHeroTag = "${widget.heroTag}_${UniqueKey().toString()}";
  }

  // 🚀 UPGRADE: Web-Safe Image Provider
  // XFile returns a blob URL on the web, which FileImage cannot read.
  ImageProvider _getSafeImageProvider(File file) {
    if (kIsWeb) {
      return NetworkImage(file.path);
    }
    return FileImage(file);
  }

  @override
  Widget build(BuildContext context) {
    bool hasImage = _selectedImage != null;
    final width = widget.isSignature && _currentShape != 'circle'
        ? 300.0
        : BasicInfoStyles.imgUploadSize;

    return Container(
      padding: BasicInfoStyles.padAll24,
      decoration: BasicInfoStyles.cardDecoration,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: BasicInfoColors.goldAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(widget.icon,
                    size: 22, color: BasicInfoColors.goldAccent),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.title,
                        style: const TextStyle(
                            fontSize: BasicInfoStyles.szSectionTitle,
                            fontWeight: FontWeight.w800,
                            color: BasicInfoColors.textDark)),
                    const SizedBox(height: 2),
                    Text(widget.subtitle,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: BasicInfoColors.textGrey600)),
                  ],
                ),
              ),
              InkWell(
                borderRadius:
                    BorderRadius.circular(BasicInfoStyles.rStatusPill),
                onTap: _isProcessing
                    ? null
                    : () => setState(() => _isLocked = !_isLocked),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                      color: _isLocked
                          ? BasicInfoColors.bgGrey100
                          : BasicInfoColors.goldAccent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                          color: _isLocked
                              ? BasicInfoColors.borderGrey300
                              : BasicInfoColors.goldAccent
                                  .withValues(alpha: 0.3))),
                  child: Row(
                    children: [
                      Icon(
                          _isLocked
                              ? BasicInfoIcons.lock
                              : BasicInfoIcons.unlock,
                          size: 16,
                          color: _isLocked
                              ? BasicInfoColors.textGrey600
                              : BasicInfoColors.goldAccent),
                      const SizedBox(width: 6),
                      Text(
                        _isLocked
                            ? BasicInfoStrings.lblLocked
                            : BasicInfoStrings.lblEdit,
                        style: TextStyle(
                            fontSize: BasicInfoStyles.szFieldLabel,
                            fontWeight: FontWeight.bold,
                            color: _isLocked
                                ? BasicInfoColors.textGrey600
                                : BasicInfoColors.goldAccent),
                      ),
                    ],
                  ),
                ),
              )
            ],
          ),
          const Divider(height: 36, color: BasicInfoColors.borderLight),
          Stack(
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: (_isLocked && !hasImage) ? 0.6 : 1.0,
                child: Hero(
                  tag: _dynamicHeroTag, // 🚀 UPGRADE: Dynamic Tag
                  child: Container(
                    width: width,
                    height: BasicInfoStyles.imgUploadSize,
                    decoration: BoxDecoration(
                        color: hasImage
                            ? Colors.white
                            : BasicInfoColors.imgPlaceholderBg,
                        shape: _currentShape == "circle"
                            ? BoxShape.circle
                            : BoxShape.rectangle,
                        borderRadius: _currentShape == "square" &&
                                (widget.isSignature || !hasImage)
                            ? BorderRadius.circular(BasicInfoStyles.rCard)
                            : null,
                        border: Border.all(
                            color: BasicInfoColors.borderLight, width: 2),
                        image: hasImage
                            ? DecorationImage(
                                image: _getSafeImageProvider(
                                    _selectedImage!), // 🚀 UPGRADE: Web-Safe
                                fit: BoxFit.contain)
                            : null,
                        boxShadow: hasImage && !_isLocked
                            ? [
                                BoxShadow(
                                    color: BasicInfoColors.surfaceBlack
                                        .withValues(alpha: 0.08),
                                    blurRadius: 15,
                                    offset: const Offset(0, 5))
                              ]
                            : null),
                    child: !hasImage
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(BasicInfoIcons.placeholderImg,
                                  size: 36, color: BasicInfoColors.textHint),
                              SizedBox(height: 8),
                              Text(BasicInfoStrings.lblNoPhoto,
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: BasicInfoColors.textHint))
                            ],
                          )
                        : null,
                  ),
                ),
              ),
              if (_isProcessing && (ModalRoute.isCurrentOf(context) ?? true))
                Container(
                  width: width,
                  height: BasicInfoStyles.imgUploadSize,
                  decoration: BoxDecoration(
                    color: BasicInfoColors.surfaceWhite.withValues(alpha: 0.5),
                    shape: _currentShape == "circle"
                        ? BoxShape.circle
                        : BoxShape.rectangle,
                    borderRadius: _currentShape == "square" &&
                            (widget.isSignature || !hasImage)
                        ? BorderRadius.circular(BasicInfoStyles.rCard)
                        : null,
                  ),
                  child: const Center(
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: BasicInfoColors.goldAccent)),
                )
            ],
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
                          onPressed: _isProcessing ? null : _showImageOptions,
                          icon: Icon(
                              hasImage
                                  ? BasicInfoIcons.edit
                                  : BasicInfoIcons.addPhoto,
                              size: 18,
                              color: BasicInfoColors.surfaceWhite),
                          label: Text(
                              hasImage
                                  ? BasicInfoStrings.btnManagePhoto
                                  : BasicInfoStrings.btnUploadPhoto,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: BasicInfoStyles.szFieldText)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: BasicInfoColors.goldAccent,
                            foregroundColor: BasicInfoColors.surfaceWhite,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    BasicInfoStyles.rInputRadius)),
                            elevation: 2,
                            shadowColor: BasicInfoColors.goldAccent
                                .withValues(alpha: 0.4),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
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
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(label,
          style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: BasicInfoColors.textBlack87,
              fontSize: BasicInfoStyles.szFieldText)),
      trailing: const Icon(BasicInfoIcons.arrowForwardIos,
          size: 16, color: BasicInfoColors.textGrey500),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  Widget _buildDialogShapeBtn(String label, String value,
      String currentGroupValue, Function(String) onShapeChanged) {
    bool isSelected = currentGroupValue == value;
    return InkWell(
      onTap: () => onShapeChanged(value),
      borderRadius: BorderRadius.circular(BasicInfoStyles.rBtn),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: BasicInfoStyles.padDialogOption,
        decoration: BoxDecoration(
          color: isSelected
              ? BasicInfoColors.goldAccent.withValues(alpha: 0.1)
              : BasicInfoColors.bgGrey50,
          border: Border.all(
              color: isSelected
                  ? BasicInfoColors.goldAccent
                  : BasicInfoColors.borderGrey300,
              width: isSelected ? 1.5 : 1),
          borderRadius: BorderRadius.circular(BasicInfoStyles.rBtn),
        ),
        child: Row(
          children: [
            Icon(
                isSelected
                    ? BasicInfoIcons.radioChecked
                    : BasicInfoIcons.radioUnchecked,
                size: 18,
                color: isSelected
                    ? BasicInfoColors.goldAccent
                    : BasicInfoColors.textGrey500),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: BasicInfoStyles.szFieldLabel,
                    color: isSelected
                        ? BasicInfoColors.textDark
                        : BasicInfoColors.textGrey600)),
          ],
        ),
      ),
    );
  }
}
