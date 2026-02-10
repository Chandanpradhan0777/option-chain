import 'package:flutter/material.dart';
import 'package:option_chain_widget/scroll_offset_notifier.dart';

class OptionChainPageOptimized extends StatefulWidget {
  const OptionChainPageOptimized({super.key});

  @override
  State<OptionChainPageOptimized> createState() => _OptionChainPageOptimizedState();
}

class _OptionChainPageOptimizedState extends State<OptionChainPageOptimized> {
  // Configuration constants
  static const int leftColumnCount = 20;
  static const int rightColumnCount = 20;
  static const int rowCount = 500;

  static const double cellWidth = 90;
  static const double centerWidth = 120;
  static const double rowHeight = 54;
  static const double headerHeight = 40;

  // Controllers
  final ScrollController _leftBodyController = ScrollController();
  final ScrollController _rightBodyController = ScrollController();
  final ScrollController _verticalController = ScrollController();

  // Notifiers
  late final ValueNotifier<double> _leftScrollNotifier;
  late final ValueNotifier<double> _rightScrollNotifier;

  bool _isSyncingHorizontal = false;

  // OPTIMIZATION #5: Cache colors to avoid recreating them
  static final Color _evenRowColor = Colors.white;
  static final Color _oddRowColor = Colors.grey.shade50;
  static final Color _centerColor = Colors.blueGrey.shade50;
  static final Color _headerBgLeft = Colors.blueGrey.shade100;
  static final Color _headerBgCenter = Colors.blueGrey.shade200;

