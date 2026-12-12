import 'package:flutter/material.dart';
import 'package:gugu/src/functions/moneyFormatter.dart';
import 'package:gugu/src/gateway/categories.dart';
import 'package:gugu/src/widgets/app_card.dart';
import 'package:gugu/src/utils/routes/route-names.dart';

class AvailableHairStyles extends StatefulWidget {
  final String searchQuery;
  final hairDressers? gateway;
  final bool sliver;
  const AvailableHairStyles({
    super.key,
    this.searchQuery = '',
    this.gateway,
    this.sliver = false,
  });
  @override
  State<AvailableHairStyles> createState() => AvailableHairStylesState();
}

class AvailableHairStylesState extends State<AvailableHairStyles> {
  late final _gateway = widget.gateway ?? hairDressers();
  List<Map<String, dynamic>> _services = [];
  bool _loading = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _gateway.getStyles(context);
      if (!mounted) return;
      if (result['hairStyle'] is! List) {
        throw Exception('Service data is unavailable.');
      }
      setState(() {
        _services = List<Map<String, dynamic>>.from(result['hairStyle']);
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Could not load services. Check your connection and retry.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Widget _card(Map<String, dynamic> service) {
    final type = service['service_type'];
    return AppCard(
      onTap:
          () => Navigator.pushNamed(
            context,
            RouteNames.getContentsById,
            arguments: {
              'styleId': service['id'],
              'name': service['name'],
              'amount': service['amount'],
            },
          ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                type == 'washing'
                    ? Icons.water_drop_outlined
                    : type == 'kuchambua'
                    ? Icons.spa_outlined
                    : Icons.content_cut,
                color: Theme.of(context).colorScheme.primary,
                size: 28,
              ),
              const Icon(
                Icons.arrow_forward,
                size: 18,
                color: Color(0xFF6B7280),
              ),
            ],
          ),
          Text(
            (service['name'] ?? 'Service').toString(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          Text(
            (service['description'] ??
                    (type == 'hairdressing'
                        ? 'Choose a hairdresser to begin'
                        : 'Available alone or with a hairstyle'))
                .toString(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13),
          ),
          Text(
            formatMoney(service['amount']),
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = widget.searchQuery.trim().toLowerCase();
    final matches = _services
        .where(
          (service) =>
              '${service['name'] ?? ''} ${service['description'] ?? ''} ${service['service_type'] ?? 'hairdressing'}'
                  .toLowerCase()
                  .contains(query),
        )
        .toList(growable: false);
    Widget? state;
    if (_loading) {
      state = const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (_error != null)
      state = Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.cloud_off_outlined, size: 40),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center),
            TextButton(onPressed: reload, child: const Text('Retry')),
          ],
        ),
      );
    else if (matches.isEmpty)
      state = Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const Icon(Icons.search_off, size: 40, color: Color(0xFF6B7280)),
            const SizedBox(height: 12),
            Text(
              query.isEmpty
                  ? 'No services are configured for this branch.'
                  : 'No services match your search.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    if (state != null) {
      return widget.sliver ? SliverToBoxAdapter(child: state) : state;
    }
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    if (widget.sliver) {
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        sliver: SliverLayoutBuilder(
          builder:
              (context, constraints) => SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _card(matches[index]),
                  childCount: matches.length,
                ),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount:
                      constraints.crossAxisExtent >= 900
                          ? 4
                          : constraints.crossAxisExtent >= 600
                          ? 3
                          : 2,
                  mainAxisExtent: 236 * scale,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
              ),
        ),
      );
    }
    return LayoutBuilder(
      builder:
          (context, constraints) => GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: constraints.maxWidth >= 600 ? 3 : 2,
              mainAxisExtent: 236 * scale,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: matches.length,
            itemBuilder: (context, index) => _card(matches[index]),
          ),
    );
  }
}
