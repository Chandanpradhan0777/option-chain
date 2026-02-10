
import 'package:flutter/material.dart';
import 'package:option_chain_widget/scroll_offset_notifier.dart';

class OptionChainPage extends StatefulWidget {
  const OptionChainPage({super.key});

  @override
  State<OptionChainPage> createState() => _OptionChainPageState();
}

class _OptionChainPageState extends State<OptionChainPage> {
  // no. of columns
  static const int leftColumnCount = 6;
  static const int rightColumnCount = 6;
  // no.of rows
  static const int rowCount = 500;

  // cellwidth
  static const double cellWidth = 120;
  static const double centerWidth = 120;
  // row height
  static const double rowHeight = 44;
  // header height
  static const double headerHeight = 48;

  /// scrollable controller
  // left column scroll for horizontal
  final ScrollController _leftBodyController = ScrollController();
  // right column scroll for horizontal
  final ScrollController _rightBodyController = ScrollController();
  // single vertical scroll for the body
  final ScrollController _verticalController = ScrollController();

  // Notifiers for syncing scroll positions (created once, reused)
  late final ValueNotifier<double> _leftScrollNotifier;
  late final ValueNotifier<double> _rightScrollNotifier;

  // flag prevents infinite horizontal scroll loops.
  bool _isSyncingHorizontal = false;