  @override
  void initState() {
    super.initState();
    
    _leftScrollNotifier = ScrollOffsetNotifier(_leftBodyController);
    _rightScrollNotifier = ScrollOffsetNotifier(_rightBodyController);
    
    _leftBodyController.addListener(_onLeftHorizontalScroll);
    _rightBodyController.addListener(_onRightHorizontalScroll);
    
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
        title: const Text('Option Chain - Optimized'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeaderRow(),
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

  Widget _buildBodyGrid() {
    return SingleChildScrollView(
      controller: _verticalController,
      scrollDirection: Axis.vertical,
      physics: const ClampingScrollPhysics(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: RepaintBoundary(
              child: _buildSideBody(isLeft: true),
            ),
          ),
          RepaintBoundary(
            child: _buildCenterBody(),
          ),
          Expanded(
            child: RepaintBoundary(
              child: _buildSideBody(isLeft: false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSideHeader({required bool isLeft}) {
    final int columns = isLeft ? leftColumnCount : rightColumnCount;
    final String prefix = isLeft ? 'L' : 'R';
    final ValueNotifier<double> scrollNotifier =
        isLeft ? _leftScrollNotifier : _rightScrollNotifier;

    return ValueListenableBuilder<double>(
      valueListenable: scrollNotifier,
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
      child: SizedBox(
        width: columns * cellWidth,
        child: Row(
          children: List.generate(columns, (col) {
            // OPTIMIZATION #6: Use const where possible
            return _CellWidget(
              text: '$prefix${col + 1}',
              width: cellWidth,
              height: headerHeight,
              background: _headerBgLeft,
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildCenterHeader() {
    // OPTIMIZATION #6: Use const widget
    return _CellWidget(
      text: 'CENTER',
      width: centerWidth,
      height: headerHeight,
      background: _headerBgCenter,
      textStyle: const TextStyle(fontWeight: FontWeight.w700),
    );
  }

  // OPTIMIZATION #7: Added itemExtent for better performance
  Widget _buildSideBody({required bool isLeft}) {
    final int columns = isLeft ? leftColumnCount : rightColumnCount;
    final String prefix = isLeft ? 'L' : 'R';
    final ScrollController horizontalController =
        isLeft ? _leftBodyController : _rightBodyController;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      controller: horizontalController,
      physics: const ClampingScrollPhysics(),
      child: SizedBox(
        width: columns * cellWidth,
        child: ListView.builder(
          itemExtent: rowHeight,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: rowCount,
          // OPTIMIZATION #8: Use addAutomaticKeepAlives and addRepaintBoundaries
          addAutomaticKeepAlives: false, // Reduce memory usage
          addRepaintBoundaries: true,    // Isolate repaints
          itemBuilder: (context, rowIndex) {
            final Color background =
                rowIndex.isEven ? _evenRowColor : _oddRowColor;
            
            // OPTIMIZATION #9: Extract row widget for better caching
            return _SideRowWidget(
              columns: columns,
              prefix: prefix,
              rowIndex: rowIndex,
              background: background,
              cellWidth: cellWidth,
              rowHeight: rowHeight,
            );
          },
        ),
      ),
    );
  }

  Widget _buildCenterBody() {
    return SizedBox(
      width: centerWidth,
      child: ListView.builder(
        itemExtent: rowHeight,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: rowCount,
        addAutomaticKeepAlives: false,
        addRepaintBoundaries: true,
        itemBuilder: (context, rowIndex) {
          final Color background =  _centerColor;
          
          return _CellWidget(
            text: 'C-${rowIndex + 1}',
            width: centerWidth,
            height: rowHeight,
            background: background,
          );
        },
      ),
    );
  }

  // Horizontal scroll sync methods
  void _onLeftHorizontalScroll() {
    if (_isSyncingHorizontal || !_leftBodyController.hasClients) {
      return;
    }
    _isSyncingHorizontal = true;
    try {
      final double leftOffset = _leftBodyController.offset;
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

  void _onRightHorizontalScroll() {
    if (_isSyncingHorizontal || !_rightBodyController.hasClients) {
      return;
    }
    _isSyncingHorizontal = true;
    try {
      final double rightOffset = _rightBodyController.offset;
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

  double _mirrorOffset(
    double sourceOffset,
    double sourceMax,
    double targetMax,
  ) {
    if (sourceMax <= 0 || targetMax <= 0) {
      return 0;
    }
    final double t = (sourceOffset / sourceMax).clamp(0.0, 1.0);
    return (1.0 - t) * targetMax;
  }

  void _setInitialHorizontalOffsets() {
    if (!_leftBodyController.hasClients || !_rightBodyController.hasClients) {
      return;
    }

    final double leftMax = _leftBodyController.position.maxScrollExtent;
    final double rightMax = _rightBodyController.position.maxScrollExtent;
    if (leftMax <= 0 && rightMax <= 0) {
      return;
    }

    const double initialLeftNormalized = 1.0;
    final double leftOffset = (leftMax * initialLeftNormalized).clamp(0.0, leftMax);
    final double rightOffset = _mirrorOffset(leftOffset, leftMax, rightMax);
    
    _isSyncingHorizontal = true;
    try {
      _jumpToIfNeeded(_leftBodyController, leftOffset);
      _jumpToIfNeeded(_rightBodyController, rightOffset);
    } finally {
      _isSyncingHorizontal = false;
    }
  }

  void _jumpToIfNeeded(ScrollController controller, double offset) {
    if (!controller.hasClients) {
      return;
    }
    final double max = controller.position.maxScrollExtent;
    final double clamped = offset.clamp(0.0, max);
    if ((controller.offset - clamped).abs() < 0.5) {
      return;
    }
    controller.jumpTo(clamped);
  }
}

// OPTIMIZATION #10: Separate stateless widget for rows to enable better caching
class _SideRowWidget extends StatelessWidget {
  final int columns;
  final String prefix;
  final int rowIndex;
  final Color background;
  final double cellWidth;
  final double rowHeight;

  const _SideRowWidget({
    required this.columns,
    required this.prefix,
    required this.rowIndex,
    required this.background,
    required this.cellWidth,
    required this.rowHeight,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(columns, (col) {
        return _CellWidget(
          text: '$prefix${col + 1}-${rowIndex + 1}',
          width: cellWidth,
          height: rowHeight,
          background: background,
        );
      }),
    );
  }
}

// OPTIMIZATION #11: Separate cell widget with better performance
class _CellWidget extends StatelessWidget {
  final String text;
  final double width;
  final double height;
  final Color background;
  final TextStyle? textStyle;

  const _CellWidget({
    required this.text,
    required this.width,
    required this.height,
    required this.background,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        border: Border.symmetric(
          horizontal: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: Text(
        text,
        style: textStyle ?? const TextStyle(fontSize: 12),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
