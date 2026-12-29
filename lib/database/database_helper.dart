import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('smart_interest_x.db');

    final version = await _database!.getVersion();

    // ignore: avoid_print
    print('Database Opened Successfully');
    // ignore: avoid_print
    print('Database: smart_interest_x.db');
    // ignore: avoid_print
    print('Database Version: $version');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: 6,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE contacts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT NOT NULL,
        email TEXT,
        contact_type TEXT NOT NULL
      )
    ''');

    await db.execute('''
      
CREATE TABLE loans (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  contact_id INTEGER NOT NULL,
  amount REAL NOT NULL,
  interest_rate REAL NOT NULL,
  loan_date TEXT NOT NULL,
  due_date TEXT,
  interest_type TEXT NOT NULL,
  loan_type TEXT NOT NULL,
  FOREIGN KEY (contact_id)
    REFERENCES contacts (id)
    ON DELETE RESTRICT
)

    ''');

    await db.execute('''
  CREATE TABLE payments (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    loan_id INTEGER NOT NULL,
    amount REAL NOT NULL,
    payment_date TEXT NOT NULL,
    payment_mode TEXT NOT NULL DEFAULT 'Cash',
    notes TEXT,
    FOREIGN KEY (loan_id)
      REFERENCES loans (id)
      ON DELETE RESTRICT
  )
''');

    await _createUsersTable(db);

    developer.log('Database Created Successfully');
    developer.log('Database: smart_interest_x.db');
    developer.log('Database Version: $version');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createUsersTable(db);
    }

    if (oldVersion < 3) {
      await db.execute(
        "ALTER TABLE loans ADD COLUMN loan_type TEXT NOT NULL DEFAULT 'Given'",
      );
    }
    if (oldVersion < 4) {
      await db.execute(
        "ALTER TABLE payments ADD COLUMN payment_mode TEXT NOT NULL DEFAULT 'Cash'",
      );
    }

    if (oldVersion < 6) {
      await db.execute('''
    CREATE TABLE notification_history (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      notification_key TEXT NOT NULL UNIQUE,
      created_at TEXT NOT NULL
    )
  ''');
    }
  }

  Future<void> _createUsersTable(Database db) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        phone TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        password_salt TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

  // USER REGISTRATION

  Future<int> registerUser({
    required String name,
    required String email,
    required String phone,
    required String passwordHash,
    required String passwordSalt,
  }) async {
    final db = await database;
    debugPrint('Database path: ${db.path}');

    return await db.insert('users', {
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'phone': phone.trim(),
      'password_hash': passwordHash,
      'password_salt': passwordSalt,
      'created_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.abort);
  }

  // GET USER BY EMAIL

  Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    final db = await database;

    final result = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );

    debugPrint('User search result: $result');

    if (result.isEmpty) {
      return null;
    }

    return result.first;
  }

  // CONTACT MANAGEMENT

  // ADD CONTACT

  Future<int> addContact({
    required String name,
    required String phone,
    String? email,
    required String contactType,
  }) async {
    final db = await database;

    return await db.insert('contacts', {
      'name': name.trim(),
      'phone': phone.trim(),
      'email': email?.trim(),
      'contact_type': contactType,
    });
  }

  Future<int> addLoan({
    required int contactId,
    required double amount,
    required double interestRate,
    required String loanDate,
    String? dueDate,
    required String interestType,
    required String loanType,
  }) async {
    final db = await database;

    return await db.insert('loans', {
      'contact_id': contactId,
      'amount': amount,
      'interest_rate': interestRate,
      'loan_date': loanDate,
      'due_date': dueDate,
      'interest_type': interestType,
      'loan_type': loanType,
    });
  }

  Future<List<Map<String, dynamic>>> getLoans() async {
    final db = await database;
    debugPrint('Checking all loan records for notifications...');

    final loans = await db.rawQuery('''
  SELECT
    loans.*,
    contacts.name AS contact_name,
    contacts.phone AS contact_phone
  FROM loans
  INNER JOIN contacts
    ON loans.contact_id = contacts.id
  ORDER BY loans.id DESC
