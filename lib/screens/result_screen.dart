import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/video_result.dart';
import '../utils/constants.dart';
import '../widgets/video_card.dart';
import 'home_screen.dart';

class ResultScreen extends StatefulWidget {
  final List<VideoResult> initialResults;
  final String workInstruction;

  const ResultScreen({
    super.key,
    required this.initialResults,
    required this.workInstruction,
  });

  // 외부에서 결과를 업데이트하는 정적 메서드
  static void updateResult(VideoResult result) {
    _currentState?._updateResult(result);
  }

  static _ResultScreenState? _currentState;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late List<VideoResult> _results;

  @override
  void initState() {
    super.initState();
    _results = List.from(widget.initialResults);
    ResultScreen._currentState = this;
  }

  @override
  void dispose() {
    if (ResultScreen._currentState == this) {
      ResultScreen._currentState = null;
    }
    super.dispose();
  }

  void _updateResult(VideoResult result) {
    if (mounted) {
      setState(() {
        _results[result.index] = result;
      });
    }
  }

  final List<Color> _cardColors = [
    AppColors.step1,
    AppColors.step2,
    AppColors.step3,
  ];

  int get _completedCount =>
      _results.where((r) => r.hasVideo && !r.isLoading).length;
  bool get _allDone => _completedCount == _results.length;
  bool get _anyLoading => _results.any((r) => r.isLoading);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded,
              color: AppColors.textDark, size: 26),
          onPressed: () => _confirmExit(context),
        ),
        title: Text(
          '업무 예시 영상',
          style: GoogleFonts.notoSansKr(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        actions: [
          if (_allDone)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded,
                        color: AppColors.success, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '완료!',
                      style: GoogleFonts.notoSansKr(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // 상단 업무 내용 표시
          Container(
            margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            padding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.25),
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.work_rounded,
                      color: AppColors.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '오늘의 업무',
                        style: GoogleFonts.notoSansKr(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.workInstruction,
                        style: GoogleFonts.notoSansKr(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (_anyLoading)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primary),
                    ),
                  ),
              ],
            ),
          ),

          // 진행 표시
          if (_anyLoading)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  Text(
                    '영상 완성: $_completedCount / ${_results.length}',
                    style: GoogleFonts.notoSansKr(
                      fontSize: 14,
                      color: AppColors.textMedium,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: _completedCount / _results.length,
                        minHeight: 8,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // 영상 카드 목록
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: _results.length,
              itemBuilder: (context, i) {
                return VideoCard(
                  result: _results[i],
                  cardNumber: i + 1,
                  themeColor: _cardColors[i % _cardColors.length],
                );
              },
            ),
          ),

          // 하단 버튼
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                onPressed: () => _goHome(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.textDark,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  elevation: 0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.home_rounded, size: 24),
                    const SizedBox(width: 8),
                    Text(
                      '처음으로',
                      style: GoogleFonts.notoSansKr(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _goHome(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => false,
    );
  }

  void _confirmExit(BuildContext context) {
    if (_anyLoading) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          title: Text(
            '영상 만드는 중이에요',
            style: GoogleFonts.notoSansKr(
                fontWeight: FontWeight.w700, fontSize: 20),
          ),
          content: Text(
            '지금 나가면 영상 만들기가 중단돼요.\n정말 나갈까요?',
            style: GoogleFonts.notoSansKr(fontSize: 16, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                '계속 기다릴게요',
                style: GoogleFonts.notoSansKr(
                  fontSize: 15,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _goHome(context);
              },
              child: Text(
                '나갈게요',
                style: GoogleFonts.notoSansKr(
                  fontSize: 15,
                  color: AppColors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      _goHome(context);
    }
  }
}
