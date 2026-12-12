import 'package:cloud_firestore/cloud_firestore.dart';

class ProductCatalog {
  static Future<void> seedDefaults() async {
    final firestore = FirebaseFirestore.instance;
    final loanRef = firestore.collection('loanProducts').doc('business-loan');
    final loan = await loanRef.get();
    if (!loan.exists) {
      await loanRef.set({
        'name': 'Business Loan',
        'interestRate': 10,
        'interestType': 'Flat',
        'duration': '13 + 1 week',
        'securityDeposit': 0,
        'processingFee': 6,
        'minAmount': 1000,
        'maxAmount': 10000,
        'isActive': true,
        'tier': 'Active Tier',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    final investmentRef =
        firestore.collection('investmentProducts').doc('fixed-deposit');
    final investment = await investmentRef.get();
    if (!investment.exists) {
      await investmentRef.set({
        'name': 'Fixed Deposit Investment',
        'interestRate': 12,
        'interestType': 'Fixed',
        'duration': '12 months',
        'securityDeposit': 0,
        'processingFee': 0,
        'minAmount': 100,
        'maxAmount': 1000000,
        'isActive': true,
        'tier': 'Active Tier',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> activeLoanProducts() {
    return FirebaseFirestore.instance
        .collection('loanProducts')
        .where('isActive', isEqualTo: true)
        .snapshots();
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>>
      activeInvestmentProducts() {
    return FirebaseFirestore.instance
        .collection('investmentProducts')
        .where('isActive', isEqualTo: true)
        .snapshots();
  }
}
