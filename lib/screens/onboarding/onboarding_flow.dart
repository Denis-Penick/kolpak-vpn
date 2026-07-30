import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/storage_service.dart';
import 'policy_screen.dart';
import 'subscription_link_screen.dart';

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key, required this.onCompleted});

  final VoidCallback onCompleted;

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  late bool _policyAccepted;

  @override
  void initState() {
    super.initState();
    _policyAccepted = context.read<StorageService>().onboardingPolicyAccepted;
  }

  @override
  Widget build(BuildContext context) {
    if (!_policyAccepted) {
      return PolicyScreen(
        onAccepted: () => setState(() => _policyAccepted = true),
      );
    }
    return SubscriptionLinkScreen(onCompleted: widget.onCompleted);
  }
}
