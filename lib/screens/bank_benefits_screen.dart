import 'package:flutter/material.dart';

import '../data/bank_data.dart';
import '../models/bank_info.dart';

class BankBenefitsScreen extends StatelessWidget {
  const BankBenefitsScreen({super.key});

  static const _teal = Color(0xFF1B3A38);
  static const _lime = Color(0xFFD4FF5C);
  static const _mint = Color(0xFF7FD9A8);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F6),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _header(context)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.78,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => _BankCard(bank: bankData[index]),
                childCount: bankData.length,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 44, 16, 20),
      decoration: const BoxDecoration(
        color: _teal,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          ),
          const SizedBox(width: 4),
          const Expanded(
            child: Text(
              'Bank Benefits',
              style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _lime.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _lime.withValues(alpha: 0.4)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.info_outline, color: _mint, size: 14),
                const SizedBox(width: 5),
                Text(
                  '${bankData.length} banks',
                  style: TextStyle(color: _mint, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BankCard extends StatelessWidget {
  const _BankCard({required this.bank});

  final BankInfo bank;

  static const _teal = Color(0xFF1B3A38);
  static const _mint = Color(0xFF7FD9A8);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showBankModal(context),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Logo circle
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F5F4),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE3EEEC), width: 1.5),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      bank.logoPath,
                      fit: BoxFit.contain,
                      errorBuilder: (context, e, s) => Center(
                        child: Text(
                          bank.name[0],
                          style: const TextStyle(color: _teal, fontSize: 22, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                bank.name,
                maxLines: 2,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _teal, fontWeight: FontWeight.w800, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: Text(
                  bank.shortDescription,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFF7A8987), fontSize: 11, height: 1.4),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => _showBankModal(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: _mint,
                    foregroundColor: _teal,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                  child: const Text('Check Info'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showBankModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BankDetailModal(bank: bank),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Modal bottom sheet with 3 tabs
// ──────────────────────────────────────────────────────────────

class _BankDetailModal extends StatefulWidget {
  const _BankDetailModal({required this.bank});
  final BankInfo bank;

  @override
  State<_BankDetailModal> createState() => _BankDetailModalState();
}

class _BankDetailModalState extends State<_BankDetailModal>
    with SingleTickerProviderStateMixin {
  static const _teal = Color(0xFF1B3A38);
  static const _lavender = Color(0xFFC9BFEA);
  static const _lime = Color(0xFFD4FF5C);
  static const _mint = Color(0xFF7FD9A8);

  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bank = widget.bank;
    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (_, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Drag handle
            Container(
              margin: const EdgeInsets.only(top: 10),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFDDE3E2),
                borderRadius: BorderRadius.circular(4),
              ),
            ),

            // Bank header row
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF0F5F4),
                      shape: BoxShape.circle,
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        bank.logoPath,
                        fit: BoxFit.contain,
                        errorBuilder: (context, e, s) => Center(
                          child: Text(
                            bank.name[0],
                            style: const TextStyle(color: _teal, fontSize: 22, fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bank.name,
                          style: const TextStyle(color: _teal, fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          bank.shortDescription,
                          maxLines: 2,
                          style: const TextStyle(color: Color(0xFF7A8987), fontSize: 12, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: _teal),
                  ),
                ],
              ),
            ),

            // Tabs
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F5F4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TabBar(
                controller: _tabController,
                padding: const EdgeInsets.all(4),
                indicator: BoxDecoration(
                  color: _teal,
                  borderRadius: BorderRadius.circular(9),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: _lime,
                unselectedLabelColor: _teal,
                labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
                unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11),
                dividerColor: Colors.transparent,
                tabs: const [
                  Tab(text: 'FD / RD / SIP'),
                  Tab(text: 'Credit Cards'),
                  Tab(text: 'Benefits'),
                ],
              ),
            ),

            const SizedBox(height: 4),

            // Disclaimer
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E7),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFFE08A)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Color(0xFFB07E00), size: 14),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        BankInfo.rateDisclaimer.replaceAll('⚠ ', ''),
                        style: const TextStyle(color: Color(0xFF7A6100), fontSize: 10.5, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Tab content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _RatesTab(bank: bank),
                  _BulletTab(
                    items: bank.creditCardHighlights,
                    emptyMessage: 'No credit card details available.',
                    accentColor: _lavender,
                  ),
                  _BulletTab(
                    items: bank.benefits,
                    emptyMessage: 'No benefit details available.',
                    accentColor: _mint,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// FD/RD/SIP rates table tab
// ──────────────────────────────────────────────────────────────

class _RatesTab extends StatelessWidget {
  const _RatesTab({required this.bank});
  final BankInfo bank;

  static const _teal = Color(0xFF1B3A38);
  

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('FD', bank.fdRate, bank.fdTenure, bank.fdMinAmount),
      ('RD', bank.rdRate, bank.rdTenure, bank.rdMinAmount),
      ('SIP*', bank.sipRate, bank.sipTenure, bank.sipMinAmount),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8EEED)),
          boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 12, offset: Offset(0, 4))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Table(
          columnWidths: const {
            0: IntrinsicColumnWidth(),
            1: FlexColumnWidth(1.4),
            2: FlexColumnWidth(1.4),
            3: FlexColumnWidth(1.1),
          },
          children: [
            // Header row
            TableRow(
              decoration: const BoxDecoration(color: Color(0xFFE8E4F4)),
              children: [
                _headerCell('Scheme'),
                _headerCell('Interest Rate'),
                _headerCell('Tenure'),
                _headerCell('Min Amount'),
              ],
            ),
            // Data rows
            for (var i = 0; i < rows.length; i++)
              TableRow(
                decoration: BoxDecoration(
                  color: i.isOdd ? const Color(0xFFF8FAFA) : Colors.white,
                ),
                children: [
                  _schemeCell(rows[i].$1),
                  _dataCell(rows[i].$2),
                  _dataCell(rows[i].$3),
                  _dataCell(rows[i].$4),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _headerCell(String text) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
    child: Text(text, style: const TextStyle(color: _teal, fontWeight: FontWeight.w800, fontSize: 12)),
  );

  Widget _schemeCell(String text) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
    child: Text(text, style: const TextStyle(color: _teal, fontWeight: FontWeight.w800, fontSize: 13)),
  );

  Widget _dataCell(String text) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
    child: Text(text, style: const TextStyle(color: Color(0xFF3B5250), fontSize: 12, height: 1.4)),
  );
}

// ──────────────────────────────────────────────────────────────
// Bullet list tab (Credit Cards & Benefits)
// ──────────────────────────────────────────────────────────────

class _BulletTab extends StatelessWidget {
  const _BulletTab({
    required this.items,
    required this.emptyMessage,
    required this.accentColor,
  });

  final List<String> items;
  final String emptyMessage;
  final Color accentColor;

  static const _teal = Color(0xFF1B3A38);

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(child: Text(emptyMessage, style: const TextStyle(color: Color(0xFF7A8987))));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, index) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE8EEED)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 4),
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: accentColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                items[index],
                style: const TextStyle(color: _teal, fontSize: 13, height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
