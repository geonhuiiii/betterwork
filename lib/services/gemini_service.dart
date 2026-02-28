import 'dart:convert';
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

class GeminiVeoPrompt {
  final String title;
  final String description;
  final String veoPrompt;

  GeminiVeoPrompt({
    required this.title,
    required this.description,
    required this.veoPrompt,
  });
}

class GeminiService {
  static String get _apiKey => dotenv.env['GEMINI_API_KEY'] ?? '';

  /// 이미지를 분석하고 VEO용 프롬프트 3개를 생성합니다.
  static Future<List<GeminiVeoPrompt>> analyzeAndGeneratePrompts({
    required File imageFile,
    required String workInstruction,
  }) async {
    final imageBytes = await imageFile.readAsBytes();
    final base64Image = base64Encode(imageBytes);
    final mimeType = _getMimeType(imageFile.path);

    final systemPrompt = '''
당신은 경계선 지능(느린학습자)을 위한 업무 교육 영상 전문가입니다.
경계선 지능 대상자는 복잡한 설명보다 반복적이고 시각적인 예시를 통해 더 잘 이해합니다.

아래 이미지는 업무에 사용되는 도구나 물건입니다.
업무 지시: "$workInstruction"

이 도구/물건을 사용하는 업무 장면을 보여주는 짧은 영상(8초) 3개를 위한 VEO 프롬프트를 만들어주세요.

각 영상은:
1. 같은 동작을 반복하되, 도구/물건의 외형(색상, 크기, 모양)을 다양하게 변형해서 보여줍니다
2. 느리고 명확한 동작으로 구성합니다
3. 실제 작업 환경을 배경으로 합니다
4. 각 영상마다 다른 상황/환경/도구 외형으로 같은 동작을 보여줍니다

JSON 형식으로 응답해주세요:
{
  "toolDescription": "도구/물건에 대한 간단한 한국어 설명",
  "prompts": [
    {
      "title": "예시 1 - [짧은 제목]",
      "description": "이 영상에서 보여주는 내용 (한국어, 1~2문장, 쉬운 말)",
      "veoPrompt": "A person [action] with [tool variation 1], slow and clear movements, bright workplace setting, educational demonstration video, 8 seconds loop"
    },
    {
      "title": "예시 2 - [짧은 제목]",
      "description": "이 영상에서 보여주는 내용 (한국어, 1~2문장, 쉬운 말)",
      "veoPrompt": "A person [action] with [tool variation 2, different color/size/style], slow deliberate movements, realistic work environment, educational demonstration video, 8 seconds loop"
    },
    {
      "title": "예시 3 - [짧은 제목]",
      "description": "이 영상에서 보여주는 내용 (한국어, 1~2문장, 쉬운 말)",
      "veoPrompt": "A person [action] with [tool variation 3, another style], slow and methodical movements, professional setting, educational demonstration video, 8 seconds loop"
    }
  ]
}

규칙:
- veoPrompt는 반드시 영어로 작성 (VEO API가 영어 지원)
- title과 description은 반드시 한국어로 작성
- description은 초등학생도 이해할 수 있는 쉬운 말로 작성
- 각 영상의 도구/물건은 색상, 재질, 크기 등이 다르게 묘사
- 동작은 동일하지만 외형 변화로 다양한 상황임을 보여줌
''';

    final url =
        '${ApiEndpoints.geminiBase}/models/${ApiEndpoints.geminiModel}:generateContent?key=$_apiKey';

    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {
              'inline_data': {
                'mime_type': mimeType,
                'data': base64Image,
              }
            },
            {'text': systemPrompt},
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.7,
        'responseMimeType': 'application/json',
      }
    });

    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: body,
    );

    if (response.statusCode != 200) {
      throw Exception('Gemini API 오류: ${response.statusCode}\n${response.body}');
    }

    final data = jsonDecode(response.body);
    final text =
        data['candidates'][0]['content']['parts'][0]['text'] as String;

    // JSON 파싱
    final cleaned = text.replaceAll('```json', '').replaceAll('```', '').trim();
    final parsed = jsonDecode(cleaned);
    final promptList = parsed['prompts'] as List;

    return promptList
        .map((p) => GeminiVeoPrompt(
              title: p['title'] as String,
              description: p['description'] as String,
              veoPrompt: p['veoPrompt'] as String,
            ))
        .toList();
  }

  static String _getMimeType(String path) {
    final ext = path.toLowerCase().split('.').last;
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }
}
