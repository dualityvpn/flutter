import 'dart:async';

import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:collection/collection.dart';
import 'package:duality/core/enums/service_plan_period_type.dart';
import 'package:duality/core/services/installation/installation_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/magic_link/magic_link_service.dart';
import 'package:duality/features/servers/data/datasources/inner/servers_inner_datasource.dart';
import 'package:duality/features/service_plan/presentation/bloc/service_plan_bloc.dart';
import 'package:duality/features/subscriptions/domain/entities/products.dart';
import 'package:duality/features/subscriptions/domain/usecases/load_products.dart';
import 'package:duality/features/subscriptions/domain/usecases/purchase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'subscriptions_bloc.freezed.dart';
part 'subscriptions_event.dart';
part 'subscriptions_state.dart';

@injectable
class SubscriptionsBloc extends Bloc<SubscriptionsEvent, SubscriptionsState> {
  final LoadProuctsUseCase _loadProductsUseCase;
  final PurchaseUseCase _purchaseUseCase;
  final ServersInnerDatasource _serversInnerDatasource;
  final InstallationService _installationService;
  final MagicLinkService _magicLinkService;
  final LoggerService _logger;

  SubscriptionsBloc(
    this._loadProductsUseCase,
    this._purchaseUseCase,
    this._serversInnerDatasource,
    this._installationService,
    this._magicLinkService,
    this._logger,
  ) : super(const _Initial()) {
    on<_SubscriptionsSelectPurchaseEvent>(_onSelectPurchase);
    on<_SubscriptionsselectSubscriptionsPeriodTypeEvent>(_onSelectSubscriptionsPeriodType);
    on<_SubscriptionsBuyEvent>(_onBuy);
    on<_SubscriptionsLoadProductsEvent>(_onLoadProducts);
  }

  FutureOr<void> _onSelectPurchase(
    _SubscriptionsSelectPurchaseEvent event,
    Emitter<SubscriptionsState> emit,
  ) async => emit(state.copyWith(product: event.product));

  FutureOr<void> _onSelectSubscriptionsPeriodType(
    _SubscriptionsselectSubscriptionsPeriodTypeEvent event,
    Emitter<SubscriptionsState> emit,
  ) async {
    final String? newVendorProductId = state.product == null
        ? null
        : getPairedProduct(state.product!.vendorProductId);
    if (newVendorProductId != null) {
      final AdaptyPaywallProduct? newProduct = state.products.firstWhereOrNull(
        (p) => p.vendorProductId == newVendorProductId,
      );
      if (newProduct != null) {
        emit(
          state.copyWith(product: newProduct, servicePlanPeriodType: event.servicePlanPeriodType),
        );
        return;
      }
    }
    emit(state.copyWith(servicePlanPeriodType: event.servicePlanPeriodType));
  }

  FutureOr<void> _onBuy(
    _SubscriptionsBuyEvent event,
    Emitter<SubscriptionsState> emit,
  ) async {
    try {
      // An install that pays on the website never gets here (SubscriptionNavigationService);
      // this is a fallback that never loads store products for it.
      final bool paysOnWeb = await _installationService.purchaseChannel() == PurchaseChannel.webCheckout;

      if (paysOnWeb) {
        _logger.log('⚠️ A web-checkout install reached the subscription screen (should be prevented by navigation service)');
        _logger.log('Attempting fallback: redirecting to web payment');

        emit(state.copyWith(isRedirectingToWeb: true, isLoading: true));

        try {
          final magicToken = await _magicLinkService.generateMagicLink();
          await _magicLinkService.openAuthenticatedWebsite(magicToken);
          emit(state.copyWith(isRedirectingToWeb: false, isLoading: false));
        } catch (e) {
          _logger.handle(e, msg: 'Failed to redirect to web payment (fallback)');
          emit(state.copyWith(isRedirectingToWeb: false, isLoading: false));
          rethrow;
        }
        return;
      }

      // Play Store installation: Normal Adapty in-app purchase flow
      _logger.log('Processing in-app purchase');

      emit(state.copyWith(isLoading: true, notice: null));

      final AdaptyPurchaseResult? response = await _purchaseUseCase.call(event.product);
      switch (response) {
        case AdaptyPurchaseResultSuccess():
          emit(state.copyWith(isLoading: false, shouldUpdateProfile: true));
          _serversInnerDatasource.serversStream.add(const ServicePlanEvent.updateSubscriptionInfo());
          break;
        case AdaptyPurchaseResultPending():
          emit(state.copyWith(isLoading: false, notice: SubscriptionsNotice.purchasePending));
          break;
        case AdaptyPurchaseResultUserCancelled():
          emit(state.copyWith(isLoading: false));
          break;
        case null:
          // The purchase failed - the error is already reported by AdaptyService
          emit(state.copyWith(isLoading: false, notice: SubscriptionsNotice.purchaseFailed));
          break;
      }
    } catch (e) {
      _logger.handle(e, msg: 'Purchase flow failed');
      emit(state.copyWith(isLoading: false, isRedirectingToWeb: false));
      rethrow;
    }
  }

  FutureOr<void> _onLoadProducts(
    _SubscriptionsLoadProductsEvent event,
    Emitter<SubscriptionsState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, productsLoadFailed: false));
    List<AdaptyPaywallProduct> products = [];
    try {
      final Map<AdaptyPaywall, List<AdaptyPaywallProduct>> productsByPaywalls = await _loadProductsUseCase.call();
      for (var productsInPaywall in productsByPaywalls.values) {
        products.addAll(productsInPaywall.where((product) => isSubscription(product.vendorProductId)));
      }
    } catch (e) {
      _logger.handle(e, msg: 'Failed to load products');
    }
    emit(state.copyWith(products: products, isLoading: false, productsLoadFailed: products.isEmpty));
  }
}
