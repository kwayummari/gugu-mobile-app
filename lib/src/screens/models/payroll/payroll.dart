import 'package:gugu/src/localization/app_language.dart';
import 'package:gugu/src/utils/business_date.dart';
import 'package:flutter/material.dart';
import 'package:gugu/src/gateway/categories.dart';
import 'package:intl/intl.dart';
import 'package:gugu/src/functions/moneyFormatter.dart';
import 'package:gugu/src/widgets/app_input_text.dart';
import 'package:gugu/src/widgets/app_listTile.dart';

class Payroll extends StatefulWidget {
  final hairDressers? gateway;
  const Payroll({super.key, this.gateway});
  @override
  State<Payroll> createState() => _PayrollState();
}

class _PayrollState extends State<Payroll> {
  static const _types = ['hairdressing', 'washing', 'kuchambua'];
  static const _labels = ['Hairdressers', 'Washers', 'Wachambuzi'];
  final _search = TextEditingController();
  late final _gateway = widget.gateway ?? hairDressers();
  List<Map<String, dynamic>> _rows = [];
  int _selected = 0, _request = 0;
  bool _loading = true;
  bool _hasDiscrepancy = false;
  String? _error;
  late DateTime _date;
  String _money(dynamic amount) => formatMoney(amount);
  @override
  void initState() {
    super.initState();
    _date = salonBusinessDate();
    _fetch();
  }

  Future<void> _fetch() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
      _rows = [];
      _hasDiscrepancy = false;
    });
    try {
      final result = await _gateway.getPayroll(
        context,
        serviceType: _types[_selected],
        date: DateFormat('yyyy-MM-dd').format(_date),
      );
      if (!mounted || request != _request) return;
      setState(() {
        final reconciliation = result['reconciliation'];
        _hasDiscrepancy =
            reconciliation is Map && reconciliation['status'] == 'discrepancy';
        _rows = List<Map<String, dynamic>>.from(result['payroll'] ?? []);
      });
    } catch (error) {
      if (mounted && request == _request) {
        setState(() {
          _error = error.toString();
        });
      }
    } finally {
      if (mounted && request == _request) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 366)),
    );
    if (picked != null && mounted) {
      setState(() {
        _date = picked;
      });
      await _fetch();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final filtered =
        _rows
            .where(
              (row) => (row['workerName'] ?? row['hairDresserName'])
                  .toString()
                  .toLowerCase()
                  .contains(query),
            )
            .toList();
    final total = _rows.fold<num>(
      0,
      (sum, row) =>
          sum +
          (num.tryParse(
                (row['totalPay'] ?? row['totalHairDresserAmount']).toString(),
              ) ??
              0),
    );
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(
          surface: Colors.white,
          onSurface: Colors.black,
          surfaceTint: Colors.transparent,
        ),
        scaffoldBackgroundColor: Colors.white,
        cardColor: Colors.white,
      ),
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
            surfaceTintColor: Colors.transparent,
            title: Text(context.tr('Payroll')),
            actions: [
              IconButton(
                onPressed: _fetch,
                tooltip: context.tr('Refresh payroll'),
                icon: const Icon(Icons.refresh),
              ),
            ],
            bottom: TabBar(
              isScrollable: true,
              tabs:
                  _labels.map((label) => Tab(text: context.tr(label))).toList(),
              onTap: (index) {
                if (_selected != index) {
                  _search.clear();
                  setState(() {
                    _selected = index;
                  });
                  _fetch();
                }
              },
            ),
          ),
          body: SafeArea(
            child: Column(
              children: [
                ListTile(
                  title: Text(
                    '${context.tr(_labels[_selected])} · ${(Localizations.localeOf(context).languageCode == 'sw' ? MaterialLocalizations.of(context).formatMediumDate(_date) : DateFormat('dd MMM yyyy').format(_date))}',
                  ),
                  subtitle: Text(context.tr('Day and night shifts')),
                  trailing: IconButton(
                    onPressed: _pickDate,
                    tooltip: context.tr('Choose business date'),
                    icon: const Icon(Icons.calendar_month),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: AppInputText.search(
                    controller: _search,
                    label: context.tr('Search worker'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                if (_hasDiscrepancy)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      context.tr('Payroll incomplete. Review in admin.'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    '${context.tr('Total payable')}: ${_loading
                        ? context.tr('Loading…')
                        : _error != null
                        ? context.tr('Unavailable')
                        : _money(total)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                        TextButton(
                          onPressed: _fetch,
                          child: Text(context.tr('Retry')),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child:
                      _loading
                          ? const Center(child: CircularProgressIndicator())
                          : _error != null
                          ? const SizedBox.shrink()
                          : filtered.isEmpty
                          ? Center(
                            child: Text(
                              query.isEmpty
                                  ? context.tr('No payroll for this date.')
                                  : context.tr('No workers match your search.'),
                            ),
                          )
                          : ListView.builder(
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final worker = filtered[index];
                              return AppListTile(
                                title: Text(
                                  (worker['workerName'] ??
                                          worker['hairDresserName'])
                                      .toString(),
                                ),
                                subTitle: Text(
                                  '${worker['serviceCount'] ?? ''} services',
                                ),
                                trailing: Text(
                                  _money(
                                    worker['totalPay'] ??
                                        worker['totalHairDresserAmount'],
                                  ),
                                ),
                              );
                            },
                          ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
