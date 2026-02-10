import 'package:flutter/material.dart';

class ScrollOffsetNotifier extends ValueNotifier<double> {
  ScrollOffsetNotifier(this.controller) : super(0.0) {
    controller.addListener(_updateOffset);
  }

  final ScrollController controller;

  void _updateOffset() {
    if (controller.hasClients) {
      value = controller.offset;
    }
  }

  @override
  void dispose() {
    controller.removeListener(_updateOffset);
    super.dispose();
  }
}