import 'package:equatable/equatable.dart';
import '../models/task_model.dart';

abstract class TaskEvent extends Equatable {
  const TaskEvent();

  @override
  List<Object?> get props => [];
}

class LoadTasks extends TaskEvent {
  const LoadTasks();
}

class LoadMoreTasks extends TaskEvent {
  const LoadMoreTasks();
}

class RefreshTasks extends TaskEvent {
  const RefreshTasks();
}

class ClearAllTasks extends TaskEvent {
  const ClearAllTasks();
}

class AddTask extends TaskEvent {
  final String title;
  final String? description;

  const AddTask(this.title, {this.description});

  @override
  List<Object?> get props => [title, description];
}

class EditTask extends TaskEvent {
  final Task task;
  final String title;
  final String? description;

  const EditTask({
    required this.task,
    required this.title,
    this.description,
  });

  @override
  List<Object?> get props => [task, title, description];
}

class UpdateTask extends TaskEvent {
  final Task task;

  const UpdateTask(this.task);

  @override
  List<Object?> get props => [task];
}

class ToggleTaskCompletion extends TaskEvent {
  final Task task;

  const ToggleTaskCompletion(this.task);

  @override
  List<Object?> get props => [task];
}

class DeleteTask extends TaskEvent {
  final Task task;

  const DeleteTask(this.task);

  @override
  List<Object?> get props => [task];
}

class SearchTasks extends TaskEvent {
  final String query;

  const SearchTasks(this.query);

  @override
  List<Object?> get props => [query];
}

class SyncTasks extends TaskEvent {
  const SyncTasks();
}

class ConnectivityChanged extends TaskEvent {
  final bool isConnected;

  const ConnectivityChanged(this.isConnected);

  @override
  List<Object?> get props => [isConnected];
}
