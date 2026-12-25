import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:idle_office_tycoon/application/providers/store_provider.dart';
import 'package:idle_office_tycoon/application/services/iap_service.dart';
import 'package:idle_office_tycoon/core/theme/app_theme.dart';

/// In-game Storefront (User Story 6, FR-052/053/054), styled per the Figma UI
/// Kit "Store" screen: a gold VIP Founder hero card, a violet gem-pack grid,
/// and an honest restore + ethical note. Everything is strictly opt-in.
class StoreScreen extends ConsumerWidget {
  const StoreScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const StoreScreen()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeControllerProvider);
    final controller = ref.read(storeControllerProvider.notifier);

    final vip = store.products.where((p) => p.id == 'vip_founder').toList();
    final packs = store.products.where((p) => p.id != 'vip_founder').toList();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left_rounded,
              color: AppColors.textSecondary),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'IDLE OFFICE TYCOON',
              style: GoogleFonts.outfit(
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            Text(
              'Executive Store',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: AppColors.text,
              ),
            ),
          ],
        ),
      ),
      body: store.isLoading
          ? const _StoreLoading()
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 28),
              children: [
                for (final p in vip)
                  _VipHeroCard(
                    product: p,
                    isOwned: store.ownedNonConsumables.contains(p.id),
                    isBusy: store.isPurchasing,
                    onBuy: () => controller.buyProduct(p.id),
                  ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Gem Packs',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.lock_rounded,
                            size: 12, color: AppColors.textMuted),
                        const SizedBox(width: 4),
                        Text(
                          'Secure purchase',
                          style: GoogleFonts.outfit(
                            fontSize: 10,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _PackGrid(
                  packs: packs,
                  isBusy: store.isPurchasing,
                  onBuy: (id) => controller.buyProduct(id),
                ),
                if (store.lastError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    store.lastError!,
                    style: GoogleFonts.outfit(
                        color: AppColors.danger, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 18),
                Center(
                  child: TextButton.icon(
                    onPressed:
                        store.isPurchasing ? null : controller.restorePurchases,
                    icon: const Icon(Icons.refresh_rounded,
                        size: 16, color: AppColors.primary),
                    label: Text(
                      'Restore Purchases',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.shield_rounded,
                        size: 12, color: AppColors.textMuted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Purchases are completely optional. Your company can '
                        'reach every milestone through regular play.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          fontSize: 9,
                          height: 1.4,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _StoreLoading extends StatelessWidget {
  const _StoreLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: AppColors.primary),
          SizedBox(height: 12),
          Text('Connecting to the store…',
              style: TextStyle(color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

/// Gold VIP Founder hero card.
class _VipHeroCard extends StatelessWidget {
  final IapProduct product;
  final bool isOwned;
  final bool isBusy;
  final VoidCallback onBuy;

  const _VipHeroCard({
    required this.product,
    required this.isOwned,
    required this.isBusy,
    required this.onBuy,
  });

  static const _benefits = [
    'Ad-free boosts forever',
    '+10% global income speed',
    'Permanent · restore anytime',
    'Supports independent play',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF2E2B30), Color(0xFF182234)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.tint(AppColors.gold, 0.47)),
        boxShadow: [
          AppGlow.glow(AppColors.gold, blur: 35),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFBBF24), Color(0xFFE5910B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Icon(Icons.workspace_premium_rounded,
                    color: Color(0xFF3B2501), size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BEST VALUE · ONE TIME',
                      style: GoogleFonts.outfit(
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        color: const Color(0xFFFBBF24),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'VIP Founder Pack',
                      style: GoogleFonts.outfit(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
              if (isOwned)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.tint(AppColors.gold, 0.16),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                        color: AppColors.tint(AppColors.gold, 0.4)),
                  ),
                  child: Text(
                    'OWNED',
                    style: GoogleFonts.outfit(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFFFBBF24),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              for (final b in _benefits)
                SizedBox(
                  width: 150,
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_rounded,
                          size: 15, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          b,
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            color: const Color(0xFFCBD5E1),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          _GoldButton(
            label: isOwned ? 'OWNED' : 'GET FOUNDER PACK',
            price: product.priceLabel,
            disabled: isOwned || isBusy,
            onTap: onBuy,
          ),
        ],
      ),
    );
  }
}

class _GoldButton extends StatelessWidget {
  final String label;
  final String price;
  final bool disabled;
  final VoidCallback onTap;

  const _GoldButton({
    required this.label,
    required this.price,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: disabled ? 0.5 : 1,
      child: GestureDetector(
        onTap: disabled ? null : onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(
              colors: [Color(0xFFFBBF24), Color(0xFFE5910B)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            boxShadow: const [
              BoxShadow(color: Color(0x4D000000), blurRadius: 8, offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                  color: const Color(0xFF352100),
                ),
              ),
              Text(
                price,
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF352100),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PackGrid extends StatelessWidget {
  final List<IapProduct> packs;
  final bool isBusy;
  final void Function(String productId) onBuy;

  const _PackGrid({
    required this.packs,
    required this.isBusy,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.15,
      ),
      itemCount: packs.length,
      itemBuilder: (_, i) => _PackCard(
        product: packs[i],
        isBusy: isBusy,
        onBuy: () => onBuy(packs[i].id),
      ),
    );
  }
}

class _PackCard extends StatelessWidget {
  final IapProduct product;
  final bool isBusy;
  final VoidCallback onBuy;

  const _PackCard({
    required this.product,
    required this.isBusy,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: AppColors.tint(AppColors.gem, 0.13),
              boxShadow: [AppGlow.glow(AppColors.gem, blur: 18)],
            ),
            child: const Icon(Icons.exposure_rounded,
                color: AppColors.gemLight, size: 26),
          ),
          const SizedBox(height: 8),
          Text(
            product.description,
            style: GoogleFonts.outfit(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.gemLight,
            ),
          ),
          Text(
            product.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.outfit(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: GestureDetector(
              onTap: isBusy ? null : onBuy,
              child: Container(
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF2A394E),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: const Color(0xFF43536A)),
                ),
                child: Text(
                  product.priceLabel,
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