  @override
  void initState() {
    super.initState();
    
    // Initialize scroll notifiers ONCE
    _leftScrollNotifier = ScrollOffsetNotifier(_leftBodyController);
    _rightScrollNotifier = ScrollOffsetNotifier(_rightBodyController);
    
    // when left horizontal scrolls, call _onLeftHorizontalScroll(...) to mirror to the right.
    _leftBodyController.addListener(
      () => _onLeftHorizontalScroll(_leftBodyController),
    );
    // when right horizontal scrolls, call _onRightHorizontalScroll(...) to mirror to the left.
    _rightBodyController.addListener(
      () => _onRightHorizontalScroll(_rightBodyController),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _setInitialHorizontalOffsets();
    });
  }

  @override
  void dispose() {
    _leftScrollNotifier.dispose();
    _rightScrollNotifier.dispose();
    _leftBodyController.dispose();
    _rightBodyController.dispose();
    _verticalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Option Chain'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeaderRow(),
            // calling the _buildBodyGrid
            Expanded(child: _buildBodyGrid()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderRow() {
    return SizedBox(
      height: headerHeight,
      child: Row(
        children: [
          Expanded(child: _buildSideHeader(isLeft: true)),
          _buildCenterHeader(),
          Expanded(child: _buildSideHeader(isLeft: false)),
        ],
      ),
    );
  }

  // creating a grid having left and right side along with the center
  Widget _buildBodyGrid() {
    return SingleChildScrollView(
      primary: false,
      controller: _verticalController,
      scrollDirection: Axis.vertical,
      physics: const ClampingScrollPhysics(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // OPTIMIZATION #3: RepaintBoundary for left side
          Expanded(
            child: RepaintBoundary(
              child: _buildSideBody(isLeft: true),
            ),
          ),
          // OPTIMIZATION #3: RepaintBoundary for center
          RepaintBoundary(
            child: _buildCenterBody(),
          ),
          // OPTIMIZATION #3: RepaintBoundary for right side
          Expanded(
            child: RepaintBoundary(
              child: _buildSideBody(isLeft: false),
            ),
          ),
        ],
      ),
    );
  }

  // OPTIMIZATION #1: Using reusable ValueNotifier instead of creating new ones
  Widget _buildSideHeader({required bool isLeft}) {
    final int columns = isLeft ? leftColumnCount : rightColumnCount;
    final String prefix = isLeft ? 'L' : 'R';
    final ValueNotifier<double> scrollNotifier =
        isLeft ? _leftScrollNotifier : _rightScrollNotifier;

    return ValueListenableBuilder<double>(
      valueListenable: scrollNotifier, // ✅ Using reusable notifier
      builder: (context, offset, child) {
        return ClipRect(
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                left: -offset,
                top: 0,
                bottom: 0,
                child: child!,
              ),
            ],
          ),
        );
      },
      // Pre-built child that doesn't rebuild on scroll
      child: SizedBox(
        width: columns * cellWidth,
        child: Row(
          children: List.generate(columns, (col) {
            return _buildCell(
              text: '$prefix${col + 1}',
              width: cellWidth,
              height: headerHeight,
              background: Colors.blueGrey.shade100,
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildCenterHeader() {
    return _buildCell(
      text: 'CENTER',
      width: centerWidth,
      height: headerHeight,
      background: Colors.blueGrey.shade200,
      textStyle: const TextStyle(fontWeight: FontWeight.w700),
    );
  }

  // OPTIMIZATION #4: Using ListView.builder instead of Column + List.generate
  Widget _buildSideBody({required bool isLeft}) {
    final int columns = isLeft ? leftColumnCount : rightColumnCount;
    final String prefix = isLeft ? 'L' : 'R';
    final ScrollController horizontalController =
        isLeft ? _leftBodyController : _rightBodyController;

    return SingleChildScrollView(
      primary: false,
      scrollDirection: Axis.horizontal,
      controller: horizontalController,
      physics: const ClampingScrollPhysics(),
      child: SizedBox(
        width: columns * cellWidth,
        child: ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: rowCount,
          itemBuilder: (context, rowIndex) {
            final int dataRow = rowIndex;
            final Color background =
                dataRow.isEven ? Colors.white : Colors.grey.shade50;
            return Row(
              children: List.generate(columns, (col) {
                return _buildCell(
                  text: '$prefix${col + 1}-${dataRow + 1}',
                  width: cellWidth,
                  height: rowHeight,
                  background: background,
                );
              }),
            );
          },
        ),
      ),
    );
  }

  // OPTIMIZATION #4: Using ListView.builder for center body
  Widget _buildCenterBody() {
    return SizedBox(
      width: centerWidth,
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: rowCount,
        itemBuilder: (context, rowIndex) {
          final int dataRow = rowIndex;
          final Color background =
              dataRow.isEven ? Colors.blueGrey.shade50 : Colors.white;
          return _buildCell(
            text: 'C-${dataRow + 1}',
            width: centerWidth,
            height: rowHeight,
            background: background,
          );
        },
      ),
    );
  }

  // create cell
  Widget _buildCell({
    required String text,
    required double width,
    required double height,
    Color? background,
    TextStyle? textStyle,
  }) {
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background ?? Colors.white,
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Text(
        text,
        style: textStyle ?? const TextStyle(fontSize: 12),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  /// horizonal scroll
  // runs whnen the left side scroll horizontally, read the left offset,
  //then mirrors it to the right side

  void _onLeftHorizontalScroll(ScrollController source) {
    if (_isSyncingHorizontal || !source.hasClients) {
      return;
    }
    _isSyncingHorizontal = true;
    try {
      final double leftOffset = source.offset;
      _jumpToIfNeeded(_leftBodyController, leftOffset);
      if (!_rightBodyController.hasClients) {
        return;
      }
      final double leftMax = _leftBodyController.position.maxScrollExtent;
      final double rightMax = _rightBodyController.position.maxScrollExtent;
      final double mirrored = _mirrorOffset(leftOffset, leftMax, rightMax);
      _jumpToIfNeeded(_rightBodyController, mirrored);
    } finally {
      _isSyncingHorizontal = false;
    }
  }

  // Runs when the right side scrolls horizontally.
  // Reads the right offset, then mirrors it to the left side.
  void _onRightHorizontalScroll(ScrollController source) {
    if (_isSyncingHorizontal || !source.hasClients) {
      return;
    }
    _isSyncingHorizontal = true;
    try {
      final double rightOffset = source.offset;
      _jumpToIfNeeded(_rightBodyController, rightOffset);
      if (!_leftBodyController.hasClients) {
        return;
      }
      final double rightMax = _rightBodyController.position.maxScrollExtent;
      final double leftMax = _leftBodyController.position.maxScrollExtent;
      final double mirrored = _mirrorOffset(rightOffset, rightMax, leftMax);
      _jumpToIfNeeded(_leftBodyController, mirrored);
    } finally {
      _isSyncingHorizontal = false;
    }
  }

  // convert the one side's scroll positioons in to the mirrored postionn
  // for the other side
  double _mirrorOffset(
    double sourceOffset,
    double sourceMax,
    double targetMax,
  ) {
    if (sourceMax <= 0 || targetMax <= 0) {
      return 0;
    }
    final double t = (sourceOffset / sourceMax).clamp(0.0, 1.0).toDouble();
    return (1.0 - t) * targetMax;
  }

  // set the starting horozontal scrol position for left and right side after the first layout
  void _setInitialHorizontalOffsets() {
    // check if the controller are attached
    if (!_leftBodyController.hasClients || !_rightBodyController.hasClients) {
      return;
    }

    // get the max scroll distance
    final double leftMax = _leftBodyController.position.maxScrollExtent;
    final double rightMax = _rightBodyController.position.maxScrollExtent;
    if (leftMax <= 0 && rightMax <= 0) {
      return;
    }

    // pick initial left postion
    const double initialLeftNormalized =
        1.0; // 1.0 shows columns nearest the center.
    final double leftOffset =
        (leftMax * initialLeftNormalized).clamp(0.0, leftMax).toDouble();
    final double rightOffset = _mirrorOffset(leftOffset, leftMax, rightMax);
    _isSyncingHorizontal = true;
    try {
      // jump both controlled to those offsets
      _jumpToIfNeeded(_leftBodyController, leftOffset);
      _jumpToIfNeeded(_rightBodyController, rightOffset);
    } finally {
      // prevent it form triggerin the mirror logic again
      _isSyncingHorizontal = false;
    }
  }

  // helper used by both vertical and hotrizontal sync
  void _jumpToIfNeeded(ScrollController controller, double offset) {
    if (!controller.hasClients) {
      return;
    }
    final double max = controller.position.maxScrollExtent;
    final double clamped = offset.clamp(0.0, max).toDouble();
    if ((controller.offset - clamped).abs() < 0.5) {
      return;
    }
    controller.jumpTo(clamped);
  }
}
