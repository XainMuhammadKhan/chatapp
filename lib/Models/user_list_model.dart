class userListTileState {
  final bool isLoading;
  final String? requestStatus;
  final bool areFriends;
  final bool isRequestSender;
  final String? pendingRequestId;

  const userListTileState({
    this.isLoading = false,
    this.requestStatus,
    this.areFriends = false,
    this.isRequestSender = false,
    this.pendingRequestId,
  });

  userListTileState copyWith({
    bool? isLoading,
    String? requestStatus,
    bool? areFriends,
    bool? isRequestSender,
    String? pendingRequestId,
  }) {
    return userListTileState(
      isLoading: isLoading ?? this.isLoading,
      requestStatus: requestStatus ?? this.requestStatus,
      areFriends: areFriends ?? this.areFriends,
      isRequestSender: isRequestSender ?? this.isRequestSender,
      pendingRequestId: pendingRequestId ?? this.pendingRequestId,
    );
  }
}
