import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/task_bloc.dart';
import '../bloc/task_event.dart';
import '../services/api_service.dart';
import '../services/database_service.dart';
import '../services/connectivity_service.dart';
import '../services/sync_service.dart';
import 'task_list_screen.dart';

class TaskListWrapper extends StatelessWidget {
  const TaskListWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final apiService = ApiService();
    final databaseService = DatabaseService();
    final connectivityService = ConnectivityService();
    final syncService = SyncService(
      apiService: apiService,
      databaseService: databaseService,
      connectivityService: connectivityService,
    );

    return BlocProvider(
      create: (context) => TaskBloc(
        apiService: apiService,
        databaseService: databaseService,
        connectivityService: connectivityService,
        syncService: syncService,
      )..add(const LoadTasks()),
      child: const TaskListScreen(),
    );
  }
}
