import 'dart:typed_data';

import 'package:crop_your_image/crop_your_image.dart';
import 'package:flutter/material.dart';

import '../../ui.dart';

/// Recadrage 1:1, identique sur iOS et Android.
/// Le cadre reste carré et fixe ; l'image se déplace et se zoome dessous.
class AvatarCropPage extends StatefulWidget {
  final Uint8List imageBytes;

  const AvatarCropPage({super.key, required this.imageBytes});

  @override
  State<AvatarCropPage> createState() => _AvatarCropPageState();
}

class _AvatarCropPageState extends State<AvatarCropPage> {
  final _controller = CropController();
  bool _ready = false;
  bool _cropping = false;

  void _crop() {
    if (!_ready || _cropping) return;
    setState(() => _cropping = true);
    _controller.crop();
  }

  Future<void> _onCropped(CropResult result) async {
    if (!mounted) return;
    switch (result) {
      case CropSuccess(:final croppedImage):
        final confirmed = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => AvatarPreviewPage(imageBytes: croppedImage),
          ),
        );
        if (!mounted) return;
        if (confirmed == true) {
          Navigator.of(context).pop(croppedImage);
        } else {
          setState(() => _cropping = false);
        }
      case CropFailure():
        setState(() => _cropping = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Impossible de recadrer cette photo. Essayez-en une autre.'),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          tr('Recadrer la photo'),
          style: const TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _ready && !_cropping ? _crop : null,
            child: _cropping
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    tr('Suivant'),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _ready ? ReaColors.yellow : Colors.white38,
                    ),
                  ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Crop(
                        image: widget.imageBytes,
                        controller: _controller,
                        onCropped: _onCropped,
                        aspectRatio: 1.0,
                        initialRectBuilder: InitialRectBuilder.withBuilder(
                          (viewportRect, imageRect) => viewportRect,
                        ),
                        interactive: true,
                        fixCropRect: true,
                        withCircleUi: false,
                        maskColor: Colors.black.withValues(alpha: 0.58),
                        baseColor: Colors.black,
                        radius: 0,
                        cornerDotBuilder: (_, _) => const SizedBox.shrink(),
                        progressIndicator: const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: ReaColors.yellow,
                          ),
                        ),
                        onStatusChanged: (status) {
                          if (!mounted) return;
                          if (status == CropStatus.ready && !_ready) {
                            setState(() => _ready = true);
                          }
                        },
                      ),
                      const IgnorePointer(
                        child: CustomPaint(painter: _CropGuidesPainter()),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.pinch_outlined,
                    color: Colors.white70,
                    size: 17,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      tr('Pincez pour zoomer · faites glisser pour déplacer'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.5,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CropGuidesPainter extends CustomPainter {
  const _CropGuidesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final border = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawRect(
      Rect.fromLTWH(0.6, 0.6, size.width - 1.2, size.height - 1.2),
      border,
    );

    final guide = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..strokeWidth = 1;
    for (var i = 1; i < 3; i++) {
      final dx = size.width * i / 3;
      final dy = size.height * i / 3;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), guide);
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), guide);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class AvatarPreviewPage extends StatelessWidget {
  final Uint8List imageBytes;

  const AvatarPreviewPage({super.key, required this.imageBytes});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Screen(
      'Aperçu de la photo',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: ReaColors.yellow.withValues(alpha: 0.8),
                  width: 3,
                ),
              ),
              child: ClipOval(
                child: Image.memory(
                  imageBytes,
                  width: 210,
                  height: 210,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            tr('Votre photo de profil'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: isDark ? ReaColors.white : ReaColors.black,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            tr(
              'Voici le rendu de votre avatar. Vous pourrez la modifier à tout moment.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.45,
              color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
            ),
          ),
        ],
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ReaButton(
            label: tr('Utiliser cette photo'),
            icon: Icons.check_rounded,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(tr('Reprendre le cadrage')),
          ),
        ],
      ),
    );
  }
}
