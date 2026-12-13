import 'package:gugu/src/localization/app_language.dart';
import 'package:flutter/material.dart';
import 'package:gugu/src/screens/models/available_hairStyle/available_hairStyle.dart';
import 'package:gugu/src/gateway/categories.dart';
import 'package:gugu/src/widgets/app_input_text.dart';

class Dashboard extends StatefulWidget {
  final String title;
  final hairDressers? gateway;
  const Dashboard({super.key, this.title = 'Gugu Beauty', this.gateway});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final _search = TextEditingController();
  final _servicesKey = GlobalKey<AvailableHairStylesState>();
  String _query = '';
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(
      title: Text(context.tr(widget.title)),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
    ),
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: () => _servicesKey.currentState?.reload() ?? Future.value(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Choose a service'),
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    AppInputText.search(
                      controller: _search,
                      label: context.tr('Search services'),
                      onChanged:
                          (value) => setState(() {
                            _query = value;
                          }),
                    ),
                  ],
                ),
              ),
            ),
            AvailableHairStyles(
              key: _servicesKey,
              gateway: widget.gateway,
              searchQuery: _query,
              sliver: true,
            ),
          ],
        ),
      ),
    ),
  );
}
