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
      title: Text(widget.title),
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
                      'Choose a service',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Select a hairstyle, washing or kuchambua to start an order.',
                      style: TextStyle(color: Color(0xFF6B7280)),
                    ),
                    const SizedBox(height: 20),
                    AppInputText.search(
                      controller: _search,
                      label: 'Search services',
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
