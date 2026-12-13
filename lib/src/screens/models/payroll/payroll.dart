import 'package:gugu/src/localization/app_language.dart';
import 'package:gugu/src/utils/business_date.dart';
import 'package:flutter/material.dart';
import 'package:gugu/src/gateway/categories.dart';
import 'package:intl/intl.dart';
import 'package:gugu/src/functions/moneyFormatter.dart';
import 'package:gugu/src/widgets/app_input_text.dart';
import 'package:gugu/src/widgets/app_card.dart';

class Payroll extends StatefulWidget {
  final hairDressers? gateway;
  const Payroll({super.key, this.gateway});
  @override
  State<Payroll> createState() => _PayrollState();
}

class _PayrollState extends State<Payroll> {
  static const _types = ['hairdressing', 'washing', 'kuchambua'];
  static const _labels = ['Hairdressers', 'Washers', 'Wachambuzi'];
  static const _icons = [
    Icons.content_cut,
    Icons.water_drop_outlined,
    Icons.back_hand_outlined,
  ];
  final _search = TextEditingController();
  late final _gateway = widget.gateway ?? hairDressers();
  List<Map<String, dynamic>> _rows = [];
  int _selected = 0, _request = 0;
  bool _loading = true;
  bool _hasDiscrepancy = false;
  String? _error;
  late DateTime _date;
  void _showWorker(Map<String, dynamic> worker) {
    final workerId = (worker['workerId'] ?? worker['hairDresserId']).toString();
    final name = _workerName(worker);
    final date = DateFormat('yyyy-MM-dd').format(_date);
    final category = _types[_selected];
    showDialog<void>(
      context: context,
      builder:
          (context) => _WorkerServicesDialog(
            name: name,
            load:
                (context, offset) => _gateway.getWorkerServices(
                  context,
                  workerId: workerId,
                  serviceType: category,
                  date: date,
                  offset: offset,
                ),
          ),
    );
  }

  String _workerName(Map<String, dynamic> row) =>
      (row['workerName'] ?? row['hairDresserName'] ?? '—').toString();

