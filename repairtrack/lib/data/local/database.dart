// DATA LAYER - local SQLite database (Drift). This is the app's main store.
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

@DataClassName('CustomerRow')
class Customers extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get phone => text()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('JobRow')
class Jobs extends Table {
  TextColumn get id => text()();
  TextColumn get customerId => text()();
  TextColumn get deviceModel => text()();
  TextColumn get fault => text()();
  RealColumn get estimate => real().withDefault(const Constant(0))();
  BoolColumn get approved => boolean().withDefault(const Constant(false))();
  TextColumn get status => text().withDefault(const Constant('received'))();
  TextColumn get technician => text().nullable()();
  TextColumn get trackingCode => text()();
  TextColumn get photoPath => text().nullable()(); // file on this phone
  TextColumn get photoUrl => text().nullable()(); // after upload
  IntColumn get version => integer().withDefault(const Constant(1))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  TextColumn get conflictJson => text().nullable()(); // server copy if clash
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PaymentRow')
class Payments extends Table {
  TextColumn get id => text()();
  TextColumn get jobId => text()();
  RealColumn get amount => real()();
  DateTimeColumn get createdAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('HistoryRow')
class StatusHistory extends Table {
  TextColumn get id => text()();
  TextColumn get jobId => text()();
  TextColumn get status => text()();
  DateTimeColumn get changedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

/// Outbox queue: which records still have to be uploaded.
@DataClassName('OutboxRow')
class Outbox extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entity => text()(); // customer | job | history | payment
  TextColumn get entityId => text()();
  @override
  List<Set<Column>> get uniqueKeys => [
        {entity, entityId}
      ];
}

@DriftDatabase(tables: [Customers, Jobs, Payments, StatusHistory, Outbox])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'repairtrack'));
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;
}
