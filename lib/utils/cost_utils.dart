class CostUtils {
  static double calculatePerPerson(double totalCost, int participants) {
    if (participants <= 0) return 0;
    return totalCost / participants;
  }

  static String formatPln(double amount) {
    return '${amount.toStringAsFixed(2)} PLN';
  }
}