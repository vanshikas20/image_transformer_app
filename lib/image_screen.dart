import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/rendering.dart';

class ImageScreen extends StatefulWidget {
  @override
  _ImageScreenState createState() => _ImageScreenState();
}

class _ImageScreenState extends State<ImageScreen> {
  File? _image;

  double _scale = 1.0;
  double _rotation = 0.0;
  double _translateX = 0.0;
  double _translateY = 0.0;

  final ImagePicker _picker = ImagePicker();
  final GlobalKey _globalKey = GlobalKey();

  // Pick Image
  Future pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _image = File(picked.path);
      });
    }
  }

  // Save Image
  Future<void> saveImage() async {
    try {
      RenderRepaintBoundary boundary =
      _globalKey.currentContext!.findRenderObject()
      as RenderRepaintBoundary;

      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData =
      await image.toByteData(format: ui.ImageByteFormat.png);

      final pngBytes = byteData!.buffer.asUint8List();

      await Gal.putImageBytes(pngBytes);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Saved to Gallery ✅")),
      );
    } catch (e) {
      print("Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Image Transformations"),
      ),
      body: Column(
        children: [
          //  Image Display Area
          Expanded(
            child: Center(
                child: _image == null
                    ? Text("No Image Selected")
                    : RepaintBoundary(
                  key: _globalKey,
                  child: Stack(
                    children: [
                      // Grid Background
                      CustomPaint(
                        size: Size.infinite,
                        painter: GridPainter(),
                      ),

                      //  Transformed Image
                      Center(
                        child: Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..translate(_translateX, _translateY)
                            ..scale(_scale)
                            ..rotateZ(_rotation),
                          child: Image.file(_image!),
                        ),
                      ),
                    ],
                  ),
                ),
            ),
          ),

          // Buttons (Pick + Save ABOVE sliders)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton(
                onPressed: pickImage,
                child: Text("Pick Image"),
              ),
              ElevatedButton(
                onPressed: _image != null ? saveImage : null,
                child: Text("Save Image"),
              ),
            ],
          ),

          SizedBox(height: 10),

          // 🎚Controls
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // 🔍 Scale
                  Text("Scale"),
                  Slider(
                    value: _scale,
                    min: 0.5,
                    max: 3,
                    onChanged: (val) {
                      setState(() => _scale = val);
                    },
                  ),

                  //  Rotation
                  Text("Rotation"),
                  Slider(
                    value: _rotation,
                    min: -3.14,
                    max: 3.14,
                    onChanged: (val) {
                      setState(() => _rotation = val);
                    },
                  ),

                  // Translate X
                  Text("Translate X"),
                  Slider(
                    value: _translateX,
                    min: -200,
                    max: 200,
                    onChanged: (val) {
                      setState(() => _translateX = val);
                    },
                  ),

                  //  Translate Y
                  Text("Translate Y"),
                  Slider(
                    value: _translateY,
                    min: -200,
                    max: 200,
                    onChanged: (val) {
                      setState(() => _translateY = val);
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 0.5;

    const double gridSize = 25;

    // Vertical lines
    for (double x = 0; x <= size.width; x += gridSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }

    // Horizontal lines
    for (double y = 0; y <= size.height; y += gridSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}