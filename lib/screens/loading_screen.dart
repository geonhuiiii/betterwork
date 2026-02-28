import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/constants.dart';

class LoadingController {
  double _progress = 0.0;
  String _message = '준비 중...';
  final List<void Function(double, String)> _listeners = [];

  void update(double progress, String message) {
    _progress = progress.clamp(0.0, 1.0);
    _message = message;
    for (final l in _listeners) {
      l(_progress, _message);
    }
  }

  void addListener(void Function(double, String) listener) {
    _listeners.add(listener);
  }

  void removeListener(void Function(double, String) listener) {
    _listeners.remove(listener);
  }

  double get progress => _progress;
  String get message => _message;
}

class LoadingScreen extends StatefulWidget {
  final LoadingController controller;

  const LoadingScreen({super.key, required this.controller});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late Animation<double> _pulseAnim;

  double _progress = 0.0;
  String _message = '준비 중...';

  final List<String> _tips = [
    '🤔 도구를 분석하고 있어요...',
    '✏️ 영상 계획을 세우고 있어요...',
    '🎬 영상을 만들고 있어요...',
    '🌟 거의 다 됐어요!',
  ];
  int _tipIndex = 0;
  late AnimationController _tipController;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _tipController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() {
            _tipIndex = (_tipIndex + 1) % _tips.length;
          });
          _tipController.reset();
          _tipController.forward();
        }
      });
    _tipController.forward();

    _pulseAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _progress = widget.controller.progress;
    _message = widget.controller.message;

    widget.controller.addListener(_onUpdate);
  }

  void _onUpdate(double progress, String message) {
    if (mounted) {
      setState(() {
        _progress = progress;
        _message = message;
      });
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onUpdate);
    _pulseController.dispose();
    _rotateController.dispose();
    _tipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(canPop: false,
       // 뒤로 가기 방지
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 2),

                // 애니메이션 아이콘
                ScaleTransition(
                  scale: _pulseAnim,
                  child: RotationTransition(
                    turns: _rotateController,
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.step1],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(35),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.35),
                            blurRadius: 25,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.movie_creation_rounded,
                        size: 70,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 40),

                // 제목
                Text(
                  '영상 만드는 중!',
                  style: GoogleFonts.notoSansKr(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 12),

                // 팁 텍스트
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  child: Text(
                    _tips[_tipIndex],
                    key: ValueKey(_tipIndex),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.notoSansKr(
                      fontSize: 17,
                      color: AppColors.textMedium,
                    ),
                  ),
                ),
                const SizedBox(height: 40),

                // 프로그레스 바
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.07),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _message,
                            style: GoogleFonts.notoSansKr(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                          Text(
                            '${(_progress * 100).toInt()}%',
                            style: GoogleFonts.notoSansKr(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: _progress,
                          minHeight: 14,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // 영상 3개 생성 표시
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) {
                    final filled = _progress > (i + 1) / 3;
                    final active = _progress > i / 3 && !filled;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Column(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 400),
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: filled
                                  ? AppColors.success
                                  : active
                                      ? AppColors.primary
                                      : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              filled
                                  ? Icons.check_rounded
                                  : Icons.video_library_rounded,
                              color: filled || active
                                  ? Colors.white
                                  : Colors.grey.shade400,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '예시 ${i + 1}',
                            style: GoogleFonts.notoSansKr(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: filled
                                  ? AppColors.success
                                  : active
                                      ? AppColors.primary
                                      : Colors.grey.shade400,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),

                const Spacer(flex: 3),

                Text(
                  '영상 생성에는 약 3~5분이 걸려요 ☕',
                  style: GoogleFonts.notoSansKr(
                    fontSize: 14,
                    color: Colors.grey.shade400,
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
