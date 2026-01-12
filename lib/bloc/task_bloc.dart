import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../models/task_model.dart';
import '../services/api_service.dart';
import '../services/database_service.dart';
import '../services/connectivity_service.dart';
import '../services/sync_service.dart';
import 'task_event.dart';
import 'task_state.dart';

class TaskBloc extends Bloc<TaskEvent, TaskState> {
  final ApiService _apiService;
  final DatabaseService _databaseService;
  final ConnectivityService _connectivityService;
  final SyncService _syncService;
  final Uuid _uuid = const Uuid();

  StreamSubscription<bool>? _connectivitySubscription;

  TaskBloc({
    required ApiService apiService,
    required DatabaseService databaseService,
    required ConnectivityService connectivityService,
    required SyncService syncService,
  })  : _apiService = apiService,
        _databaseService = databaseService,
        _connectivityService = connectivityService,
        _syncService = syncService,
        super(const TaskState()) {
    on<LoadTasks>(_onLoadTasks);
    on<LoadMoreTasks>(_onLoadMoreTasks);
    on<RefreshTasks>(_onRefreshTasks);
    on<ClearAllTasks>(_onClearAllTasks);
    on<AddTask>(_onAddTask);
    on<EditTask>(_onEditTask);
    on<UpdateTask>(_onUpdateTask);
    on<ToggleTaskCompletion>(_onToggleTaskCompletion);
    on<DeleteTask>(_onDeleteTask);
    on<SearchTasks>(_onSearchTasks);
    on<SyncTasks>(_onSyncTasks);
    on<ConnectivityChanged>(_onConnectivityChanged);

    _initConnectivityMonitoring();
  }

  void _initConnectivityMonitoring() {
    _connectivityService.startMonitoring();
    _connectivitySubscription = _connectivityService.connectionStream.listen(
      (isConnected) => add(ConnectivityChanged(isConnected)),
    );
  }

  static const int _pageSize = 20;

  Future<void> _onLoadTasks(LoadTasks event, Emitter<TaskState> emit) async {
    emit(state.copyWith(
      status: TaskStatus.loading,
      clearError: true,
      currentPage: 0,
      hasReachedMax: false,
    ));

    try {
      final isConnected = await _connectivityService.isConnected();
      final result = await _syncService.fetchAndCacheTasks(page: 0, pageSize: _pageSize);

      emit(state.copyWith(
        status: TaskStatus.success,
        tasks: result.tasks,
        filteredTasks: _filterTasks(result.tasks, state.searchQuery),
        isConnected: isConnected,
        hasReachedMax: !result.hasMore,
        currentPage: 0,
      ));
    } catch (e) {
      // Try to load from cache if API fails
      final cachedTasks = await _databaseService.getAllTasks();
      if (cachedTasks.isNotEmpty) {
        emit(state.copyWith(
          status: TaskStatus.success,
          tasks: cachedTasks,
          filteredTasks: _filterTasks(cachedTasks, state.searchQuery),
          errorMessage: 'Loaded from cache. ${e.toString()}',
          isConnected: false,
          hasReachedMax: true,
        ));
      } else {
        emit(state.copyWith(
          status: TaskStatus.failure,
          errorMessage: e.toString(),
        ));
      }
    }
  }

  Future<void> _onLoadMoreTasks(LoadMoreTasks event, Emitter<TaskState> emit) async {
    if (state.hasReachedMax || state.isLoadingMore) return;

    emit(state.copyWith(isLoadingMore: true));

    try {
      final nextPage = state.currentPage + 1;
      final result = await _syncService.fetchAndCacheTasks(page: nextPage, pageSize: _pageSize);

      final allTasks = [...state.tasks, ...result.tasks];

      emit(state.copyWith(
        tasks: allTasks,
        filteredTasks: _filterTasks(allTasks, state.searchQuery),
        hasReachedMax: !result.hasMore,
        currentPage: nextPage,
        isLoadingMore: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoadingMore: false,
        errorMessage: 'Failed to load more tasks: ${e.toString()}',
      ));
    }
  }

  Future<void> _onClearAllTasks(ClearAllTasks event, Emitter<TaskState> emit) async {
    // Clear from database
    await _databaseService.clearAllTasks();

    // Clear from state
    emit(state.copyWith(
      tasks: [],
      filteredTasks: [],
      currentPage: 0,
      hasReachedMax: false,
    ));
  }

