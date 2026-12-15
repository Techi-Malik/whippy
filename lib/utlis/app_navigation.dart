import 'package:flutter/material.dart';

/// App-wide navigator key so FCM/local-notification taps can navigate even
/// when the current screen has no direct callback into the notification layer.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// Set to a customer tab index (0 Home, 2 Rewards, ...) to ask
/// CustomerMainScreen to switch tabs; the shell consumes and clears it.
final ValueNotifier<int?> requestedCustomerTab = ValueNotifier<int?>(null);
