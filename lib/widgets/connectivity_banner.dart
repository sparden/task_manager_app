import 'package:flutter/material.dart';

class ConnectivityBanner extends StatelessWidget {
  final bool isConnected;
  final int pendingChanges;
  final VoidCallback onSync;
  final bool isSyncing;

  const ConnectivityBanner({
    super.key,
    required this.isConnected,
    required this.pendingChanges,
    required this.onSync,
    required this.isSyncing,
  });

  @override
  Widget build(BuildContext context) {
    if (isConnected && pendingChanges == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: isConnected ? Colors.orange.shade100 : Colors.red.shade100,
      child: Row(
        children: [
          Icon(
            isConnected ? Icons.sync : Icons.cloud_off,
            size: 20,
            color: isConnected ? Colors.orange.shade700 : Colors.red.shade700,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isConnected
                  ? '$pendingChanges pending change${pendingChanges != 1 ? 's' : ''}'
                  : 'You are offline',
              style: TextStyle(
                color: isConnected ? Colors.orange.shade700 : Colors.red.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (isConnected && pendingChanges > 0)
            isSyncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : TextButton(
                    onPressed: onSync,
                    child: const Text('Sync Now'),
                  ),
        ],
      ),
    );
  }
}
