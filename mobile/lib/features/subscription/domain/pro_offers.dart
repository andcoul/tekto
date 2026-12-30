import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/di/providers.dart';
import '../data/subscription_repository.dart';

part 'pro_offers.g.dart';

/// Stand-in store for testing on a phone before the App Store products exist
/// (`--dart-define=TEST_STORE=true`). Nothing is charged: "buying" starts a real 14-day trial row on
/// a local server that has supabase/dev/test-store.sql. Never on in a release build.
const kTestStore = !kReleaseMode && bool.fromEnvironment('TEST_STORE');

/// Reads everything it needs before the first await: the provider that starts it may be gone by then.
Future<void> _testStore(Ref ref, {required bool buy}) async {
  final userId = ref.read(currentUserIdProvider);
  final api = ref.read(dioClientProvider);
  final subscriptions = ref.read(subscriptionRepositoryProvider);
  if (buy) await api.post<dynamic>('/rest/v1/rpc/dev_start_trial', data: const <String, dynamic>{});
  if (userId != null) await subscriptions.refreshFromServer(userId);
}

/// One purchasable Pro option with its store-localized price (FR-032 — never hard-coded).
class ProOffer {
  const ProOffer({required this.isAnnual, required this.priceString, this.price, this.package});
  final bool isAnnual;

  /// Numeric store price in the storefront currency, for the savings label only.
  final double? price;

  /// Localized price from the App Store / Play storefront, e.g. "79,99 €".
  final String priceString;

  /// RevenueCat package to purchase; null in tests.
  final Package? package;
}

/// Buys a Pro offer through the store; throws when the purchase fails or is cancelled.
typedef ProPurchase = Future<void> Function(ProOffer offer);

/// Restores previous purchases; throws when the store is unreachable.
typedef ProRestore = Future<void> Function();

/// Store restore seam: the default restores through RevenueCat; widget tests override it.
@riverpod
ProRestore proRestore(Ref ref) => () async {
      if (kTestStore) return _testStore(ref, buy: false);
      await ref.read(revenueCatServiceProvider).restorePurchases();
    };

/// Annual saving versus 12 monthly payments, in whole percent, from the store prices of this
/// storefront (FR-032); null when either price is unknown or there is no saving.
int? annualSavingsPercent(List<ProOffer> offers) {
  final annual = offers.where((o) => o.isAnnual).firstOrNull?.price;
  final monthly = offers.where((o) => !o.isAnnual).firstOrNull?.price;
  if (annual == null || monthly == null || monthly <= 0) return null;
  final saving = (1 - annual / (monthly * 12)) * 100;
  return saving >= 1 ? saving.round() : null;
}

/// What a yearly price comes to in one month, written the way the store writes [ProOffer.priceString]:
/// "79,99 €" gives "6,67 €". Null when the number cannot be read from it.
String? perMonth(ProOffer yearly) {
  final price = yearly.price;
  final digits = RegExp(r"\d(?:[\d.,'’\s]*\d)?").firstMatch(yearly.priceString);
  if (price == null || digits == null) return null;
  // One or two digits after the last mark are cents; three are thousands.
  final cents = RegExp(r'([.,])(\d{1,2})$').firstMatch(digits[0]!);
  final month = price / 12;
  final text = cents == null ? '${month.round()}' : month.toStringAsFixed(cents[2]!.length).replaceAll('.', cents[1]!);
  return yearly.priceString.replaceRange(digits.start, digits.end, text);
}

/// Store purchase seam: the default buys through RevenueCat; widget tests override it.
@riverpod
ProPurchase proPurchase(Ref ref) => (offer) async {
      if (kTestStore) return _testStore(ref, buy: true);
      final package = offer.package;
      if (package == null) throw StateError('Offer has no store package');
      await ref.read(revenueCatServiceProvider).purchasePackage(package);
    };

/// Pro offers in the current storefront, annual first; null when Pro is not sold there
/// (paywalls then hide purchase buttons but keep Restore — contracts/ai-services.md §4).
@riverpod
Future<List<ProOffer>?> proOffers(Ref ref) async {
  if (kTestStore) {
    return const [
      ProOffer(isAnnual: true, priceString: r'$79.99', price: 79.99),
      ProOffer(isAnnual: false, priceString: r'$12.99', price: 12.99),
    ];
  }
  final offerings = await ref.read(revenueCatServiceProvider).getOfferings();
  final current = offerings?.current;
  if (current == null) return null;
  final offers = [
    if (current.annual case final annual?)
      ProOffer(
          isAnnual: true,
          priceString: annual.storeProduct.priceString,
          price: annual.storeProduct.price,
          package: annual),
    if (current.monthly case final monthly?)
      ProOffer(
          isAnnual: false,
          priceString: monthly.storeProduct.priceString,
          price: monthly.storeProduct.price,
          package: monthly),
  ];
  return offers.isEmpty ? null : offers;
}