  Object? _workerPay(Map<String, dynamic> row) =>
      row['totalPay'] ?? row['totalHairDresserAmount'];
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
        query.isEmpty
            ? _rows
            : _rows
                .where((row) => _workerName(row).toLowerCase().contains(query))
                .toList();
    final total = _rows.fold<num>(
      0,
      (sum, row) => sum + (num.tryParse(_workerPay(row).toString()) ?? 0),
    );
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dateLabel = MaterialLocalizations.of(
      context,
    ).formatShortMonthDay(_date);
    final scrollTabs =
        MediaQuery.sizeOf(context).width < 350 ||
        MediaQuery.textScalerOf(context).scale(14) > 16;
    final dateButton = Tooltip(
      message: context.tr('Choose business date'),
      child: TextButton.icon(
        onPressed: _pickDate,
        icon: const Icon(Icons.calendar_today_outlined, size: 18),
        label: Text(dateLabel),
        style: TextButton.styleFrom(foregroundColor: const Color(0xFF243857)),
      ),
    );
    return Theme(
      data: theme.copyWith(
        colorScheme: scheme.copyWith(
          surface: Colors.white,
          onSurface: const Color(0xFF172235),
          surfaceTint: Colors.transparent,
        ),
        scaffoldBackgroundColor: Colors.white,
        cardColor: Colors.white,
      ),
      child: DefaultTabController(
        length: _types.length,
        child: Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF172235),
            surfaceTintColor: Colors.transparent,
            title: Text(context.tr('Payroll')),
            actions: [
              IconButton(
                onPressed: _fetch,
                tooltip: context.tr('Refresh payroll'),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
            bottom: TabBar(
              isScrollable: scrollTabs,
              tabAlignment: scrollTabs ? TabAlignment.start : TabAlignment.fill,
              labelPadding: EdgeInsets.symmetric(
                horizontal: scrollTabs ? 12 : 4,
              ),
              labelColor: scheme.primary,
              unselectedLabelColor: const Color(0xFF475569),
              indicatorColor: scheme.primary,
              dividerColor: const Color(0xFFE5E7EB),
              tabs: [
                for (var index = 0; index < _labels.length; index++)
                  Tab(
                    height: 60,
                    icon: Icon(_icons[index], size: 18),
                    text: context.tr(_labels[index]),
                  ),
              ],
              onTap: (index) {
                if (_selected == index) return;
                _search.clear();
                setState(() => _selected = index);
                _fetch();
              },
            ),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: RefreshIndicator(
                  onRefresh: _fetch,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppCard(
                                color: const Color(0xFFF3F6FA),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child:
                                    _loading || _error != null
                                        ? Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            dateButton,
                                            Text(
                                              "${context.tr('Total payable')}: ${context.tr(_loading ? 'Loading…' : 'Unavailable')}",
                                            ),
                                          ],
                                        )
                                        : Row(
                                          children: [
                                            Expanded(
                                              child: Align(
                                                alignment: Alignment.centerLeft,
                                                child: dateButton,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.end,
                                                children: [
                                                  Text(
                                                    context.tr('Total payable'),
                                                    textAlign: TextAlign.end,
                                                    style:
                                                        theme
                                                            .textTheme
                                                            .bodySmall,
                                                  ),
                                                  Text(
                                                    formatMoney(total),
                                                    textAlign: TextAlign.end,
                                                    style: theme
                                                        .textTheme
                                                        .titleLarge
                                                        ?.copyWith(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: const Color(
                                                            0xFF172235,
                                                          ),
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                              ),
                              const SizedBox(height: 12),
                              AppInputText.search(
                                controller: _search,
                                label: context.tr('Search worker'),
                                onChanged: (_) => setState(() {}),
                              ),
                              if (_hasDiscrepancy) ...[
                                const SizedBox(height: 12),
                                AppCard(
                                  color: const Color(0xFFFFF6E5),
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.info_outline,
                                        color: Color(0xFF80520B),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          context.tr(
                                            'Payroll incomplete. Review in admin.',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (_loading || _error != null || filtered.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child:
                                  _loading
                                      ? const CircularProgressIndicator()
                                      : Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _error != null
                                                ? Icons.error_outline
                                                : query.isEmpty
                                                ? Icons.receipt_long_outlined
                                                : Icons.search_off_rounded,
                                            color: const Color(0xFF64748B),
                                            size: 32,
                                          ),
                                          const SizedBox(height: 10),
                                          Text(
                                            _error ??
                                                context.tr(
                                                  query.isEmpty
                                                      ? 'No payroll for this date.'
                                                      : 'No workers match your search.',
                                                ),
                                            textAlign: TextAlign.center,
                                          ),
                                          if (_error != null)
                                            TextButton(
                                              onPressed: _fetch,
                                              child: Text(context.tr('Retry')),
                                            ),
                                        ],
                                      ),
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          sliver: SliverList.builder(
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final worker = filtered[index];
                              final name = _workerName(worker);
                              return AppCard(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                onTap: () => _showWorker(worker),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          Text(
                                            "${context.tr('Services')}: ${worker['serviceCount'] ?? '—'}",
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color: const Color(
                                                    0xFF475569,
                                                  ),
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        formatMoney(
                                          _workerPay(worker),
                                          showCurrency: false,
                                        ),
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: context.tr('View'),
                                      onPressed: () => _showWorker(worker),
                                      style: IconButton.styleFrom(
                                        foregroundColor: scheme.primary,
                                      ),
                                      icon: const Icon(
                                        Icons.visibility_outlined,
                                        size: 20,
                                      ),
                                    ),
                                  ],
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
          ),
        ),
      ),
    );
  }
}

class _WorkerServicesDialog extends StatefulWidget {
  final String name;
  final Future<Map<String, dynamic>> Function(BuildContext, int) load;
  const _WorkerServicesDialog({required this.name, required this.load});

  @override
  State<_WorkerServicesDialog> createState() => _WorkerServicesDialogState();
}

class _WorkerServicesDialogState extends State<_WorkerServicesDialog> {
  late Future<Map<String, dynamic>> _request;
  int _offset = 0;

  @override
  void initState() {
    super.initState();
    _request = widget.load(context, _offset);
  }

  void _load(int offset) {
    setState(() {
      _offset = offset;
      _request = widget.load(context, offset);
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    title: Text(widget.name),
    content: SizedBox(
      width: 420,
      height: 320,
      child: FutureBuilder<Map<String, dynamic>>(
        future: _request,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => _load(_offset),
                child: Text(context.tr('Retry')),
              ),
            );
          }
          final result = snapshot.data!;
          final rows = List<Map<String, dynamic>>.from(result['services']);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('Customers served'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 12),
              Expanded(
                child:
                    rows.isEmpty
                        ? Center(
                          child: Text(
                            context.tr('No services for this worker.'),
                          ),
                        )
                        : ListView.builder(
                          itemCount: rows.length,
                          itemBuilder: (context, index) {
                            final row = rows[index];
                            return AppCard(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    row['customerName']?.toString() ?? '—',
                                    style:
                                        Theme.of(context).textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    [
                                      row['serviceName'],
                                      row['receiptNumber'],
                                      row['date'],
                                    ].whereType<Object>().join(' · '),
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    formatMoney(row['payable']),
                                    textAlign: TextAlign.end,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
              ),
              if (_offset > 0 || result['hasMore'] == true)
                Wrap(
                  children: [
                    TextButton(
                      onPressed: _offset > 0 ? () => _load(_offset - 50) : null,
                      child: Text(context.tr('Previous')),
                    ),
                    TextButton(
                      onPressed:
                          result['hasMore'] == true
                              ? () => _load(_offset + 50)
                              : null,
                      child: Text(context.tr('Next')),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.tr('Close')),
      ),
    ],
  );
}
