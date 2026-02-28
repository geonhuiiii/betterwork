class VideoResult {
  final int index;
  final String title;
  final String description;
  final String? videoUri;    // 원격 URL
  final String? localPath;   // 로컬 저장 경로
  final bool isLoading;
  final String? errorMessage;

  VideoResult({
    required this.index,
    required this.title,
    required this.description,
    this.videoUri,
    this.localPath,
    this.isLoading = false,
    this.errorMessage,
  });

  VideoResult copyWith({
    String? videoUri,
    String? localPath,
    bool? isLoading,
    String? errorMessage,
  }) {
    return VideoResult(
      index: index,
      title: title,
      description: description,
      videoUri: videoUri ?? this.videoUri,
      localPath: localPath ?? this.localPath,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  bool get hasVideo => videoUri != null || localPath != null;
  String get displayPath => localPath ?? videoUri ?? '';
}
