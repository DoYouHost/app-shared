import 'package:flutter/animation.dart';

/// The numbers of Material's *fade through*, shared by [DashFadeThroughStack]
/// and [DashFadeThroughSwitcher] so the two look the same.
///
/// The part of the change spent fading the old screen out.
const fadeThroughOutEnd = 0.3;

/// How far in the arriving screen is at [t]: nothing while the old one is still
/// going out.
double fadeThroughArrival(double t) =>
    const Interval(fadeThroughOutEnd, 1, curve: Curves.decelerate).transform(t);

/// The size of the arriving screen at [arrival]: it grows from 92 % to full.
double fadeThroughScale(double arrival) => 0.92 + 0.08 * arrival;

/// How visible the old screen still is at [t], having begun at [from].
double fadeThroughLeaving(double t, {double from = 1}) =>
    from * (1 - const Interval(0, fadeThroughOutEnd).transform(t));
