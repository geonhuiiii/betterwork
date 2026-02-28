import 'dart:convert';
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../utils/constants.dart';

class VeoService {
  static String get _apiKey => dotenv.env['GEMINI_API_KEY'] ?? '';

  /// VEO로 영상을 생성합니다. 완료될 때까지 폴링합니다.
  /// [onProgress]: 진행 상황 콜백 (0.0 ~ 1.0)
  static Future<String> generateVideo({
    required String prompt,
    void Function(double progress, String message)? onProgress,
  }) async {
    onProgress?.call(0.05, '영상 생성 요청 중...');

    // 1단계: 영상 생성 요청
    final operationName = await _requestVideoGeneration(prompt);
    onProgress?.call(0.15, '영상 만드는 중... (최대 3분 소요)');

    // 2단계: 완료될 때까지 폴링
    final videoUri = await _pollForCompletion(
      operationName: operationName,
      onProgress: onProgress,
    );

    // 3단계: 영상 다운로드
    onProgress?.call(0.90, '영상 다운로드 중...');
    final localPath = await _downloadVideo(videoUri);
    onProgress?.call(1.0, '완료!');

    return localPath;
  }

  static Future<String> _requestVideoGeneration(String prompt) async {
    final url =
        '${ApiEndpoints.geminiBase}/models/${ApiEndpoints.veoModel}:generateVideos?key=$_apiKey';

    // enhancePrompt 제거 - 존재하지 않는 필드로 400 에러 유발
    final body = jsonEncode({
      'prompt': prompt,
      'generationConfig': {
        'aspectRatio': '9:16',
        'numberOfVideos': 1,
        'durationSeconds': 8,
      }
    });

    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: body,
    );

    if (response.statusCode != 200) {
      throw Exception(
          'VEO 생성 요청 실패 [${response.statusCode}]\n'
          '응답: ${response.body}');
    }

    final data = jsonDecode(response.body);
    final name = data['name'] as String?;
    if (name == null) {
      throw Exception(
          'VEO 작업 이름 없음. 전체 응답:\n${jsonEncode(data)}');
    }
    return name;
  }

  static Future<String> _pollForCompletion({
    required String operationName,
    void Function(double progress, String message)? onProgress,
  }) async {
    // operationName 형식에 따라 폴링 URL 구성
    // 예: "models/veo-2.0-generate-001/operations/XXXXX"
    final pollUrl = operationName.startsWith('http')
        ? operationName
        : '${ApiEndpoints.geminiBase}/$operationName?key=$_apiKey';

    final maxAttempts = 60; // 최대 5분 (5초 간격)
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      await Future.delayed(const Duration(seconds: 5));

      final progress = 0.15 + (attempt / maxAttempts) * 0.70;
      final remaining = ((maxAttempts - attempt) * 5 / 60).ceil();
      onProgress?.call(progress, '영상 생성 중... (약 $remaining분 남음)');

      final response = await http.get(Uri.parse(pollUrl));

      if (response.statusCode != 200) {
        // 일시적 오류는 계속 재시도
        continue;
      }

      final data = jsonDecode(response.body);
      final done = data['done'] as bool? ?? false;

      if (!done) continue;

      // 에러 케이스
      final error = data['error'];
      if (error != null) {
        throw Exception(
            'VEO 생성 오류 [${error['code']}]: ${error['message']}');
      }

      // 성공 케이스 - generatedVideos 구조 파싱
      final responseData = data['response'] as Map<String, dynamic>?;
      if (responseData != null) {
        final generatedVideos = responseData['generatedVideos'] as List?;
        if (generatedVideos != null && generatedVideos.isNotEmpty) {
          final videoMap = generatedVideos[0];
          final video = videoMap['video'] as Map<String, dynamic>?;
          if (video != null) {
            final uri = video['uri'] as String?;
            if (uri != null && uri.isNotEmpty) return uri;

            final bytes = video['bytesBase64Encoded'] as String?;
            if (bytes != null && bytes.isNotEmpty) {
              return await _saveBase64Video(bytes);
            }
          }
        }
      }

      throw Exception(
          'VEO 응답에서 영상을 찾을 수 없습니다.\n'
          '전체 응답: ${jsonEncode(data)}');
    }

    throw Exception('VEO 영상 생성 시간 초과 (5분). 다시 시도해주세요.');
  }

  static Future<String> _downloadVideo(String uri) async {
    // 이미 로컬 경로인 경우 (base64로 저장된 파일)
    if (!uri.startsWith('http')) return uri;

    final dir = await getTemporaryDirectory();
    final fileName = 'veo_${DateTime.now().millisecondsSinceEpoch}.mp4';
    final localFile = File('${dir.path}/$fileName');

    // Google API 파일 다운로드: alt=media 필수! (없으면 JSON 메타데이터가 옴)
    final downloadUrl = _buildDownloadUrl(uri);

    final response = await http.get(Uri.parse(downloadUrl));
    if (response.statusCode == 200) {
      // Content-Type이 video인지 확인
      final contentType = response.headers['content-type'] ?? '';
      if (contentType.contains('video') || response.bodyBytes.length > 10000) {
        await localFile.writeAsBytes(response.bodyBytes);
        return localFile.path;
      } else {
        // JSON이 왔다면 에러
        throw Exception(
            '영상 다운로드 실패: 예상치 못한 응답 타입 ($contentType)\n'
            '응답: ${response.body.substring(0, response.body.length.clamp(0, 200))}');
      }
    } else {
      throw Exception(
          '영상 다운로드 실패 [${response.statusCode}]: ${response.body}');
    }
  }

  /// Google API URI에 alt=media와 API key를 붙여 다운로드 URL 생성
  static String _buildDownloadUrl(String uri) {
    final hasKey = uri.contains('key=');
    final hasAltMedia = uri.contains('alt=media');
    final separator = uri.contains('?') ? '&' : '?';

    var url = uri;
    if (!hasAltMedia) url = '$url${separator}alt=media';
    if (!hasKey) url = '$url&key=$_apiKey';
    return url;
  }

  static Future<String> _saveBase64Video(String base64Data) async {
    final dir = await getTemporaryDirectory();
    final fileName = 'veo_${DateTime.now().millisecondsSinceEpoch}.mp4';
    final localFile = File('${dir.path}/$fileName');
    final bytes = base64Decode(base64Data);
    await localFile.writeAsBytes(bytes);
    return localFile.path;
  }
}
