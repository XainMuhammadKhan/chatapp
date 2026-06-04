import 'package:chatapp/ViewModel/provider.dart';
import 'package:chatapp/utils/snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RequestScreen extends ConsumerStatefulWidget {
  const RequestScreen({super.key});

  @override
  ConsumerState<RequestScreen> createState() => _RequestScreenState();
}

class _RequestScreenState extends ConsumerState<RequestScreen> {
  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.invalidate(requestProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final requests = ref.watch(requestProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text("Message Requests"),
        actions: [
          IconButton(
            onPressed: () => ref.invalidate(requestProvider),
            icon: Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: requests.when(
        data: (requestList) {
          if (requestList.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inbox,
                    size: 64,
                    color: Theme.of(context).textTheme.bodySmall?.color,
                  ),
                  SizedBox(height: 15),
                  Text(
                    "No message requests",
                    style: TextStyle(
                      fontSize: 18,
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            itemCount: requestList.length,
            itemBuilder: (context, index) {
              final request = requestList[index];
              return Card(
                elevation: 0,
                margin: const EdgeInsets.all(8),
                child: ListTile(
                  leading: CircleAvatar(
                    radius: 28,
                    backgroundImage: request.photoUrl != null
                        ? NetworkImage(request.photoUrl!)
                        : null,
                    child: request.photoUrl == null
                        ? const Icon(Icons.person, size: 30)
                        : null,
                  ),
                  title: Text(request.senderName),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: () async {
                          await ref
                              .read(requestProvider.notifier)
                              .acceptRequest(request.id, request.senderId);
                          if (context.mounted) {
                            showAppSnackbar(
                              context: context,
                              type: SnackbarType.success,
                              description: "Request accepted!",
                            );
                            ref.invalidate(userProvider);
                          }
                        },
                        child: CircleAvatar(
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.primary,
                          child: Icon(
                            Icons.check,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        ),
                      ),
                      SizedBox(width: 10),
                      GestureDetector(
                        onTap: () async {
                          await ref
                              .read(requestProvider.notifier)
                              .rejectRequest(request.id);
                          if (context.mounted) {
                            showAppSnackbar(
                              context: context,
                              type: SnackbarType.success,
                              description: "Request rejected!",
                            );
                          }
                        },
                        child: CircleAvatar(
                          backgroundColor: Theme.of(context).colorScheme.error,
                          child: Icon(
                            Icons.close_rounded,
                            color: Theme.of(context).colorScheme.onError,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        error: (error, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text("Error:$error"),
              SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(requestProvider),
                child: Text("Retry"),
              ),
            ],
          ),
        ),
        loading: () => Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
