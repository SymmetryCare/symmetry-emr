import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_colors.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';

/// True when an upload option holds something to show: a picked/drawn image
/// that is not uploaded yet, or the URL the server gave back.
bool hasUploadedImage(XFile? image, String value) =>
    image != null || isImageUrl(value);

bool isImageUrl(String value) {
  final v = value.trim().toLowerCase();
  return v.startsWith('http://') ||
      v.startsWith('https://') ||
      v.startsWith('blob:') ||
      v.startsWith('data:image');
}

/// Short name for the file under the thumbnail: the last part of a URL or
/// path, without query string.
String uploadedFileName(String value) {
  var v = value.trim();
  final q = v.indexOf('?');
  if (q >= 0) v = v.substring(0, q);
  final slash = v.lastIndexOf(RegExp(r'[/\\]'));
  return slash >= 0 ? v.substring(slash + 1) : v;
}

/// Small picture of an uploaded signature / photo. Reads the bytes of a
/// local [image] once (it is not uploaded until the form is saved), otherwise
/// loads [value] as a network URL.
class UploadedImageThumb extends StatefulWidget {
  const UploadedImageThumb({
    super.key,
    required this.image,
    required this.value,
    this.width = 120,
    this.height = 56,
  });

  final XFile? image;
  final String value;
  final double width;
  final double height;

  @override
  State<UploadedImageThumb> createState() => _UploadedImageThumbState();
}

class _UploadedImageThumbState extends State<UploadedImageThumb> {
  Future<Uint8List>? _bytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant UploadedImageThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.image, widget.image)) _load();
  }

  void _load() {
    _bytes = widget.image?.readAsBytes();
  }

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (_bytes != null) {
      child = FutureBuilder<Uint8List>(
        future: _bytes,
        builder: (context, snap) {
          if (snap.hasData && snap.data!.isNotEmpty) {
            return Image.memory(snap.data!,
                fit: BoxFit.contain, gaplessPlayback: true);
          }
          if (snap.hasError) return _broken();
          return const SizedBox.shrink();
        },
      );
    } else if (isImageUrl(widget.value)) {
      child = CachedNetworkImage(
        imageUrl: widget.value.trim(),
        fit: BoxFit.contain,
        errorWidget: (_, __, ___) => _broken(),
      );
    } else {
      child = _broken();
    }
    return Container(
      width: widget.width,
      height: widget.height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.grey.withValues(alpha: 0.5)),
      ),
      child: child,
    );
  }

  Widget _broken() => const Center(
        child: Icon(Icons.broken_image_outlined,
            size: 20, color: AppColors.grey),
      );
}

/// The box next to an Upload button: "No file Chosen" when empty; once a
/// signature or image is added, its picture and a remove (x) button. The file
/// name is shown on hover only (a squeezed name like "si" said nothing), and
/// the picture shrinks to the room the box gets. Tapping opens [onTap].
class UploadedImageStatusBox extends StatelessWidget {
  const UploadedImageStatusBox({
    super.key,
    required this.image,
    required this.value,
    required this.onTap,
    required this.onRemove,
    this.maxWidth = 280,
    this.emptyPadding,
  });

  final XFile? image;
  final String value;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  final double maxWidth;
  final EdgeInsets? emptyPadding;

  static const double _thumbMax = 160;
  static const double _thumbMin = 64;
  static const double _closeSize = 22;

  @override
  Widget build(BuildContext context) {
    final hasImage = hasUploadedImage(image, value);
    final textStyle =
        FormBuilderTextStyle.normal10style.copyWith(color: AppColors.grey);
    final close = value.isEmpty
        ? null
        : Tooltip(
            message: 'Remove',
            child: InkWell(
              onTap: onRemove,
              customBorder: const CircleBorder(),
              child: const Icon(Icons.close, size: _closeSize),
            ),
          );

    if (!hasImage) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: emptyPadding ??
              const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          constraints: BoxConstraints(maxWidth: maxWidth),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.grey)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(value.isEmpty ? 'No file Chosen' : value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle),
              ),
              if (close != null) ...[const SizedBox(width: 10), close],
            ],
          ),
        ),
      );
    }

    const hPad = 6.0, gap = 6.0;
    return LayoutBuilder(builder: (context, c) {
      final room = (c.hasBoundedWidth ? c.maxWidth : maxWidth)
          .clamp(0.0, maxWidth);
      final thumbW = (room - hPad * 2 - gap - _closeSize - 2)
          .clamp(_thumbMin, _thumbMax);
      final thumbH = (thumbW * 0.45).clamp(36.0, 64.0);
      return Tooltip(
        message: '${uploadedFileName(value)} — click to view',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: hPad, vertical: 6),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.grey)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: UploadedImageThumb(
                      image: image, value: value, width: thumbW, height: thumbH),
                ),
                const SizedBox(width: gap),
                close!,
              ],
            ),
          ),
        ),
      );
    });
  }
}
