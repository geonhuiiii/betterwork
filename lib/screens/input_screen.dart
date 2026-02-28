import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../utils/constants.dart';
import '../services/gemini_service.dart';
import '../services/veo_service.dart';
import '../models/video_result.dart';
import 'camera_screen.dart';
import 'loading_screen.dart';
import 'result_screen.dart';

class InputScreen extends StatefulWidget {
  const InputScreen({super.key});

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  File? _selectedImage;
  final TextEditingController _instructionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  bool _isProcessing = false;

  bool get _isMacOS => Platform.isMacOS;

  @override
  void dispose() {
    _instructionController.dispose();
    super.dispose();
  }

  // ──────────────── 사진 선택 ────────────────

  /// macOS: 카메라 화면(웹캠) or 파일 선택
  /// Android: image_picker (카메라/갤러리)
  void _showImagePicker() {
    if (_isMacOS) {
      _showMacOSImagePicker();
    } else {
      _showAndroidImagePicker();
    }
  }

  void _showMacOSImagePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '사진 선택',
              style: GoogleFonts.notoSansKr(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _imageSourceButton(
                    icon: Icons.videocam_rounded,
                    label: '웹캠으로 찍기',
                    color: AppColors.primary,
                    onTap: () async {
                      Navigator.pop(context);
                      final file = await CameraScreen.open(context);
                      if (file != null && mounted) {
                        setState(() => _selectedImage = file);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _imageSourceButton(
                    icon: Icons.folder_open_rounded,
                    label: '파일에서 선택',
                    color: AppColors.secondary,
                    onTap: () async {
                      Navigator.pop(context);
                      await _pickFromGallery();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showAndroidImagePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '사진 선택',
              style: GoogleFonts.notoSansKr(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _imageSourceButton(
                    icon: Icons.camera_alt_rounded,
                    label: '카메라',
                    color: AppColors.primary,
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage(ImageSource.camera);
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _imageSourceButton(
                    icon: Icons.photo_library_rounded,
                    label: '갤러리',
                    color: AppColors.secondary,
                    onTap: () {
                      Navigator.pop(context);
                      _pickFromGallery();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _pickFromGallery() async {
    await _pickImage(ImageSource.gallery);
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 85,
      );
      if (picked != null && mounted) {
        setState(() => _selectedImage = File(picked.path));
      }
    } catch (e) {
      if (mounted) _showError('사진을 불러올 수 없어요.\n다시 시도해 주세요.');
    }
  }

  // ──────────────── 영상 생성 ────────────────

  Widget _imageSourceButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.30), width: 2),
        ),
        child: Column(
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.notoSansKr(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _canGenerate =>
      _selectedImage != null &&
      _instructionController.text.trim().isNotEmpty &&
      !_isProcessing;

  Future<void> _startGeneration() async {
    if (!_canGenerate) return;
    setState(() => _isProcessing = true);

    final loadingController = LoadingController();

    if (!mounted) return;
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) =>
            LoadingScreen(controller: loadingController),
        transitionDuration: const Duration(milliseconds: 300),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );

    try {
      loadingController.update(0.05, '도구를 분석하는 중...');
      final prompts = await GeminiService.analyzeAndGeneratePrompts(
        imageFile: _selectedImage!,
        workInstruction: _instructionController.text.trim(),
      );

      loadingController.update(0.15, '영상 계획 완료! 이제 영상을 만들어요...');

      final results = List<VideoResult>.generate(
        prompts.length,
        (i) => VideoResult(
          index: i,
          title: prompts[i].title,
          description: prompts[i].description,
          isLoading: true,
        ),
      );

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => ResultScreen(
            initialResults: results,
            workInstruction: _instructionController.text.trim(),
          ),
          transitionDuration: const Duration(milliseconds: 400),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );

      for (var i = 0; i < prompts.length; i++) {
        try {
          final path = await VeoService.generateVideo(
            prompt: prompts[i].veoPrompt,
            onProgress: (p, msg) {
              loadingController.update(
                0.15 + (i + p) / prompts.length * 0.85,
                '예시 ${i + 1}번: $msg',
              );
            },
          );
          final updated = results[i].copyWith(videoUri: path, isLoading: false);
          results[i] = updated;
          ResultScreen.updateResult(updated);
        } catch (e) {
          final failed = results[i].copyWith(
            isLoading: false,
            errorMessage: e.toString(),
          );
          results[i] = failed;
          ResultScreen.updateResult(failed);
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        _showError('오류가 생겼어요.\n\n${e.toString()}');
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.error_outline_rounded,
                color: AppColors.error, size: 28),
            const SizedBox(width: 8),
            Text('오류',
                style: GoogleFonts.notoSansKr(
                    fontWeight: FontWeight.w700, fontSize: 20)),
          ],
        ),
        content: Text(message,
            style: GoogleFonts.notoSansKr(fontSize: 16, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('확인',
                style: GoogleFonts.notoSansKr(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  // ──────────────── UI ────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: AppColors.textDark, size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          '업무 정보 입력',
          style: GoogleFonts.notoSansKr(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              number: '1',
              color: AppColors.step1,
              icon: _isMacOS
                  ? Icons.videocam_rounded
                  : Icons.camera_alt_rounded,
              title: _isMacOS ? '웹캠으로 사진 찍기' : '도구 사진 찍기',
            ),
            const SizedBox(height: 12),
            _photoSection(),
            const SizedBox(height: 28),
            _sectionHeader(
              number: '2',
              color: AppColors.step2,
              icon: Icons.edit_rounded,
              title: '무엇을 해야 하나요?',
            ),
            const SizedBox(height: 12),
            _instructionInput(),
            const SizedBox(height: 36),

            // 생성 버튼
            SizedBox(
              width: double.infinity,
              height: 68,
              child: ElevatedButton(
                onPressed: _canGenerate ? _startGeneration : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.step3,
                  disabledBackgroundColor: Colors.grey.shade300,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                  elevation: _canGenerate ? 4 : 0,
                  shadowColor: AppColors.step3.withValues(alpha: 0.4),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.play_circle_filled_rounded, size: 32),
                    const SizedBox(width: 10),
                    Text(
                      '영상 만들기',
                      style: GoogleFonts.notoSansKr(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: _canGenerate
                            ? Colors.white
                            : Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            if (!_canGenerate && !_isProcessing)
              Center(
                child: Text(
                  _selectedImage == null &&
                          _instructionController.text.isEmpty
                      ? '사진과 업무 내용을 입력해 주세요'
                      : _selectedImage == null
                          ? (_isMacOS
                              ? '웹캠으로 도구 사진을 찍어 주세요'
                              : '도구 사진을 찍어 주세요')
                          : '무엇을 해야 하는지 적어 주세요',
                  style: GoogleFonts.notoSansKr(
                      fontSize: 15, color: AppColors.textMedium),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader({
    required String number,
    required Color color,
    required IconData icon,
    required String title,
  }) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10)),
          child: Center(
            child: Text(number,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900)),
          ),
        ),
        const SizedBox(width: 12),
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.notoSansKr(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark),
          ),
        ),
      ],
    );
  }

  Widget _photoSection() {
    return GestureDetector(
      onTap: _showImagePicker,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        height: 220,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _selectedImage != null
                ? AppColors.step1
                : Colors.grey.shade300,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: _selectedImage != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(_selectedImage!, fit: BoxFit.cover),
                    Positioned(
                      right: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.edit,
                            color: Colors.white, size: 20),
                      ),
                    ),
                  ],
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _isMacOS
                        ? Icons.videocam_rounded
                        : Icons.add_a_photo_rounded,
                    size: 56,
                    color: AppColors.step1.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isMacOS
                        ? '웹캠으로 찍거나 파일을 선택하세요'
                        : '사진을 찍거나 골라주세요',
                    style: GoogleFonts.notoSansKr(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMedium,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '(도구나 물건 사진)',
                    style: GoogleFonts.notoSansKr(
                        fontSize: 14, color: Colors.grey.shade400),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _instructionInput() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _instructionController.text.isNotEmpty
              ? AppColors.step2
              : Colors.grey.shade300,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _instructionController,
        maxLines: 4,
        style: GoogleFonts.notoSansKr(
            fontSize: 18, color: AppColors.textDark),
        decoration: InputDecoration(
          hintText:
              '예시) 걸레로 바닥을 닦아요\n     컵에 음료를 담아요\n     상자를 포장해요',
          hintStyle: GoogleFonts.notoSansKr(
            fontSize: 16,
            color: Colors.grey.shade400,
            height: 1.6,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(20),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }
}
