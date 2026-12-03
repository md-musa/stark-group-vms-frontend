class AssignDriverRequest {
  final int driverId;

  const AssignDriverRequest({required this.driverId});

  Map<String, dynamic> toJson() {
    return {'driverId': driverId};
  }
}
