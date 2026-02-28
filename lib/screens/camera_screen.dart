import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/constants.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  /// 카메라 화면을 열고 찍은 사진 File을 반환합니다.
  /// 취소하면 null을 반환합니다.
  static Future<File?> open(BuildContext context) async {
    return await Navigator.push<File?>(
      context,
      MaterialPageRoute(builder: (_) => const CameraScreen()),
    );
  }

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  List<CameraDescription>? _cameras;
  CameraController? _controller;
  bool _isReady = false;
  bool _isTaking = false;
  String? _errorMessage;
  int _selectedCameraIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCameras();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _controller?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera(_selectedCameraIndex);
    }
  }

  Future<void> _initCameras() async {
    try {
      _cameras = await availableCameras();
      if (_cameras == null || _cameras!.isEmpty) {
        setState(() => _errorMessage = '카메라를 찾을 수 없어요.');
        return;
      }
      await _initCamera(0);
    } catch (e) {
      setState(() => _errorMessage = '카메라를 열 수 없어요.\n\n$e');
    }
  }

  Future<void> _initCamera(int index) async {
    final prevCtrl = _controller;
    _controller = null;
    setState(() => _isReady = false);

    await prevCtrl?.dispose();

    if (_cameras == null || index >= _cameras!.length) return;

    final ctrl = CameraController(
      _cameras![index],
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    try {
      await ctrl.initialize();
      if (!mounted) {
        ctrl.dispose();
        return;
      }
      setState(() {
        _controller = ctrl;
        _selectedCameraIndex = index;
        _isReady = true;
      });
    } catch (e) {
      ctrl.dispose();
      setState(() => _errorMessage = '카메라 초기화 실패: $e');
    }
  }

  Future<void> _takePhoto() async {
    if (_controller == null ||
        !_controller!.value.isInitialized ||
        _isTaking) return;

    setState(() => _isTaking = true);
    try {
      final xFile = await _controller!.takePicture();
      if (mounted) {
        Navigator.pop(context, File(xFile.path));
      }
    } catch (e) {
      setState(() => _isTaking = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('사진 찍기 실패: $e',
                style: GoogleFonts.notoSansKr()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _switchCamera() {
    if (_cameras == null || _cameras!.length < 2) return;
    final next = (_selectedCameraIndex + 1) % _cameras!.length;
    _initCamera(next);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 카메라 프리뷰
          if (_isReady && _controller != null)
            Center(
              child: CameraPreview(_controller!),
            )
          else if (_errorMessage != null)
            _buildError()
          else
            _buildLoading(),

          // 상단 닫기 버튼
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // 닫기
                    _circleButton(
                      icon: Icons.close_rounded,
                      onTap: () => Navigator.pop(context, null),
                    ),
                    // 안내 텍스트
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '도구 사진 찍기',
                        style: GoogleFonts.notoSansKr(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    // 카메라 전환 (여러 개일 때)
                    if (_cameras != null && _cameras!.length > 1)
                      _circleButton(
                        icon: Icons.flip_camera_ios_rounded,
                        onTap: _switchCamera,
                      )
                    else
                      const SizedBox(width: 48),
                  ],
                ),
              ),
            ),
          ),

          // 하단 촬영 버튼
          if (_isReady)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 32),
                  child: Center(
                    child: GestureDetector(
                      onTap: _isTaking ? null : _takePhoto,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: _isTaking ? 68 : 76,
                        height: _isTaking ? 68 : 76,
                        decoration: BoxDecoration(
                          color: _isTaking
                              ? Colors.grey
                              : Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.6),
                            width: 4,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        child: _isTaking
                            ? const Padding(
                                padding: EdgeInsets.all(20),
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.camera_rounded,
                                color: Colors.black87,
                                size: 36,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const CircularProgressIndicator(color: Colors.white),
        const SizedBox(height: 16),
        Text(
          '카메라 준비 중...',
          style: GoogleFonts.notoSansKr(
              fontSize: 16, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.no_photography_rounded,
              color: Colors.white54, size: 64),
          const SizedBox(height: 16),
          Text(
            _errorMessage ?? '카메라를 사용할 수 없어요.',
            textAlign: TextAlign.center,
            style: GoogleFonts.notoSansKr(
                fontSize: 16, color: Colors.white70, height: 1.5),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, null),
            icon: const Icon(Icons.arrow_back_rounded),
            label: Text('돌아가기',
                style: GoogleFonts.notoSansKr(fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleButton(
      {required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Colors.black54,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }
}
