import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Image Transformer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const ImageTransformPage(),
    );
  }
}

class ImageTransformPage extends StatefulWidget {
  const ImageTransformPage({super.key});

  @override
  State<ImageTransformPage> createState() => _ImageTransformPageState();
}

class _ImageTransformPageState extends State<ImageTransformPage> {
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();

  // Separate key — wraps ONLY the transformed image, no grid
  final GlobalKey _imageOnlyKey = GlobalKey();

  double _translateX = 0.0;
  double _translateY = 0.0;
  double _scale = 1.0;
  double _rotation = 0.0;

  Future<void> _pickImage() async {
    final XFile? picked =
    await _picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (picked != null) {
      setState(() {
        _imageFile = File(picked.path);
        _translateX = 0;
        _translateY = 0;
        _scale = 1.0;
        _rotation = 0.0;
      });
    }
  }

  Future<void> _saveImage() async {
    if (_imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No image to save!')),
      );
      return;
    }

    try {
      final hasAccess = await Gal.hasAccess(toAlbum: true);
      if (!hasAccess) {
        await Gal.requestAccess(toAlbum: true);
      }

      // Capture ONLY the image widget (no grid)
      final boundary = _imageOnlyKey.currentContext?.findRenderObject()
      as RenderRepaintBoundary?;
      if (boundary == null) return;

      final ui.Image captured = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData =
      await captured.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final Uint8List pngBytes = byteData.buffer.asUint8List();

      final tempDir = await getTemporaryDirectory();
      final filePath =
          '${tempDir.path}/transformed_${DateTime.now().millisecondsSinceEpoch}.png';
      await File(filePath).writeAsBytes(pngBytes);

      await Gal.putImage(filePath, album: 'ImageTransformer');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image saved to gallery!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _resetTransformations() {
    setState(() {
      _translateX = 0;
      _translateY = 0;
      _scale = 1.0;
      _rotation = 0.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF16213E),
        title: const Text(
          'Image Transformer',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white70),
            onPressed: _resetTransformations,
            tooltip: 'Reset',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [

            // Canvas: grid is just visual, image is captured separately
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CustomPaint(
                    painter: GridPainter(),           // grid
                    child: SizedBox.expand(
                      child: _imageFile == null
                          ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.image_outlined,
                                size: 64, color: Colors.white24),
                            SizedBox(height: 12),
                            Text(
                              'Pick an image to start',
                              style: TextStyle(
                                  color: Colors.white38, fontSize: 16),
                            ),
                          ],
                        ),
                      )
                          : RepaintBoundary(
                        key: _imageOnlyKey,     // ← wraps ONLY the image
                        child: Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..translate(_translateX, _translateY)
                            ..rotateZ(_rotation * 3.14159265 / 180)
                            ..scale(_scale),
                          child: Image.file(
                            _imageFile!,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ── Controls ───
            Expanded(
              flex: 6,
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFF16213E),
                  borderRadius:
                  BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionHeader(
                          icon: Icons.open_with, label: 'Translation'),
                      const SizedBox(height: 6),
                      _SliderRow(
                        label: 'X',
                        value: _translateX,
                        min: -200,
                        max: 200,
                        color: Colors.cyanAccent,
                        onChanged: (v) => setState(() => _translateX = v),
                        displayValue: _translateX.toStringAsFixed(0),
                      ),
                      _SliderRow(
                        label: 'Y',
                        value: _translateY,
                        min: -200,
                        max: 200,
                        color: Colors.cyanAccent,
                        onChanged: (v) => setState(() => _translateY = v),
                        displayValue: _translateY.toStringAsFixed(0),
                      ),
                      const SizedBox(height: 14),

                      _SectionHeader(
                          icon: Icons.zoom_in_map, label: 'Scaling'),
                      const SizedBox(height: 6),
                      _SliderRow(
                        label: 'Scale',
                        value: _scale,
                        min: 0.1,
                        max: 4.0,
                        color: Colors.greenAccent,
                        onChanged: (v) => setState(() => _scale = v),
                        displayValue: '${_scale.toStringAsFixed(2)}×',
                      ),
                      const SizedBox(height: 14),

                      _SectionHeader(
                          icon: Icons.rotate_right, label: 'Rotation'),
                      const SizedBox(height: 6),
                      _SliderRow(
                        label: 'Angle',
                        value: _rotation,
                        min: -180,
                        max: 180,
                        color: Colors.orangeAccent,
                        onChanged: (v) => setState(() => _rotation = v),
                        displayValue: '${_rotation.toStringAsFixed(0)}°',
                      ),
                      const SizedBox(height: 24),

                      Row(
                        children: [
                          Expanded(
                            child: _ActionButton(
                              icon: Icons.photo_library,
                              label: 'Pick Image',
                              color: Colors.deepPurpleAccent,
                              onPressed: _pickImage,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _ActionButton(
                              icon: Icons.save_alt,
                              label: 'Save Image',
                              color: Colors.teal,
                              onPressed: _saveImage,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Grid painter ──────

class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Paint()..color = Colors.black);

    final paint = Paint()
      ..color = Colors.white12
      ..strokeWidth = 0.8;

    const spacing = 24.0;
    for (double x = 0; x <= size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    final crossPaint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1.5;
    canvas.drawLine(
        Offset(size.width / 2, 0), Offset(size.width / 2, size.height), crossPaint);
    canvas.drawLine(
        Offset(0, size.height / 2), Offset(size.width, size.height / 2), crossPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Reusable widgets ───────

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String label;
  const _SectionHeader({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.white54),
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w600,
                fontSize: 14,
                letterSpacing: 1)),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final Color color;
  final ValueChanged<double> onChanged;
  final String displayValue;

  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
    required this.displayValue,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 42,
          child: Text(label,
              style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderThemeData(
              activeTrackColor: color,
              inactiveTrackColor: color.withOpacity(0.2),
              thumbColor: color,
              overlayColor: color.withOpacity(0.15),
              trackHeight: 3,
              thumbShape:
              const RoundSliderThumbShape(enabledThumbRadius: 8),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ),
        SizedBox(
          width: 52,
          child: Text(
            displayValue,
            textAlign: TextAlign.right,
            style: TextStyle(
                color: color, fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(icon, size: 20),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      onPressed: onPressed,
    );
  }
}