  Future<void> _onRefreshTasks(RefreshTasks event, Emitter<TaskState> emit) async {
    try {
      final isConnected = await _connectivityService.isConnected();

      if (isConnected) {
        // First sync pending changes
        if (state.hasPendingChanges) {
          emit(state.copyWith(isSyncing: true));
          await _syncService.syncWithServer();
          emit(state.copyWith(isSyncing: false));
        }

        // Then fetch fresh data (reset to first page)
        final result = await _syncService.fetchAndCacheTasks(page: 0, pageSize: _pageSize);
        emit(state.copyWith(
          status: TaskStatus.success,
          tasks: result.tasks,
          filteredTasks: _filterTasks(result.tasks, state.searchQuery),
          isConnected: true,
          clearError: true,
          hasReachedMax: !result.hasMore,
          currentPage: 0,
        ));
      } else {
        final cachedTasks = await _databaseService.getAllTasks();
        emit(state.copyWith(
          tasks: cachedTasks,
          filteredTasks: _filterTasks(cachedTasks, state.searchQuery),
          errorMessage: 'Offline mode. Pull to refresh when connected.',
          isConnected: false,
          hasReachedMax: true,
        ));
      }
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Refresh failed: ${e.toString()}'));
    }
  }

  Future<void> _onAddTask(AddTask event, Emitter<TaskState> emit) async {
    final localId = _uuid.v4();
    final isConnected = await _connectivityService.isConnected();
    final now = DateTime.now();

    // Create task optimistically
    final newTask = Task(
      localId: localId,
      userId: 1,
      title: event.title,
      description: event.description,
      completed: false,
      syncStatus: isConnected ? SyncStatus.synced : SyncStatus.pendingCreate,
      createdAt: now,
      updatedAt: now,
    );

    // Update UI immediately (optimistic update)
    final updatedTasks = [...state.tasks, newTask];
    emit(state.copyWith(
      tasks: updatedTasks,
      filteredTasks: _filterTasks(updatedTasks, state.searchQuery),
    ));

    // Save to local database
    await _databaseService.insertTask(newTask);

    if (isConnected) {
      try {
        // Sync with server
        final createdTask = await _apiService.createTodo(newTask);
        final syncedTask = newTask.copyWith(
          id: createdTask.id,
          syncStatus: SyncStatus.synced,
        );

        // Update local database with server response
        await _databaseService.updateTask(syncedTask);

        // Update state with synced task
        final tasksWithSynced = state.tasks.map((t) {
          return t.localId == localId ? syncedTask : t;
        }).toList();

        emit(state.copyWith(
          tasks: tasksWithSynced,
          filteredTasks: _filterTasks(tasksWithSynced, state.searchQuery),
        ));
      } catch (e) {
        // Mark as pending if sync fails
        final pendingTask = newTask.copyWith(syncStatus: SyncStatus.pendingCreate);
        await _databaseService.updateTask(pendingTask);

        final tasksWithPending = state.tasks.map((t) {
          return t.localId == localId ? pendingTask : t;
        }).toList();

        emit(state.copyWith(
          tasks: tasksWithPending,
          filteredTasks: _filterTasks(tasksWithPending, state.searchQuery),
          errorMessage: 'Task saved locally. Will sync when online.',
        ));
      }
    }
  }

  Future<void> _onEditTask(EditTask event, Emitter<TaskState> emit) async {
    final updatedTask = event.task.copyWith(
      title: event.title,
      description: event.description,
      updatedAt: DateTime.now(),
    );
    await _handleTaskUpdate(updatedTask, emit);
  }

  Future<void> _onUpdateTask(UpdateTask event, Emitter<TaskState> emit) async {
    await _handleTaskUpdate(event.task, emit);
  }

  Future<void> _onToggleTaskCompletion(
    ToggleTaskCompletion event,
    Emitter<TaskState> emit,
  ) async {
    final updatedTask = event.task.copyWith(completed: !event.task.completed);
    await _handleTaskUpdate(updatedTask, emit);
  }

