import 'dart:math';
import 'package:flutter/material.dart';
import 'package:gugu/src/gateway/categories.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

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
}

class _ContentsByIdState extends State<ContentsById> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController(), _phone = TextEditingController();
  late final _gateway = widget.gateway ?? hairDressers();
  final List<_ServiceLine> _lines = [_ServiceLine()];
  List<Map<String, dynamic>> _services = [];
  bool _loading = true, _saving = false;
  String? _error;
  late final String _receipt =
      (100000 + Random.secure().nextInt(900000)).toString();
  late final String _request =
      '${DateTime.now().microsecondsSinceEpoch}_${Random.secure().nextInt(1000000000)}';
  Map<String, dynamic>? _saved;
  double _amount(dynamic value) => double.tryParse(value.toString()) ?? 0;
  String _money(dynamic value) => 'TZS ${_amount(value).toStringAsFixed(2)}';
  String _category(dynamic value) =>
      value == 'washing'
          ? 'Washing'
          : value == 'kuchambua'
          ? 'Kuchambua'
          : 'Hairstyle';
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
      if (mounted)
        setState(() {
          _error = error.toString();
          _loading = false;
        });
    }
  }

  Future<void> _selectService(_ServiceLine line, String? id) async {
    setState(() {
      line.serviceId = id;
      line.workerId = null;
      line.workers = [];
      line.loading = id != null;
      _error = null;
    });
    if (id == null) return;
    try {
      final result = await _gateway.getHairDresserById(context, id);
      if (!mounted || !_lines.contains(line) || line.serviceId != id) return;
      setState(() {
        line.workers = List<Map<String, dynamic>>.from(
          result['hairDresser'] ?? [],
        );
        line.loading = false;
      });
    } catch (error) {
      if (mounted && _lines.contains(line) && line.serviceId == id)
        setState(() {
          _error = error.toString();
          line.loading = false;
        });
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
    if (_saving || !_formKey.currentState!.validate()) return;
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
      if (mounted)
        setState(() {
          _error = error.toString();
        });
    } finally {
      if (mounted)
        setState(() {
          _saving = false;
        });
    }
  }

  Future<void> _print() async {
    final order = _saved!;
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat(
          58 * PdfPageFormat.mm,
          240 * PdfPageFormat.mm,
        ),
        margin: const pw.EdgeInsets.all(8),
        build:
            (_) => [
              pw.Text(
                'GUGU BEAUTY SALOON',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.Text('Receipt: ${order['receiptNumber']}'),
              pw.Text('Customer: ${order['name']}'),
              pw.Text('Phone: ${order['phone']}'),
              pw.Text('Business date: ${order['date']}'),
              pw.Divider(),
              ...List<Map<String, dynamic>>.from(order['services']).expand(
                (line) => [
                  pw.Text('${line['name']}'),
                  pw.Text('Worker: ${line['workerName']}'),
                  pw.Text(_money(line['amount'])),
                  pw.SizedBox(height: 6),
                ],
              ),
              pw.Divider(),
              pw.Text(
                'TOTAL: ${_money(order['totalAmount'])}',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.Text('Thank you for choosing Gugu Beauty Saloon.'),
            ],
      ),
    );
    await Printing.layoutPdf(onLayout: (_) => document.save());
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = _lines.fold<double>(
      0,
      (sum, line) => sum + _amount(_service(line)?['amount'] ?? 0),
    );
    return Scaffold(
      appBar: AppBar(title: Text(_saved == null ? 'New order' : 'Order saved')),
      body: SafeArea(
        child:
            _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    if (_saved != null) ...[
                      Text(
                        'Receipt ${_saved!['receiptNumber']}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text('${_saved!['name']} · ${_saved!['phone']}'),
                      ...List<Map<String, dynamic>>.from(
                        _saved!['services'],
                      ).map(
                        (line) => ListTile(
                          title: Text(line['name'].toString()),
                          subtitle: Text(
                            '${_category(line['serviceType'])} · ${line['workerName']}',
                          ),
                          trailing: Text(_money(line['amount'])),
                        ),
                      ),
                      Text(
                        'Total: ${_money(_saved!['totalAmount'])}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _print,
                        icon: const Icon(Icons.print),
                        label: const Text('Print receipt'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Done'),
                      ),
                    ] else if (_services.isEmpty) ...[
                      const Text(
                        'No services are configured for this branch. Add services and prices in admin first.',
                      ),
                      TextButton(onPressed: _load, child: const Text('Retry')),
                    ] else
                      Form(
                        key: _formKey,
                        child: AbsorbPointer(
                          absorbing: _saving,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Choose a hairstyle, washing or kuchambua. You can order washing or kuchambua alone, or add them to a hairstyle on one receipt.',
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _name,
                                decoration: InputDecoration(
                                  labelText: 'Customer name',
                                ),
                                validator:
                                    (value) =>
                                        value == null || value.trim().isEmpty
                                            ? 'Enter the customer name'
                                            : null,
                              ),
                              TextFormField(
                                controller: _phone,
                                keyboardType: TextInputType.phone,
                                decoration: InputDecoration(labelText: 'Phone'),
                                validator:
                                    (value) =>
                                        value == null ||
                                                !RegExp(
                                                  r'^\+?\d[\d\s-]{7,28}$',
                                                ).hasMatch(value.trim())
                                            ? 'Enter a valid phone number'
                                            : null,
                              ),
                              ..._lines.asMap().entries.map((entry) {
                                final line = entry.value,
                                    service = _service(entry.value);
                                return Card(
                                  key: ObjectKey(line),
                                  margin: const EdgeInsets.only(top: 16),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          entry.key == 0
                                              ? 'Selected service'
                                              : _category(
                                                service?['service_type'],
                                              ),
                                          style:
                                              Theme.of(
                                                context,
                                              ).textTheme.titleMedium,
                                        ),
                                        if (entry.key == 0)
                                          DropdownButtonFormField<String>(
                                            // Keep compatibility with the Flutter versions supported by this project.
                                            // ignore: deprecated_member_use
                                            value: line.serviceId,
                                            isExpanded: true,
                                            decoration: InputDecoration(
                                              labelText: 'Service',
                                            ),
                                            items:
                                                _services
                                                    .where(
                                                      (service) =>
                                                          !_lines.any(
                                                            (other) =>
                                                                other != line &&
                                                                other.serviceId ==
                                                                    service['id']
                                                                        .toString(),
                                                          ),
                                                    )
                                                    .map(
                                                      (
                                                        service,
                                                      ) => DropdownMenuItem(
                                                        value:
                                                            service['id']
                                                                .toString(),
                                                        child: Text(
                                                          '${service['name']} · ${_category(service['service_type'])}',
                                                          overflow:
                                                              TextOverflow
                                                                  .ellipsis,
                                                        ),
                                                      ),
                                                    )
                                                    .toList(),
                                            onChanged:
                                                (id) =>
                                                    _selectService(line, id),
                                            validator:
                                                (value) =>
                                                    value == null
                                                        ? 'Choose a service'
                                                        : null,
                                          )
                                        else
                                          Text(
                                            service?['name']?.toString() ?? '',
                                          ),
                                        if (line.loading)
                                          const LinearProgressIndicator(),
                                        DropdownButtonFormField<String>(
                                          // ignore: deprecated_member_use
                                          value: line.workerId,
                                          isExpanded: true,
                                          decoration: InputDecoration(
                                            labelText:
                                                (service?['service_type'] ??
                                                            'hairdressing') ==
                                                        'hairdressing'
                                                    ? 'Hairdresser'
                                                    : service?['service_type'] ==
                                                        'washing'
                                                    ? 'Washer'
                                                    : 'Mchambuzi',
                                          ),
                                          items:
                                              line.workers
                                                  .map(
                                                    (
                                                      worker,
                                                    ) => DropdownMenuItem(
                                                      value:
                                                          worker['hairdresserId']
                                                              .toString(),
                                                      child: Text(
                                                        worker['hairDresserName']
                                                            .toString(),
                                                        overflow:
                                                            TextOverflow
                                                                .ellipsis,
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                          onChanged:
                                              line.loading
                                                  ? null
                                                  : (id) => setState(() {
                                                    line.workerId = id;
                                                  }),
                                          validator:
                                              (value) =>
                                                  value == null
                                                      ? 'Choose an eligible worker'
                                                      : null,
                                        ),
                                        if (line.serviceId != null &&
                                            !line.loading &&
                                            line.workers.isEmpty)
                                          const Text(
                                            'No eligible workers. Enable a worker for this service in admin.',
                                          ),
                                        if (service != null)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 12,
                                            ),
                                            child: Text(
                                              'Price: ${_money(service['amount'])} · Worker pay: ${_money(service['hairDresserAmount'])}',
                                            ),
                                          ),
                                        if (entry.key > 0)
                                          TextButton(
                                            onPressed:
                                                () => setState(() {
                                                  _lines.remove(line);
                                                }),
                                            child: const Text('Remove service'),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                              for (final type in ['washing', 'kuchambua'])
                                if (_service(_lines.first)?['service_type'] !=
                                    type)
                                  CheckboxListTile(
                                    title: Text(
                                      type == 'washing'
                                          ? 'Washing (optional)'
                                          : 'Kuchambua (optional)',
                                    ),
                                    subtitle: Text(
                                      _addons(type).length == 1
                                          ? _money(
                                            _addons(type).single['amount'],
                                          )
                                          : 'Configure one service for this add-on in admin.',
                                    ),
                                    value: _lines.any(
                                      (line) =>
                                          _service(line)?['service_type'] ==
                                          type,
                                    ),
                                    onChanged:
                                        _addons(type).length == 1 && !_saving
                                            ? (value) => _toggleAddon(
                                              type,
                                              value ?? false,
                                            )
                                            : null,
                                  ),
                              Text(
                                'Total: ${_money(total)}',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed:
                                    _saving ||
                                            _lines.any((line) => line.loading)
                                        ? null
                                        : _submit,
                                child: Text(_saving ? 'Saving…' : 'Save order'),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
      ),
    );
  }
}
