import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:share_plus/share_plus.dart';
import '../models/video_result.dart';
import '../utils/constants.dart';

// Android 전용 import - 조건부로 동작
// saver_gallery는 macOS를 지원하지 않아 path_provider로 대체
import 'package:saver_gallery/saver_gallery.dart'
    if (dart.library.io) 'package:saver_gallery/saver_gallery.dart';

class VideoCard extends StatefulWidget {
  final VideoResult result;
  final int cardNumber;
  final Color themeColor;

  const VideoCard({
    super.key,
    required this.result,
    required this.cardNumber,
    required this.themeColor,
  });

  @override
  State<VideoCard> createState() => _VideoCardState();
}

class _VideoCardState extends State<VideoCard> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _isSaving = false;
  bool _savedSuccessfully = false;

  @override
  void initState() {
    super.initState();
    if (widget.result.hasVideo && !widget.result.isLoading) {
      _initVideo();
    }
  }

  @override
  void didUpdateWidget(VideoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.result.hasVideo &&
        !widget.result.isLoading &&
        !_isInitialized) {
      _initVideo();
    }
  }

  Future<void> _initVideo() async {
    final path = widget.result.displayPath;
    try {
      late VideoPlayerController ctrl;
      if (path.startsWith('http')) {
        ctrl = VideoPlayerController.networkUrl(Uri.parse(path));
      } else {
        ctrl = VideoPlayerController.file(File(path));
      }
      await ctrl.initialize();
      ctrl.setLooping(true);
      if (mounted) {
        setState(() {
          _controller = ctrl;
          _isInitialized = true;
        });
      } else {
        ctrl.dispose();
      }
    } catch (e) {
      debugPrint('Video init error: $e');
    }
  }

  void _togglePlay() {
    if (_controller == null) return;
    setState(() {
      if (_controller!.value.isPlaying) {
        _controller!.pause();
      } else {
        _controller!.play();
      }
    });
  }

  Future<void> _saveVideo() async {
    if (_isSaving || widget.result.displayPath.isEmpty) return;
    setState(() => _isSaving = true);

    try {
      final srcPath = widget.result.displayPath;
      if (srcPath.startsWith('http')) {
        _showMessage('공유 버튼으로 저장하세요.', isError: false);
        setState(() => _isSaving = false);
        return;
      }

      if (Platform.isMacOS) {
        // macOS: ~/Downloads 폴더에 저장
        await _saveToDownloads(srcPath);
      } else {
        // Android: 갤러리에 저장
        await _saveToGallery(srcPath);
      }
    } catch (e) {
      _showMessage('저장 중 오류가 생겼어요.', isError: true);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _saveToDownloads(String srcPath) async {
    final downloadsDir = await getDownloadsDirectory();
    if (downloadsDir == null) {
      _showMessage('다운로드 폴더를 찾을 수 없어요.', isError: true);
      return;
    }

    final fileName =
        '일배워요_예시${widget.cardNumber}_${DateTime.now().millisecondsSinceEpoch}.mp4';
    final destPath = '${downloadsDir.path}/$fileName';

    await File(srcPath).copy(destPath);

    setState(() => _savedSuccessfully = true);
    _showMessage('다운로드 폴더에 저장됐어요! 📁', isError: false);
  }

  Future<void> _saveToGallery(String srcPath) async {
    final fileName =
        '일배워요_예시${widget.cardNumber}_${DateTime.now().millisecondsSinceEpoch}.mp4';

    final result = await SaverGallery.saveFile(
      filePath: srcPath,
      fileName: fileName,
      androidRelativePath: 'Movies/일배워요',
      skipIfExists: false,
    );

    if (result.isSuccess) {
      setState(() => _savedSuccessfully = true);
      _showMessage('갤러리에 저장됐어요! 📱', isError: false);
    } else {
      _showMessage('저장하지 못했어요. 다시 해주세요.', isError: true);
    }
  }

  Future<void> _shareVideo() async {
    final path = widget.result.displayPath;
    if (path.isEmpty) return;

    try {
      if (path.startsWith('http')) {
        await SharePlus.instance.share(ShareParams(
          text: '업무 예시 영상 ${widget.cardNumber}번: $path',
          subject: '일배워요 - 예시 ${widget.cardNumber}번',
        ));
      } else {
        await SharePlus.instance.share(ShareParams(
          files: [XFile(path)],
          text: '일배워요 - 예시 ${widget.cardNumber}번 업무 영상이에요!',
        ));
      }
    } catch (e) {
      _showMessage('공유하지 못했어요. 다시 해주세요.', isError: true);
    }
  }

  void _showMessage(String message, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.notoSansKr(fontSize: 15)),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: widget.themeColor.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(
          color: widget.themeColor.withValues(alpha: 0.20),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 헤더
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                      color: widget.themeColor,
                      borderRadius: BorderRadius.circular(10)),
                  child: Center(
                    child: Text(
                      '${widget.cardNumber}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.result.title,
                    style: GoogleFonts.notoSansKr(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark),
                  ),
                ),
              ],
            ),
          ),

          // 영상 영역
          _buildVideoArea(),

          // 설명
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              widget.result.description,
              style: GoogleFonts.notoSansKr(
                  fontSize: 15, color: AppColors.textMedium, height: 1.5),
            ),
          ),

          // 버튼 영역
          if (widget.result.hasVideo && !widget.result.isLoading)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: _actionButton(
                      icon: _savedSuccessfully
                          ? Icons.check_circle_rounded
                          : Icons.save_alt_rounded,
                      label: _savedSuccessfully
                          ? '저장됨!'
                          : (Platform.isMacOS ? 'Downloads 저장' : '저장하기'),
                      color: _savedSuccessfully
                          ? AppColors.success
                          : AppColors.primary,
                      onTap: _isSaving ? null : _saveVideo,
                      isLoading: _isSaving,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _actionButton(
                      icon: Icons.share_rounded,
                      label: '공유하기',
                      color: AppColors.secondary,
                      onTap: _shareVideo,
                    ),
                  ),
                ],
              ),
            ),
          if (widget.result.isLoading || !widget.result.hasVideo)
            const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildVideoArea() {
    if (widget.result.isLoading) {
      return Container(
        height: 200,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor:
                  AlwaysStoppedAnimation<Color>(widget.themeColor),
              strokeWidth: 3,
            ),
            const SizedBox(height: 12),
            Text('영상 만드는 중...',
                style: GoogleFonts.notoSansKr(
                    fontSize: 14, color: AppColors.textMedium)),
          ],
        ),
      );
    }

    if (widget.result.errorMessage != null) {
      return Container(
        height: 160,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded,
                color: AppColors.error, size: 40),
            const SizedBox(height: 8),
            Text('영상을 만들지 못했어요',
                style: GoogleFonts.notoSansKr(
                    fontSize: 14,
                    color: AppColors.error,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      );
    }

    if (_isInitialized && _controller != null) {
      return GestureDetector(
        onTap: _togglePlay,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16), color: Colors.black),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: _controller!.value.aspectRatio,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  VideoPlayer(_controller!),
                  AnimatedOpacity(
                    opacity: _controller!.value.isPlaying ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(32)),
                      child: const Icon(Icons.play_arrow_rounded,
                          color: Colors.white, size: 40),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 180,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16)),
      child: const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback? onTap,
    bool isLoading = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border:
              Border.all(color: color.withValues(alpha: 0.30), width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading)
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(color)),
              )
            else
              Icon(icon, color: color, size: 20),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: GoogleFonts.notoSansKr(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
