import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';

import '../../../transactions/domain/entities/transaction_entity.dart';

/// Pure RFC 4180 CSV serializer compatible with Excel & Google Sheets (UTF-8 BOM).
abstract final class CsvReportSerializer {
  static const String utf8Bom = '\uFEFF';

  static String serializeTransactions(List<TransactionEntity> transactions) {
    final rows = <List<Object?>>[
      [
        'Tanggal',
        'Waktu',
        'Jenis',
        'Kategori',
        'Rekening',
        'Rekening Tujuan',
        'Nominal (IDR)',
        'Catatan',
      ],
      for (final tx in transactions)
        [
          DateFormat('yyyy-MM-dd').format(tx.transactionDate),
          DateFormat('HH:mm').format(tx.transactionDate),
          tx.type.label,
          tx.categoryName ?? '-',
          tx.accountName,
          tx.toAccountName ?? '-',
          tx.type == TransactionType.expense ? -tx.amount : tx.amount,
          tx.note ?? '',
        ],
    ];

    return '$utf8Bom${excel.encode(rows)}';
  }
}

/// Exports CSV reports to a user-selected location via Android Storage Access Framework (SAF).
class CsvReportExporter {
  Future<Uri?> exportTransactionsCsv({
    required List<TransactionEntity> transactions,
    required String suggestedFileName,
  }) async {
    final csvString = CsvReportSerializer.serializeTransactions(transactions);
    final bytes = Uint8List.fromList(utf8.encode(csvString));

    return FilePicker.saveFile(
      dialogTitle: 'Simpan Laporan CSV',
      fileName: suggestedFileName,
      bytes: bytes,
    );
  }
}
