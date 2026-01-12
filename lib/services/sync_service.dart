import '../models/task_model.dart';
import 'api_service.dart';
import 'database_service.dart';
import 'connectivity_service.dart';

class SyncService {
  final ApiService _apiService;
  final DatabaseService _databaseService;
  final ConnectivityService _connectivityService;

  SyncService({
    required ApiService apiService,
    required DatabaseService databaseService,
    required ConnectivityService connectivityService,
  })  : _apiService = apiService,
        _databaseService = databaseService,
        _connectivityService = connectivityService;

  Future<SyncResult> syncWithServer() async {
    final isConnected = await _connectivityService.isConnected();
    if (!isConnected) {
      return SyncResult(
        success: false,
        message: 'No internet connection',
        syncedCount: 0,
      );
    }

    int syncedCount = 0;
    final List<String> errors = [];

    try {
      final pendingTasks = await _databaseService.getPendingTasks();

      for (final task in pendingTasks) {
        try {
          switch (task.syncStatus) {
            case SyncStatus.pendingCreate:
              final createdTask = await _apiService.createTodo(task);
              await _databaseService.updateTask(
                task.copyWith(
                  id: createdTask.id,
                  syncStatus: SyncStatus.synced,
                ),
              );
              syncedCount++;
              break;

            case SyncStatus.pendingUpdate:
              if (task.id != null) {
                await _apiService.updateTodo(task);
                await _databaseService.updateTask(
                  task.copyWith(syncStatus: SyncStatus.synced),
                );
                syncedCount++;
              }
              break;

            case SyncStatus.pendingDelete:
              if (task.id != null) {
                await _apiService.deleteTodo(task.id!);
              }
              await _databaseService.deleteTask(task.localId);
              syncedCount++;
              break;

            case SyncStatus.synced:
              break;
          }
        } catch (e) {
          errors.add('Failed to sync task "${task.title}": $e');
        }
      }

      String message;
      if (errors.isNotEmpty) {
        message = 'Synced $syncedCount tasks with ${errors.length} errors';
      } else if (syncedCount == 0) {
        message = 'All tasks are already synced';
      } else {
        message = 'Synced $syncedCount ${syncedCount == 1 ? 'task' : 'tasks'} successfully';
      }

      return SyncResult(
        success: errors.isEmpty,
        message: message,
        syncedCount: syncedCount,
        errors: errors,
      );
    } catch (e) {
      return SyncResult(
        success: false,
        message: 'Sync failed: $e',
        syncedCount: syncedCount,
        errors: [e.toString()],
      );
    }
  }

  Future<FetchResult> fetchAndCacheTasks({int page = 0, int pageSize = 20}) async {
    final isConnected = await _connectivityService.isConnected();
    final start = page * pageSize;

    if (isConnected) {
      try {
        final remoteTasks = await _apiService.getTodos(start: start, limit: pageSize);
        final hasMore = remoteTasks.length == pageSize;

        // Cache remote tasks (but don't overwrite pending ones)
        for (final task in remoteTasks) {
          final existingTask = await _databaseService.getTaskByLocalId(task.localId);
          if (existingTask == null || existingTask.syncStatus == SyncStatus.synced) {
            await _databaseService.insertTask(task);
          }
        }

        return FetchResult(
          tasks: remoteTasks,
          hasMore: hasMore,
          fromCache: false,
        );
      } catch (e) {
        // If API fails, return cached tasks
        final cachedTasks = await _databaseService.getAllTasks();
        return FetchResult(
          tasks: cachedTasks,
          hasMore: false,
          fromCache: true,
        );
      }
    } else {
      // Offline: return cached tasks
      final cachedTasks = await _databaseService.getAllTasks();
      return FetchResult(
        tasks: cachedTasks,
        hasMore: false,
        fromCache: true,
      );
    }
  }
}

class FetchResult {
  final List<Task> tasks;
  final bool hasMore;
  final bool fromCache;

  FetchResult({
    required this.tasks,
    required this.hasMore,
    required this.fromCache,
  });
}

class SyncResult {
  final bool success;
  final String message;
  final int syncedCount;
  final List<String> errors;

  SyncResult({
    required this.success,
    required this.message,
    required this.syncedCount,
    this.errors = const [],
  });
}
