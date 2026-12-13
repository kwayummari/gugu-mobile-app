import 'package:gugu/src/localization/app_language.dart';
import 'package:gugu/src/widgets/printableData.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:gugu/src/gateway/categories.dart';
import 'package:printing/printing.dart';
import 'package:gugu/src/widgets/app_input_text.dart';
import 'package:gugu/src/widgets/app_card.dart';
import 'package:gugu/src/widgets/app_button.dart';
import 'package:gugu/src/functions/moneyFormatter.dart';

class ContentsById extends StatefulWidget {
  final dynamic styleId;
  final String name;
  final String amount;
  final hairDressers? gateway;
  const ContentsById({
    super.key,
    required this.styleId,
    required this.name,
    required this.amount,
    this.gateway,
  });
  @override
  State<ContentsById> createState() => _ContentsByIdState();
}

class _ServiceLine {
  String? serviceId;
  String? workerId;
  List<Map<String, dynamic>> workers = [];
  bool loading = false;
  bool loadFailed = false;
  final search = TextEditingController();
}

class _ContentsByIdState extends State<ContentsById> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController(), _phone = TextEditingController();
  late final _gateway = widget.gateway ?? hairDressers();
  final List<_ServiceLine> _lines = [_ServiceLine()];
  List<Map<String, dynamic>> _services = [];
  bool _loading = true, _saving = false;
  int _stage = 0;
  String? _error;
  late final String _receipt =
      (100000 + Random.secure().nextInt(900000)).toString();
  late final String _request =
      '${DateTime.now().microsecondsSinceEpoch}_${Random.secure().nextInt(1000000000)}';
  Map<String, dynamic>? _saved;
  double _amount(dynamic value) => double.tryParse(value.toString()) ?? 0;
  String _money(dynamic value) => formatMoney(value);
  Map<String, dynamic>? _service(_ServiceLine line) {
    for (final service in _services) {
      if (service['id'].toString() == line.serviceId) return service;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _gateway.getStyles(context);
      if (!mounted) return;
      setState(() {
        _services = List<Map<String, dynamic>>.from(result['hairStyle'] ?? []);
        _loading = false;
      });
      if (_services.any(
        (service) => service['id'].toString() == widget.styleId.toString(),
      )) {
        await _selectService(_lines.first, widget.styleId.toString());
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _selectService(_ServiceLine line, String? id) async {
    setState(() {
      line.serviceId = id;
      line.workerId = null;
      line.workers = [];
      line.loading = id != null;
      line.loadFailed = false;
      _error = null;
    });
    if (id == null) return;
    try {
      final result = await _gateway.getHairDresserById(context, id);
      if (!mounted || !_lines.contains(line) || line.serviceId != id) return;
      setState(() {
        line.workers = List<Map<String, dynamic>>.from(result['hairDresser']);
        line.loading = false;
      });
    } catch (error) {
      if (mounted && _lines.contains(line) && line.serviceId == id) {
        setState(() {
          line.loadFailed = true;
          line.loading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> _addons(String type) =>
      _services.where((service) => service['service_type'] == type).toList();

  Future<void> _toggleAddon(String type, bool enabled) async {
    final existing =
        _lines
            .where((line) => _service(line)?['service_type'] == type)
            .toList();
    if (!enabled) {
      setState(() {
        _lines.removeWhere(existing.contains);
        for (final line in existing) {
          line.search.dispose();
        }
      });
      return;
    }
    final choices = _addons(type);
    if (choices.length != 1 || existing.isNotEmpty) return;
    final line = _ServiceLine();
    setState(() {
      _lines.add(line);
    });
    await _selectService(line, choices.single['id'].toString());
  }

  Future<void> _submit() async {
    if (_saving ||
        _stage != 2 ||
        _lines.any(
          (line) =>
              line.serviceId == null || line.workerId == null || line.loading,
        )) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final services =
          _lines
              .map(
                (line) => <String, dynamic>{
                  'serviceId': int.parse(line.serviceId!),
                  'workerId': int.parse(line.workerId!),
                },
              )
              .toList();
      final result = await _gateway.makeMultiServiceOrder(
        context,
        _name.text.trim(),
        _phone.text.trim(),
        services,
        _receipt,
        _request,
      );
      if (!mounted) return;
      setState(() {
        _saved = Map<String, dynamic>.from(result['order']);
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  Future<void> _print() async {
    await Printing.layoutPdf(onLayout: (_) => buildReceiptPdf(_saved!));
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    for (final line in _lines) {
      line.search.dispose();
    }
    super.dispose();
  }

  double get _total => _lines.fold(
    0.0,
    (sum, line) => sum + _amount(_service(line)?['amount'] ?? 0),
  );
  bool get _ready =>
      !_saving &&
      (_stage == 0
          ? _lines.first.workerId != null && !_lines.first.loading
          : _lines.every((line) => line.workerId != null && !line.loading));
  String _workerName(_ServiceLine line) {
    for (final worker in line.workers) {
      if (worker['hairdresserId'].toString() == line.workerId) {
        return worker['hairDresserName'].toString();
      }
    }
    return '';
  }

  void _back() {
    if (_saving) return;
    if (_stage == 0) {
      Navigator.maybePop(context);
      return;
    }
    setState(() {
      _stage--;
      _error = null;
    });
  }

  void _next() {
    if (!_ready) return;
    if (_stage == 2) {
      if (_formKey.currentState?.validate() ?? false) {
        FocusScope.of(context).unfocus();
        _showReview();
      }
      return;
    }
    setState(() {
      _stage++;
      _error = null;
    });
  }

  Widget _workerCards(_ServiceLine line) {
    final type = _service(line)?['service_type'] ?? 'hairdressing';
    final label =
        type == 'washing'
            ? context.tr('Search washers')
            : type == 'kuchambua'
            ? context.tr('Search wachambuzi')
            : context.tr('Search hairdressers');
    final query = line.search.text.trim().toLowerCase();
    final workers = line.workers
        .where(
          (worker) => worker['hairDresserName']
              .toString()
              .toLowerCase()
              .contains(query),
        )
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppInputText.search(
          key: ValueKey('worker-search-${line.serviceId}'),
          controller: line.search,
          label: label,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        if (line.loading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (line.workers.isEmpty) ...[
          Text(
            context.tr(
              line.loadFailed
                  ? 'Could not load workers.'
                  : 'No workers with the matching role are available at this branch.',
            ),
          ),
          TextButton(
            onPressed: () => _selectService(line, line.serviceId),
            child: Text(context.tr('Retry workers')),
          ),
        ] else if (workers.isEmpty)
          Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              context.tr('No workers match your search.'),
              textAlign: TextAlign.center,
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 600 ? 3 : 2;
              final width =
                  (constraints.maxWidth - 12 * (columns - 1)) / columns;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final worker in workers)
                    SizedBox(
                      width: width,
                      height:
                          164 *
                          MediaQuery.textScalerOf(
                            context,
                          ).scale(1).clamp(1.0, 1.5),
                      child: AppCard(
                        selected:
                            line.workerId == worker['hairdresserId'].toString(),
                        semanticLabel: worker['hairDresserName'].toString(),
                        onTap:
                            _saving
                                ? null
                                : () => setState(() {
                                  line.workerId =
                                      worker['hairdresserId'].toString();
                                  _error = null;
                                }),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              line.workerId ==
                                      worker['hairdresserId'].toString()
                                  ? Icons.check_circle
                                  : Icons.person_outline,
                              size: 40,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              worker['hairDresserName'].toString(),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }

  List<Widget> _extras() {
    final textTheme = Theme.of(context).textTheme;
    final mainType = _service(_lines.first)?['service_type'];
    return [
      for (final type in ['washing', 'kuchambua'])
        if (mainType != type) ...[
          Builder(
            builder: (context) {
              final isWashing = type == 'washing';
              final addons = _addons(type);
              final selected = _lines.any(
                (line) => _service(line)?['service_type'] == type,
              );
              return AppCard(
                selected: selected,
                padding: EdgeInsets.zero,
                child: CheckboxListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  secondary: CircleAvatar(
                    backgroundColor: const Color(0xFFEAF0F7),
                    foregroundColor: const Color(0xFF344968),
                    child: Icon(
                      isWashing
                          ? Icons.water_drop_outlined
                          : Icons.back_hand_outlined,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    context.tr(
                      isWashing ? 'Washing (optional)' : 'Kuchambua (optional)',
                    ),
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    addons.length == 1
                        ? _money(addons.single['amount'])
                        : context.tr('Unavailable'),
                    style: textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF475569),
                    ),
                  ),
                  value: selected,
                  onChanged:
                      addons.length == 1 && !_saving
                          ? (value) => _toggleAddon(type, value ?? false)
                          : null,
                ),
              );
            },
          ),
          for (final line in _lines.skip(1))
            if (_service(line)?['service_type'] == type) ...[
              const SizedBox(height: 12),
              Text(
                context.tr(
                  type == 'washing' ? 'Select washer' : 'Select mchambuzi',
                ),
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              _workerCards(line),
            ],
          const SizedBox(height: 10),
        ],
    ];
  }

  Future<void> _showReview() async {
    var submitting = false;
    String? submissionError;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => StatefulBuilder(
            builder:
                (dialogContext, updateDialog) => PopScope(
                  canPop: !submitting,
                  child: AlertDialog(
                    backgroundColor: Colors.white,
                    surfaceTintColor: Colors.transparent,
                    scrollable: true,
                    title: Text(dialogContext.tr('Review order')),
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${dialogContext.tr('Customer')}: ${_name.text.trim()}',
                          style: Theme.of(dialogContext).textTheme.titleSmall,
                        ),
                        Text(
                          '${dialogContext.tr('Phone')}: ${_phone.text.trim()}',
                        ),
                        const Divider(height: 24),
                        for (final line in _lines)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _service(line)?['name'].toString() ??
                                            '',
                                        style:
                                            Theme.of(
                                              dialogContext,
                                            ).textTheme.titleSmall,
                                      ),
                                      Text(_workerName(line)),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: Text(
                                    _money(_service(line)?['amount']),
                                    textAlign: TextAlign.end,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const Divider(),
                        Text(
                          '${dialogContext.tr('Total')}: ${_money(_total)}',
                          textAlign: TextAlign.end,
                          style: Theme.of(dialogContext).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        if (submissionError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              submissionError!,
                              style: TextStyle(
                                color:
                                    Theme.of(dialogContext).colorScheme.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed:
                            submitting
                                ? null
                                : () => Navigator.pop(dialogContext),
                        child: Text(dialogContext.tr('Cancel')),
                      ),
                      OutlinedButton(
                        onPressed:
                            submitting
                                ? null
                                : () async {
                                  if (submitting) return;
                                  updateDialog(() {
                                    submitting = true;
                                    submissionError = null;
                                  });
                                  await _submit();
                                  if (!dialogContext.mounted) return;
                                  if (_saved != null) {
                                    Navigator.pop(dialogContext);
                                  } else {
                                    updateDialog(() {
                                      submitting = false;
                                      submissionError = _error;
                                    });
                                  }
                                },
                        child: Text(
                          dialogContext.tr(
                            submitting ? 'Saving…' : 'Confirm order',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = _service(_lines.first);
    final workerTitle =
        (service?['service_type'] ?? 'hairdressing') == 'hairdressing'
            ? context.tr('Select hairdresser')
            : service?['service_type'] == 'washing'
            ? context.tr('Select washer')
            : context.tr('Select mchambuzi');
    final titles = [
      workerTitle,
      context.tr('Extra services'),
      context.tr('Customer details'),
    ];
    return PopScope(
      canPop: !_saving && (_stage == 0 || _saved != null),
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text(
            _saved == null ? titles[_stage] : context.tr('Order saved'),
          ),
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            onPressed:
                _saving
                    ? null
                    : _saved != null
                    ? () => Navigator.maybePop(context)
                    : _back,
            tooltip: context.tr('Back'),
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: SafeArea(
          child:
              _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                    key: ValueKey('checkout-stage-$_stage'),
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_error != null)
                        Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      if (_saved != null) ...[
                        Text(
                          '${context.tr('Receipt')} ${_saved!['receiptNumber']}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text('${_saved!['name']} · ${_saved!['phone']}'),
                        for (final line in List<Map<String, dynamic>>.from(
                          _saved!['services'],
                        ))
                          ListTile(
                            title: Text(line['name'].toString()),
                            subtitle: Text(
                              '${context.tr('Worker')}: ${line['workerName']}',
                            ),
                            trailing: Text(_money(line['amount'])),
                          ),
                        Text(
                          '${context.tr('Total')}: ${_money(_saved!['totalAmount'])}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        ElevatedButton.icon(
                          onPressed: _print,
                          icon: const Icon(Icons.print),
                          label: Text(context.tr('Print receipt')),
                        ),
                        TextButton(
                          onPressed: () => Navigator.maybePop(context),
                          child: Text(context.tr('Done')),
                        ),
                      ] else if (service == null) ...[
                        Text(
                          context.tr(
                            'Service unavailable. Go back to choose another.',
                          ),
                        ),
                        TextButton(
                          onPressed: _load,
                          child: Text(context.tr('Retry')),
                        ),
                      ] else ...[
                        LinearProgressIndicator(
                          value: (_stage + 2) / 5,
                          color: Theme.of(context).colorScheme.primary,
                          backgroundColor: const Color(0xFFE5E7EB),
                        ),
                        const SizedBox(height: 16),
                        if (_stage == 1)
                          AppCard(
                            color: const Color(0xFFF3F6FA),
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.receipt_long_outlined,
                                  color: Color(0xFF344968),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    service['name'].toString(),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Text(
                            service['name'].toString(),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        const SizedBox(height: 16),
                        if (_stage == 0) ...[_workerCards(_lines.first)],
                        if (_stage == 1) ..._extras(),
                        if (_stage == 2)
                          Form(
                            key: _formKey,
                            child: Column(
                              children: [
                                AppInputText(
                                  textfieldcontroller: _name,
                                  label: context.tr('Customer name'),
                                  validate:
                                      (value) =>
                                          value == null || value.trim().isEmpty
                                              ? context.tr(
                                                'Enter the customer name',
                                              )
                                              : null,
                                ),
                                const SizedBox(height: 16),
                                AppInputText(
                                  textfieldcontroller: _phone,
                                  label: context.tr('Phone'),
                                  isPhone: true,
                                  validate:
                                      (value) =>
                                          value == null ||
                                                  !RegExp(
                                                    r'^\+?\d[\d\s-]{7,28}$',
                                                  ).hasMatch(value.trim())
                                              ? context.tr(
                                                'Enter a valid phone number',
                                              )
                                              : null,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
        ),
        bottomNavigationBar:
            _saved != null || _loading || service == null
                ? null
                : SafeArea(
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${context.tr('Total')}: ${_money(_total)}',
                          textAlign: TextAlign.end,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            OutlinedButton(
                              onPressed: _saving ? null : _back,
                              child: Text(context.tr('Back')),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: AppButton(
                                onPress: _ready ? _next : null,
                                label:
                                    _saving
                                        ? context.tr('Saving…')
                                        : _stage == 2
                                        ? context.tr('Review order')
                                        : context.tr('Continue'),
                                bcolor: Theme.of(context).colorScheme.primary,
                                textColor:
                                    Theme.of(context).colorScheme.primary,
                                borderRadius: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
      ),
    );
  }
}
