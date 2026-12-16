import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/fleet_report_service.dart';

const _primary = Color(0xFFE84545);
const _ink = Color(0xFF1A1C1E);
const _muted = Color(0xFF606874);
const _border = Color(0xFFE5E7EB);

DateTime fleetReportingMonth(DateTime instant) {
  final ist = instant.toUtc().add(const Duration(hours: 5, minutes: 30));
  return DateTime.utc(ist.year, ist.month);
}

class FleetReportTile extends StatelessWidget {
  const FleetReportTile({super.key});

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(horizontal: 16),
    color: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: _border),
      borderRadius: BorderRadius.circular(16),
    ),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      leading: const CircleAvatar(
        backgroundColor: Color(0xFFFFEEEE),
        foregroundColor: _primary,
        child: Icon(Icons.assessment_outlined),
      ),
      title: const Text(
        'Monthly Fleet Value Report',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: _ink,
        ),
      ),
      subtitle: const Text(
        'Performance, costs and driver support',
        style: TextStyle(fontSize: 12, color: _muted),
      ),
      trailing: const Icon(Icons.chevron_right, color: _muted),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const FleetReportScreen()),
      ),
    ),
  );
}

class FleetReportScreen extends StatefulWidget {
  final FleetReportService service;

  const FleetReportScreen({
    super.key,
    this.service = const FleetReportService(),
  });

  @override
  State<FleetReportScreen> createState() => _FleetReportScreenState();
}

class _FleetReportScreenState extends State<FleetReportScreen> {
  late DateTime _month;
  late Future<FleetReport> _report;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _select(fleetReportingMonth(DateTime.now()));
  }

  void _select(DateTime month) {
    _month = month;
    _report = widget.service.fetch(month.toIso8601String().substring(0, 7));
  }

  void _move(int delta) => setState(() {
    _select(DateTime.utc(_month.year, _month.month + delta));
  });

  Future<void> _share(String month, BuildContext buttonContext) async {
    final box = buttonContext.findRenderObject() as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & box.size;
    setState(() => _sharing = true);
    try {
      final bytes = await widget.service.pdf(month);
      if (!mounted) return;
      await Share.shareXFiles(
        [XFile.fromData(bytes, mimeType: 'application/pdf')],
        fileNameOverrides: ['Wheelboard-fleet-$month.pdf'],
        subject: 'Monthly Fleet Value Report · $month',
        sharePositionOrigin: origin,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not share the PDF. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canGoBack = _month.isAfter(DateTime.utc(2000));
    final canAdvance = _month.isBefore(fleetReportingMonth(DateTime.now()));
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _ink,
        title: const Text('Fleet Value Report', style: TextStyle(fontSize: 18)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            ColoredBox(
              color: Colors.white,
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Previous month',
                    onPressed: canGoBack && !_sharing ? () => _move(-1) : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      MaterialLocalizations.of(context).formatMonthYear(_month),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next month',
                    onPressed: canAdvance && !_sharing ? () => _move(1) : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<FleetReport>(
                future: _report,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(
                      child: CircularProgressIndicator(color: _primary),
                    );
                  }
                  if (!snapshot.hasData) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Could not load this month’s report.'),
                          TextButton(
                            onPressed: () => _move(0),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }
                  final report = snapshot.requireData;
                  return ListView(
                    key: ValueKey(report.month),
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(
                        report.fleetName,
                        style: const TextStyle(
                          fontSize: 20,
                          color: _ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Account ID · ${report.accountId}',
                        style: const TextStyle(fontSize: 12, color: _muted),
                      ),
                      const SizedBox(height: 12),
                      Builder(
                        builder: (buttonContext) => FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _primary,
                          ),
                          onPressed: _sharing
                              ? null
                              : () => _share(report.month, buttonContext),
                          icon: const Icon(
                            Icons.picture_as_pdf_outlined,
                            size: 19,
                          ),
                          label: Text(
                            _sharing ? 'Preparing PDF…' : 'Save or share PDF',
                          ),
                        ),
                      ),
                      for (final section in report.sections)
                        _Section(
                          section: section,
                          previousMonth: report.previousMonth,
                        ),
                      for (final note in report.notes)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            note,
                            style: const TextStyle(color: _muted, fontSize: 12),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.section, required this.previousMonth});
  final FleetReportSection section;
  final String previousMonth;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 16),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _border),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          section.title,
          style: const TextStyle(
            color: _ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        for (final row in section.rows) ...[
          const Divider(height: 24, color: _border),
          Text(row.label, style: const TextStyle(color: _muted, fontSize: 13)),
          const SizedBox(height: 3),
          Text(
            row.value,
            style: const TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (row.previous != null || row.improvement != null) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 12,
              runSpacing: 3,
              children: [
                Text(
                  '$previousMonth · ${row.previous ?? '—'}',
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
                Text(
                  'Improvement · ${row.improvement ?? '—'}',
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
              ],
            ),
          ],
        ],
      ],
    ),
  );
}