''');

    debugPrint('Total loans found: ${loans.length}');
    debugPrint('Loan records: $loans');

    return loans;
  }

  // GET ALL CONTACTS

  Future<List<Map<String, dynamic>>> getContacts() async {
    final db = await database;

    return await db.query('contacts', orderBy: 'name COLLATE NOCASE ASC');
  }

  Future<int> addPayment({
    required int loanId,
    required double amount,
    required String paymentDate,
    required String paymentMode,
    String? notes,
  }) async {
    final db = await database;

    return await db.insert('payments', {
      'loan_id': loanId,
      'amount': amount,
      'payment_date': paymentDate,
      'payment_mode': paymentMode,
      'notes': notes,
    });
  }

  Future<List<Map<String, dynamic>>> getPaymentsByLoan(int loanId) async {
    final db = await database;

    return await db.query(
      'payments',
      where: 'loan_id = ?',
      whereArgs: [loanId],
      orderBy: 'payment_date DESC',
    );
  }

  Future<double> getTotalPaid(int loanId) async {
    final db = await database;

    final result = await db.rawQuery(
      '''
    SELECT COALESCE(SUM(amount), 0) AS total_paid
    FROM payments
    WHERE loan_id = ?
    ''',
      [loanId],
    );

    return (result.first['total_paid'] as num).toDouble();
  }

  Future<double> getOutstandingBalance({
    required int loanId,
    required double totalLoanAmount,
  }) async {
    final totalPaid = await getTotalPaid(loanId);

    final balance = totalLoanAmount - totalPaid;

    return balance < 0 ? 0 : balance;
  }

  // SEARCH CONTACTS BY NAME

  Future<List<Map<String, dynamic>>> searchContacts(String keyword) async {
    final db = await database;

    return await db.query(
      'contacts',
      where: 'name LIKE ?',
      whereArgs: ['%${keyword.trim()}%'],
      orderBy: 'name COLLATE NOCASE ASC',
    );
  }

  // FILTER CONTACTS BY TYPE

  Future<List<Map<String, dynamic>>> getContactsByType(
    String contactType,
  ) async {
    final db = await database;

    return await db.query(
      'contacts',
      where: 'contact_type = ?',
      whereArgs: [contactType],
      orderBy: 'name COLLATE NOCASE ASC',
    );
  }

  // UPDATE CONTACT

  Future<int> updateContact({
    required int id,
    required String name,
    required String phone,
    String? email,
    required String contactType,
  }) async {
    final db = await database;

    return await db.update(
      'contacts',
      {
        'name': name.trim(),
        'phone': phone.trim(),
        'email': email?.trim(),
        'contact_type': contactType,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // DELETE CONTACT

  Future<int> deleteContact(int id) async {
    final db = await database;

    return await db.delete('contacts', where: 'id = ?', whereArgs: [id]);
  }
  // DASHBOARD SUMMARY

  Future<Map<String, dynamic>> getDashboardSummary() async {
    final loans = await getLoans();

    double totalGiven = 0;
    double totalTaken = 0;
    double totalOutstanding = 0;
    double interestEarned = 0;
    double interestPayable = 0;

    int activeLoans = 0;
    int settledLoans = 0;

    for (final loan in loans) {
      final principal = (loan['amount'] as num).toDouble();
      final rate = (loan['interest_rate'] as num).toDouble();

      final loanType = loan['loan_type'].toString();
      final interestType = loan['interest_type'].toString();

      if (loanType == 'Given') {
        totalGiven += principal;
      } else {
        totalTaken += principal;
      }

      final paid = await getTotalPaid(loan['id'] as int);

      final outstanding = (principal - paid).clamp(0.0, double.infinity);

      totalOutstanding += outstanding;

      if (outstanding == 0) {
        settledLoans++;
      } else {
        activeLoans++;
      }

      final loanDate = DateTime.tryParse(loan['loan_date'].toString());

      if (loanDate != null) {
        final days = DateTime.now()
            .difference(DateTime(loanDate.year, loanDate.month, loanDate.day))
            .inDays;

        if (days > 0) {
          final period = interestType == 'Monthly' ? days / 30 : days / 365;

          final interest = principal * rate * period / 100;

          if (loanType == 'Given') {
            interestEarned += interest;
          } else {
            interestPayable += interest;
          }
        }
      }
    }

    return {
      'totalGiven': totalGiven,
      'totalTaken': totalTaken,
      'totalOutstanding': totalOutstanding,
      'interestEarned': interestEarned,
      'interestPayable': interestPayable,
      'activeLoans': activeLoans,
      'settledLoans': settledLoans,
    };
  }

  Future<bool> hasNotificationBeenSent(String key) async {
    final db = await database;

    final result = await db.query(
      'notification_history',
      where: 'notification_key = ?',
      whereArgs: [key],
      limit: 1,
    );

    return result.isNotEmpty;
  }

  Future<void> recordNotification(String key) async {
    final db = await database;

    await db.insert('notification_history', {
      'notification_key': key,
      'created_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }
}
