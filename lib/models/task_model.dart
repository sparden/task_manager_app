import 'package:equatable/equatable.dart';

enum SyncStatus { synced, pendingCreate, pendingUpdate, pendingDelete }

class Task extends Equatable {
  final int? id;
  final String localId;
  final int userId;
  final String title;
  final String? description;
  final bool completed;
  final SyncStatus syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;

  Task({
    this.id,
    required this.localId,
    required this.userId,
    required this.title,
    this.description,
    this.completed = false,
    this.syncStatus = SyncStatus.synced,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  factory Task.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return Task(
      id: json['id'] as int?,
      localId: json['localId'] as String? ?? json['id'].toString(),
      userId: json['userId'] as int? ?? 1,
      title: json['title'] as String,
      description: json['description'] as String?,
      completed: json['completed'] as bool? ?? false,
      syncStatus: SyncStatus.synced,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : now,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : now,
    );
  }

  factory Task.fromDatabase(Map<String, dynamic> map) {
    final now = DateTime.now();
    return Task(
      id: map['id'] as int?,
      localId: map['localId'] as String,
      userId: map['userId'] as int,
      title: map['title'] as String,
      description: map['description'] as String?,
      completed: (map['completed'] as int) == 1,
      syncStatus: SyncStatus.values[map['syncStatus'] as int],
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int)
          : now,
      updatedAt: map['updatedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['updatedAt'] as int)
          : now,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'userId': userId,
      'title': title,
      if (description != null) 'description': description,
      'completed': completed,
    };
  }

  Map<String, dynamic> toDatabase() {
    return {
      'id': id,
      'localId': localId,
      'userId': userId,
      'title': title,
      'description': description,
      'completed': completed ? 1 : 0,
      'syncStatus': syncStatus.index,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
    };
  }

  Task copyWith({
    int? id,
    String? localId,
    int? userId,
    String? title,
    String? description,
    bool? completed,
    SyncStatus? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Task(
      id: id ?? this.id,
      localId: localId ?? this.localId,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      completed: completed ?? this.completed,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [id, localId, userId, title, description, completed, syncStatus, createdAt, updatedAt];

  @override
  String toString() {
    return 'Task(id: $id, localId: $localId, title: $title, description: $description, completed: $completed, syncStatus: $syncStatus, updatedAt: $updatedAt)';
  }
}
