import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:flutter/material.dart';
import '../../../../../../models/setting/shop_setup/shop_step_model.dart';
import 'stepper_indicator.dart';

class SetupHeader extends StatelessWidget {
  final String title;
  final String subTitle;
  final List<ShopStepModel> steps;
  final int currentStep;
  final VoidCallback onBack;
  final Function(int) onJumpToStep;

  const SetupHeader({
    super.key,
    required this.title,
    required this.subTitle,
    required this.steps,
    required this.currentStep,
    required this.onBack,
    required this.onJumpToStep,
  });

  @override
  Widget build(BuildContext context) =>
      Column(mainAxisSize: MainAxisSize.min, children: [
        LotusModuleAppBar(
            onBack: onBack,
            icon: Icons.storefront_rounded,
            title: 'SHOP CONFIGURATION'),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(children: [
              Expanded(
                  child: Text('$title / $subTitle',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700))),
              Expanded(
                  flex: 2,
                  child: SizedBox(
                      height: 50,
                      child: StepperIndicator(
                          steps: steps,
                          currentStep: currentStep,
                          onStepTap: onJumpToStep)))
            ]))
      ]);
}
