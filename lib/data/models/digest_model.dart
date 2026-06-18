class DigestModel {
  final int? id;
  final String title;
  final String content;
  final DateTime createdAt;
  final int syncStatus;
  final int? localId;
  final String? operation;
  final DateTime? updatedAt;

  DigestModel({
    this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    this.syncStatus = 0,
    this.localId,
    this.operation,
    this.updatedAt,
  });

  factory DigestModel.fromJson(Map<String, dynamic> json) {
    return DigestModel(
      id: json['id'],
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      createdAt: DateTime.parse(json['created_at'] ?? json['createdAt'] ?? DateTime.now().toIso8601String()),
      syncStatus: json['syncStatus'] ?? 1,
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at']) 
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'syncStatus': syncStatus,
      'localId': localId,
      'operation': operation,
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'server_id': id,
      'title': title,
      'content': content,
      'created_at': createdAt.toIso8601String(),
      'sync_status': syncStatus,
      'operation': operation,
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory DigestModel.fromMap(Map<String, dynamic> map) {
    return DigestModel(
      id: map['server_id'],
      localId: map['local_id'],
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      createdAt: DateTime.parse(map['created_at'] ?? DateTime.now().toIso8601String()),
      syncStatus: map['sync_status'] ?? 0,
      operation: map['operation'],
      updatedAt: map['updated_at'] != null 
          ? DateTime.parse(map['updated_at']) 
          : null,
    );
  }

  DigestModel copyWith({
    int? id,
    String? title,
    String? content,
    DateTime? createdAt,
    int? syncStatus,
    int? localId,
    String? operation,
    DateTime? updatedAt,
  }) {
    return DigestModel(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
      localId: localId ?? this.localId,
      operation: operation ?? this.operation,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}