class Payment {
  final String invoice;
  final String student;
  final String description;
  final String amount;
  final String dueDate;
  final String status;

  const Payment({
    required this.invoice,
    required this.student,
    required this.description,
    required this.amount,
    required this.dueDate,
    required this.status,
  });
}
