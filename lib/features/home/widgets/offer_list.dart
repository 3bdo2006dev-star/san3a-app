import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../data/models/offer.dart';
import 'offer_card.dart';

class OfferList extends StatelessWidget {
  const OfferList({super.key, required this.offers, required this.onSelected});

  final List<Offer> offers;
  final ValueChanged<Offer> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height:
          MediaQuery.textScalerOf(context).scale(AppSizes.offerHeight) +
              AppSpacing.xl,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.only(start: AppSpacing.lg),
        itemCount: offers.length,
        itemBuilder: (BuildContext context, int index) => Padding(
          padding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
          child: SizedBox(
            width: AppSizes.offerWidth,
            child: OfferCard(
              offer: offers[index],
              onTap: () => onSelected(offers[index]),
            ),
          ),
        ),
      ),
    );
  }
}
