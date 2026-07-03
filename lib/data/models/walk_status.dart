enum WalkStatus {
  proposed,
  open,
  scheduled,
  active,
  completed,
  cancelled,
}

extension WalkStatusLabel on WalkStatus {
  String get label {
    switch (this) {
      case WalkStatus.proposed:
        return 'Proposed';
      case WalkStatus.open:
        return 'Open to join';
      case WalkStatus.scheduled:
        return 'Scheduled';
      case WalkStatus.active:
        return 'Active';
      case WalkStatus.completed:
        return 'Completed';
      case WalkStatus.cancelled:
        return 'Cancelled';
    }
  }
}
