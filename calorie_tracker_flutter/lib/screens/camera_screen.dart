import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/language_provider.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  XFile? _capturedImage;
  Uint8List? _imageBytes;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    // Auto-open camera on launch
    WidgetsBinding.instance.addPostFrameCallback((_) => _takePhoto());
  }

  Future<void> _takePhoto() async {
    setState(() => _isCapturing = true);
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _capturedImage = image;
          _imageBytes = bytes;
        });
      } else {
        // User cancelled camera
        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      debugPrint('Error taking photo: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.read<LanguageProvider>().tr('failed_camera'))),
        );
        // Fallback to gallery
        _pickFromGallery();
      }
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _capturedImage = image;
          _imageBytes = bytes;
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  void _retake() {
    setState(() {
      _capturedImage = null;
      _imageBytes = null;
    });
    _takePhoto();
  }

  void _scan() {
    if (_imageBytes == null) return;
    
    // Start background analysis and pop to home
    final api = context.read<ApiService>();
    api.analyzeFoodInBackground(
      _imageBytes!,
      filename: _capturedImage?.name ?? 'food.jpg',
    );
    
    // Pop back to home
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      body: SafeArea(
        child: _isCapturing
            ? _buildLoadingState(lang)
            : _imageBytes != null
                ? _buildPreview(lang)
                : _buildEmpty(lang),
      ),
    );
  }

  Widget _buildLoadingState(LanguageProvider lang) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: Color(0xFF4CAF50)),
          const SizedBox(height: 16),
          Text(lang.tr('opening_camera'), style: const TextStyle(color: Colors.white54)),
        ],
      ),
    );
  }

  Widget _buildEmpty(LanguageProvider lang) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.camera_alt_outlined, color: Colors.white.withOpacity(0.3), size: 60),
          const SizedBox(height: 16),
          Text(lang.tr('no_photo'), style: TextStyle(color: Colors.white.withOpacity(0.5))),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildActionButton(lang.tr('camera_btn'), _takePhoto),
              const SizedBox(width: 16),
              _buildActionButton(lang.tr('gallery_btn'), _pickFromGallery),
            ],
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.tr('cancel'), style: const TextStyle(color: Colors.white38)),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview(LanguageProvider lang) {
    return Column(
      children: [
        // Top bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.white54),
              ),
              const Spacer(),
              Text(lang.tr('preview'), style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 16)),
              const Spacer(),
              const SizedBox(width: 48),
            ],
          ),
        ),

        // Image preview
        Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.memory(
              _imageBytes!,
              fit: BoxFit.cover,
              width: double.infinity,
            ),
          ).animate().fadeIn(duration: 400.ms).scaleXY(begin: 0.95, end: 1.0),
        ),

        // Action buttons: Retake / Scan
        Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              // Retake button
              Expanded(
                child: GestureDetector(
                  onTap: _retake,
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: Colors.white.withOpacity(0.08),
                      border: Border.all(color: Colors.white.withOpacity(0.15)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.refresh_rounded, color: Colors.white70, size: 22),
                        const SizedBox(width: 8),
                        Text(lang.tr('retake'), style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ).animate().fadeIn(delay: 200.ms).slideX(begin: -0.1),
              ),
              const SizedBox(width: 14),
              // Scan button
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: _scan,
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF4CAF50).withOpacity(0.4),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.document_scanner_rounded, color: Colors.white, size: 22),
                        const SizedBox(width: 8),
                        Text(lang.tr('scan'), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ).animate().fadeIn(delay: 300.ms).slideX(begin: 0.1),
              ),
            ],
          ),
        ),

        // Gallery option
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: TextButton.icon(
            onPressed: _pickFromGallery,
            icon: const Icon(Icons.photo_library_outlined, color: Colors.white38, size: 18),
            label: Text(lang.tr('pick_gallery'), style: const TextStyle(color: Colors.white38, fontSize: 13)),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: const Color(0xFF4CAF50).withOpacity(0.15),
          border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.3)),
        ),
        child: Text(label, style: const TextStyle(color: Color(0xFF4CAF50), fontSize: 15, fontWeight: FontWeight.w600)),
      ),
    );
  }
}
