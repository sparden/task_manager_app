# Task Manager App

A Flutter mobile application that interfaces with the JSONPlaceholder API to manage a simple task list. This app demonstrates proficiency in Flutter development, BLoC pattern implementation, RESTful API integration, and offline support.

## Features

- **Task List Display**: View all tasks on the main screen
- **Add Tasks**: Create new tasks using the floating action button
- **Mark Complete**: Toggle task completion status
- **Delete Tasks**: Remove tasks with swipe-to-delete or delete button
- **Search**: Filter tasks by title
- **Pull-to-Refresh**: Refresh task list by pulling down
- **Offline Support**: Full offline functionality with automatic sync
- **User Authentication**: Mock login screen with demo credentials

## Demo Credentials

- **Username**: admin
- **Password**: password123

## Setup Instructions

### Prerequisites

- Flutter SDK (3.0.0 or higher)
- Dart SDK (3.0.0 or higher)
- Android Studio / VS Code with Flutter extensions
- An Android emulator or iOS simulator (or physical device)

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd task_manager_app
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
flutter run
```

### Running Tests

```bash
flutter test
```

### Building for Release

Android:
```bash
flutter build apk --release
```

iOS:
```bash
flutter build ios --release
```

## Architecture and Design Decisions

### Project Structure

```
lib/
  bloc/                         # BLoC state management
    task_bloc.dart             # Main business logic
    task_event.dart            # Events for task operations
    task_state.dart            # State definitions
  models/
    task_model.dart            # Task data model with sync status
  screens/
    login_screen.dart          # Authentication screen
    task_list_screen.dart      # Main task list UI
  services/
    api_service.dart           # Dio-based REST API client
    auth_service.dart          # Mock authentication service
    connectivity_service.dart  # Network monitoring
    database_service.dart      # SQLite local storage
    sync_service.dart          # Offline sync orchestration
  widgets/
    add_task_dialog.dart       # Task creation dialog
    connectivity_banner.dart   # Offline status indicator
    search_bar_widget.dart     # Search functionality
    task_tile.dart             # Individual task display
  main.dart                    # App entry point
```

### Assumptions

1. **User ID**: All tasks are created with userId: 1 since JSONPlaceholder does not have real authentication
2. **API Limitations**: JSONPlaceholder is a mock API - POST/PATCH/DELETE operations return success but do not persist on the server
3. **Local-First**: The app prioritizes local data for immediate responsiveness
4. **Single User**: The app is designed for single-user use (no multi-user sync)

## BLoC Pattern Implementation

### Overview

The app uses the BLoC (Business Logic Component) pattern to separate business logic from UI, making the code more testable and maintainable.

### Components

#### TaskBloc (lib/bloc/task_bloc.dart)
The central state management component that:
- Handles all task-related events
- Manages state transitions
- Coordinates between API and local database
- Implements optimistic updates

#### Events (lib/bloc/task_event.dart)
- LoadTasks: Initial data load
- RefreshTasks: Pull-to-refresh
- AddTask: Create new task
- ToggleTaskCompletion: Mark complete/incomplete
- DeleteTask: Remove task
- SearchTasks: Filter by query
- SyncTasks: Manual sync trigger
- ConnectivityChanged: Network status updates

#### State (lib/bloc/task_state.dart)
- TaskStatus: loading, success, failure
- tasks: Full task list
- filteredTasks: Search-filtered list
- searchQuery: Current search term
- isConnected: Network status
- isSyncing: Sync operation in progress
- hasPendingChanges: Unsynchronized changes exist

### Data Flow

```
User Action -> Event -> TaskBloc -> State Update -> UI Rebuild
                          |
                   Service Layer (API/DB)
```

## Offline Support Strategy

### Architecture

The offline support uses a local-first approach with optimistic updates and background synchronization.

### Components

1. **DatabaseService** (lib/services/database_service.dart)
   - SQLite database for persistent local storage
   - Stores tasks with sync status metadata
   - Handles CRUD operations locally

2. **SyncService** (lib/services/sync_service.dart)
   - Orchestrates data synchronization
   - Merges remote and local data
   - Preserves pending local changes

3. **ConnectivityService** (lib/services/connectivity_service.dart)
   - Monitors network connectivity
   - Broadcasts connection status changes
   - Triggers auto-sync on reconnection

### Sync Status

Each task tracks its sync state:
- synced: Synchronized with server
- pendingCreate: Created locally, not yet uploaded
- pendingUpdate: Modified locally, not yet synced
- pendingDelete: Marked for deletion

### Optimistic Updates

When a user performs an action:
1. UI updates immediately with the expected result
2. Change is persisted to local database
3. If online, sync with server in background
4. If offline, queue for later sync
5. On failure, task is marked as pending

### Auto-Sync Behavior

- When the app detects a network connection is restored
- Pending changes are automatically synchronized
- User can also manually trigger sync via the sync button

### Data Conflict Resolution

- Local pending changes take priority over remote data
- Remote data is cached but does not overwrite unsynced changes
- Server data is used for tasks without local modifications

## API Integration

### Endpoints Used

| Method | Endpoint      | Description        |
|--------|---------------|--------------------|
| GET    | /todos        | Retrieve all todos |
| POST   | /todos        | Create a new todo  |
| PATCH  | /todos/:id    | Update a todo      |
| DELETE | /todos/:id    | Delete a todo      |

### Error Handling

- Network timeouts with user-friendly messages
- Connection errors trigger offline mode
- HTTP errors displayed via snackbar notifications
- Automatic retry on sync failures

## Challenges and Solutions

### Challenge 1: BuildContext Async Gap
**Problem**: Using BuildContext after async operations caused lint warnings.
**Solution**: Captured references (Navigator, Bloc) before async calls.

### Challenge 2: Optimistic Updates with Sync Status
**Problem**: Needed to track which local changes have not been synced.
**Solution**: Added SyncStatus enum to track pending create/update/delete.

### Challenge 3: Data Merging on Reconnection
**Problem**: Avoiding overwrite of local pending changes when fetching server data.
**Solution**: Check sync status before updating cached data; preserve pending items.

### Challenge 4: Real-time Connectivity Monitoring
**Problem**: Detecting network changes to auto-sync pending tasks.
**Solution**: Used connectivity_plus package with stream-based monitoring.

## Dependencies

| Package             | Purpose                          |
|---------------------|----------------------------------|
| flutter_bloc        | BLoC state management            |
| bloc                | Core BLoC library                |
| equatable           | Value equality for states/events |
| dio                 | HTTP client with interceptors    |
| sqflite             | SQLite database                  |
| connectivity_plus   | Network monitoring               |
| shared_preferences  | Auth state persistence           |
| uuid                | Local ID generation              |

## Future Improvements

- Add task categories/labels
- Implement task due dates
- Add task priority levels
- Cloud backup integration
- Multiple user support
- Push notifications for reminders

## License

This project is created for assessment purposes.
