import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/task_bloc.dart';
import '../bloc/task_event.dart';
import '../bloc/task_state.dart';
import '../models/task_model.dart';
import '../widgets/task_tile.dart';
import '../widgets/add_task_dialog.dart';
import '../widgets/edit_task_dialog.dart';
import '../widgets/search_bar_widget.dart';
import '../widgets/connectivity_banner.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isBottom) {
      context.read<TaskBloc>().add(const LoadMoreTasks());
    }
  }

  bool get _isBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    return currentScroll >= (maxScroll * 0.9);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tasks'),
        centerTitle: true,
        actions: [
          BlocBuilder<TaskBloc, TaskState>(
            builder: (context, state) {
              if (state.isSyncing) {
                return const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                );
              }
              return IconButton(
                icon: Badge(
                  isLabelVisible: state.hasPendingChanges,
                  label: Text('${state.pendingChangesCount}'),
                  child: const Icon(Icons.sync),
                ),
                onPressed: state.isConnected
                    ? () => context.read<TaskBloc>().add(const SyncTasks())
                    : null,
                tooltip: 'Sync tasks',
              );
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'logout') {
                final navigator = Navigator.of(context);
                final authService = AuthService();
                await authService.logout();
                navigator.pushReplacement(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              } else if (value == 'clear_all') {
                _showClearAllConfirmation(context);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'clear_all',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Clear All Tasks'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.black54),
                    SizedBox(width: 8),
                    Text('Logout'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: BlocConsumer<TaskBloc, TaskState>(
        listener: (context, state) {
          if (state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                behavior: SnackBarBehavior.floating,
                action: SnackBarAction(
                  label: 'Dismiss',
                  onPressed: () {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  },
                ),
              ),
            );
          }
          if (state.syncMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.syncMessage!),
                behavior: SnackBarBehavior.floating,
                backgroundColor: Colors.green,
              ),
            );
          }
        },
        builder: (context, state) {
          return Column(
            children: [
              ConnectivityBanner(
                isConnected: state.isConnected,
                pendingChanges: state.pendingChangesCount,
                onSync: () => context.read<TaskBloc>().add(const SyncTasks()),
                isSyncing: state.isSyncing,
              ),
              SearchBarWidget(
                initialQuery: state.searchQuery,
                onSearch: (query) {
                  context.read<TaskBloc>().add(SearchTasks(query));
                },
              ),
              Expanded(
                child: _buildTaskList(context, state),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddTaskDialog(context),
        tooltip: 'Add Task',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildTaskList(BuildContext context, TaskState state) {
    if ((state.status == TaskStatus.initial || state.status == TaskStatus.loading) && state.tasks.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (state.status == TaskStatus.failure && state.tasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load tasks',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              state.errorMessage ?? 'Unknown error',
              style: TextStyle(
                color: Colors.grey.shade500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => context.read<TaskBloc>().add(const LoadTasks()),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (state.filteredTasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              state.searchQuery.isEmpty ? Icons.task : Icons.search_off,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              state.searchQuery.isEmpty
                  ? 'No tasks yet'
                  : 'No tasks match your search',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              state.searchQuery.isEmpty
                  ? 'Tap the + button to add a task'
                  : 'Try a different search term',
              style: TextStyle(
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        context.read<TaskBloc>().add(const RefreshTasks());
        await Future.delayed(const Duration(milliseconds: 500));
      },
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.only(bottom: 80),
        itemCount: state.isLoadingMore
            ? state.filteredTasks.length + 1
            : state.filteredTasks.length,
        itemBuilder: (context, index) {
          if (index >= state.filteredTasks.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }
          final task = state.filteredTasks[index];
          return TaskTile(
            task: task,
            onToggle: () {
              context.read<TaskBloc>().add(ToggleTaskCompletion(task));
            },
            onDelete: () {
              context.read<TaskBloc>().add(DeleteTask(task));
            },
            onEdit: () => _showEditTaskDialog(context, task),
          );
        },
      ),
    );
  }

  void _showAddTaskDialog(BuildContext context) {
    final bloc = context.read<TaskBloc>();
    showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const AddTaskDialog(),
    ).then((result) {
      if (result != null) {
        final title = result['title'] as String;
        final description = result['description'] as String?;
        bloc.add(AddTask(title, description: description));
      }
    });
  }

  void _showEditTaskDialog(BuildContext context, Task task) {
    final bloc = context.read<TaskBloc>();
    showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => EditTaskDialog(task: task),
    ).then((result) {
      if (result != null) {
        final title = result['title'] as String;
        final description = result['description'] as String?;
        bloc.add(EditTask(
          task: task,
          title: title,
          description: description,
        ));
      }
    });
  }

  void _showClearAllConfirmation(BuildContext context) {
    final bloc = context.read<TaskBloc>();
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Tasks'),
        content: const Text(
          'Are you sure you want to delete all tasks? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Clear All'),
          ),
        ],
      ),
    ).then((confirmed) {
      if (confirmed == true) {
        bloc.add(const ClearAllTasks());
        scaffoldMessenger.showSnackBar(
          const SnackBar(
            content: Text('All tasks cleared'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });
  }
}
