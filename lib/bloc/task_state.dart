import 'package:equatable/equatable.dart';
import '../models/task_model.dart';

enum TaskStatus { initial, loading, success, failure }

class TaskState extends Equatable {
  final TaskStatus status;
  final List<Task> tasks;
  final List<Task> filteredTasks;
  final String searchQuery;
  final String? errorMessage;
  final bool isConnected;
  final bool isSyncing;
  final String? syncMessage;
  final bool hasReachedMax;
  final int currentPage;
  final bool isLoadingMore;

  const TaskState({
    this.status = TaskStatus.initial,
    this.tasks = const [],
    this.filteredTasks = const [],
    this.searchQuery = '',
    this.errorMessage,
    this.isConnected = true,
    this.isSyncing = false,
    this.syncMessage,
    this.hasReachedMax = false,
    this.currentPage = 0,
    this.isLoadingMore = false,
  });

  bool get hasPendingChanges => tasks.any(
        (task) => task.syncStatus != SyncStatus.synced,
      );

  int get pendingChangesCount => tasks
      .where((task) => task.syncStatus != SyncStatus.synced)
      .length;

  TaskState copyWith({
    TaskStatus? status,
    List<Task>? tasks,
    List<Task>? filteredTasks,
    String? searchQuery,
    String? errorMessage,
    bool? isConnected,
    bool? isSyncing,
    String? syncMessage,
    bool clearError = false,
    bool clearSyncMessage = false,
    bool? hasReachedMax,
    int? currentPage,
    bool? isLoadingMore,
  }) {
    return TaskState(
      status: status ?? this.status,
      tasks: tasks ?? this.tasks,
      filteredTasks: filteredTasks ?? this.filteredTasks,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isConnected: isConnected ?? this.isConnected,
      isSyncing: isSyncing ?? this.isSyncing,
      syncMessage: clearSyncMessage ? null : (syncMessage ?? this.syncMessage),
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      currentPage: currentPage ?? this.currentPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }

  @override
  List<Object?> get props => [
        status,
        tasks,
        filteredTasks,
        searchQuery,
        errorMessage,
        isConnected,
        isSyncing,
        syncMessage,
        hasReachedMax,
        currentPage,
        isLoadingMore,
      ];
}
