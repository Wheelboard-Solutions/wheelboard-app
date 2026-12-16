import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../core/network/api_client.dart';

typedef FleetReportRow = ({
  String label,
  String value,
  String? previous,
  String? improvement,
});

typedef FleetReportSection = ({String title, List<FleetReportRow> rows});

class FleetReport {
  final String month;
  final String previousMonth;
  final String fleetName;
  final String accountId;
  final List<FleetReportSection> sections;
  final List<String> notes;

  FleetReport.fromJson(Map json)
    : month = json['month'] as String,
      previousMonth = json['previousMonth'] as String,
      fleetName = json['fleetName'] as String,
      accountId = json['accountId'] as String,
      sections = [
        for (final section in json['sections'] as List)
          (
            title: section['title'] as String,
            rows: [
              for (final row in section['rows'] as List)
                (
                  label: row['label'] as String,
                  value: row['value'] as String,
                  previous: row['previous'] as String?,
                  improvement: row['improvement'] as String?,
                ),
            ],
          ),
      ],
      notes = List<String>.from(json['notes'] ?? const []);
}

class FleetReportService {
  const FleetReportService();
  // ApiClient already includes /api and attaches the signed-in owner's token.
  static const _path = '/fleet-reports/me';

  Future<FleetReport> fetch(String month) async {
    final response = await ApiClient.instance.get<Map>(
      _path,
      queryParameters: {'month': month},
    );
    final report = FleetReport.fromJson(response['data'] ?? response);
    if (report.month != month || report.sections.isEmpty) {
      throw const FormatException('Invalid fleet report');
    }
    return report;
  }

  Future<Uint8List> pdf(String month) async {
    final bytes = await ApiClient.instance.get<List<int>>(
      '$_path/pdf',
      queryParameters: {'month': month},
      options: Options(
        responseType: ResponseType.bytes,
        headers: {'Accept': 'application/pdf'},
      ),
    );
    if (String.fromCharCodes(bytes.take(5)) != '%PDF-') {
      throw const FormatException('Invalid report PDF');
    }
    return Uint8List.fromList(bytes);
  }
}