  Future<void> _handleTaskUpdate(Task updatedTask, Emitter<TaskState> emit) async {
    final isConnected = await _connectivityService.isConnected();

    // Determine sync status
    final syncStatus = isConnected
        ? SyncStatus.synced
        : (updatedTask.id == null ? SyncStatus.pendingCreate : SyncStatus.pendingUpdate);

    final taskWithStatus = updatedTask.copyWith(syncStatus: syncStatus);

    // Optimistic update
    final updatedTasks = state.tasks.map((t) {
      return t.localId == taskWithStatus.localId ? taskWithStatus : t;
    }).toList();

    emit(state.copyWith(
      tasks: updatedTasks,
      filteredTasks: _filterTasks(updatedTasks, state.searchQuery),
    ));

    // Update local database
    await _databaseService.updateTask(taskWithStatus);

    if (isConnected && updatedTask.id != null) {
      try {
        await _apiService.updateTodo(taskWithStatus);
        final syncedTask = taskWithStatus.copyWith(syncStatus: SyncStatus.synced);
        await _databaseService.updateTask(syncedTask);

        final tasksWithSynced = state.tasks.map((t) {
          return t.localId == syncedTask.localId ? syncedTask : t;
        }).toList();

        emit(state.copyWith(
          tasks: tasksWithSynced,
          filteredTasks: _filterTasks(tasksWithSynced, state.searchQuery),
        ));
      } catch (e) {
        final pendingTask = taskWithStatus.copyWith(syncStatus: SyncStatus.pendingUpdate);
        await _databaseService.updateTask(pendingTask);
        emit(state.copyWith(
          errorMessage: 'Update saved locally. Will sync when online.',
        ));
      }
    }
  }

  Future<void> _onDeleteTask(DeleteTask event, Emitter<TaskState> emit) async {
    final isConnected = await _connectivityService.isConnected();

    // Optimistic delete - remove from UI immediately
    final updatedTasks = state.tasks.where((t) => t.localId != event.task.localId).toList();
    emit(state.copyWith(
      tasks: updatedTasks,
      filteredTasks: _filterTasks(updatedTasks, state.searchQuery),
    ));

    if (isConnected && event.task.id != null) {
      try {
        await _apiService.deleteTodo(event.task.id!);
        await _databaseService.deleteTask(event.task.localId);
      } catch (e) {
        // Mark for deletion on sync
        await _databaseService.markTaskForDeletion(event.task.localId);
        emit(state.copyWith(
          errorMessage: 'Delete queued. Will sync when online.',
        ));
      }
    } else if (event.task.syncStatus == SyncStatus.pendingCreate) {
      // If never synced, just delete locally
      await _databaseService.deleteTask(event.task.localId);
    } else {
      // Mark for deletion when online
      await _databaseService.markTaskForDeletion(event.task.localId);
    }
  }

  void _onSearchTasks(SearchTasks event, Emitter<TaskState> emit) {
    emit(state.copyWith(
      searchQuery: event.query,
      filteredTasks: _filterTasks(state.tasks, event.query),
    ));
  }

  Future<void> _onSyncTasks(SyncTasks event, Emitter<TaskState> emit) async {
    if (state.isSyncing) return;

    emit(state.copyWith(isSyncing: true, clearSyncMessage: true));

    final result = await _syncService.syncWithServer();

    // Reload from local database to get updated sync statuses
    // (don't fetch from API as mock APIs don't persist our changes)
    final localTasks = await _databaseService.getAllTasks();

    emit(state.copyWith(
      isSyncing: false,
      syncMessage: result.message,
      tasks: localTasks,
      filteredTasks: _filterTasks(localTasks, state.searchQuery),
    ));
  }

  void _onConnectivityChanged(ConnectivityChanged event, Emitter<TaskState> emit) {
    emit(state.copyWith(isConnected: event.isConnected));

    if (event.isConnected && state.hasPendingChanges) {
      // Auto-sync when connection is restored
      add(const SyncTasks());
    }
  }

  List<Task> _filterTasks(List<Task> tasks, String query) {
    if (query.isEmpty) return tasks;
    return tasks.where((task) {
      return task.title.toLowerCase().contains(query.toLowerCase());
    }).toList();
  }

  @override
  Future<void> close() {
    _connectivitySubscription?.cancel();
    _connectivityService.dispose();
    return super.close();
  }
}
