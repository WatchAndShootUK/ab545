import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  runApp(const MyApp());
}

const double timelineMargin = 24;
const int minSerialLength = 2;

const InputDecoration headerInputDecoration = InputDecoration(
  isDense: true,
  filled: true,
  fillColor: Color(0xFF1E1E1E),
  contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
  enabledBorder: OutlineInputBorder(
    borderSide: BorderSide(color: Colors.white38),
  ),
  focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.red)),
);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: TimelineDemo(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class AmmoRemark {
  final String ammunitionSerial;
  final String ammunitionType;
  final String ammunitionFFE;
  final String ammunitionRate;

  AmmoRemark({
    required this.ammunitionSerial,
    required this.ammunitionType,
    required this.ammunitionFFE,
    required this.ammunitionRate,
  });

  bool get isPdStyle => ammunitionFFE == '0';

  String get displayLabel {
    if (isPdStyle) {
      return '$ammunitionSerial) $ammunitionType, rate $ammunitionRate.';
    }

    return '$ammunitionSerial) $ammunitionType, '
        '$ammunitionFFE FFE followed by rate $ammunitionRate.';
  }
}

class SerialBlock {
  int start;
  int end;
  String targetNumber;

  String remarksLetter;
  String remarksBinary;
  String remarksNumber;

  String ammunitionSerial;

  SerialBlock({
    required this.start,
    required this.end,
    this.targetNumber = '',
    this.remarksLetter = '',
    this.remarksBinary = '',
    this.remarksNumber = '',
    this.ammunitionSerial = '',
  });

  int get length => end - start + 1;

  bool containsIndex(int index) => index >= start && index <= end;

  int get ffeRounds => int.tryParse(remarksBinary) ?? 0;

  int get ratePerMinute => int.tryParse(remarksNumber) ?? 0;

  int totalRoundsForMinutesPerDot(double minutesPerDot) {
    if (ammunitionSerial.isEmpty) return 0;
    if (ratePerMinute <= 0) return ffeRounds;

    final notchSpan = end - start;
    final durationMinutes = notchSpan * minutesPerDot;

    // Keeps your original behaviour of including the start point.
    final rateMinutes = durationMinutes.round() + 1;

    return ffeRounds + (ratePerMinute * rateMinutes);
  }
}

class ScheduleLine {
  final int index;
  final TextEditingController labelController;
  List<SerialBlock> serials;

  ScheduleLine({
    required this.index,
    required this.labelController,
    List<SerialBlock>? serials,
  }) : serials = serials ?? [];
}

class TimelineDemo extends StatefulWidget {
  const TimelineDemo({super.key});

  @override
  State<TimelineDemo> createState() => _TimelineDemoState();
}

class _TimelineDemoState extends State<TimelineDemo> {
  final int notchCount = 51;
  final int lineCount = 9;

  late final List<ScheduleLine> lines;
  late final List<int?> pendingStarts;
  late final List<int?> previewEnds;
  late final List<AmmoRemark> ammoRemarks;

  final TextEditingController firstLabelController = TextEditingController(
    text: '-10',
  );
  final TextEditingController secondLabelController = TextEditingController(
    text: '-5',
  );

  final TransformationController transformationController =
      TransformationController();

  @override
  void initState() {
    super.initState();

    lines = List.generate(
      lineCount,
      (i) => ScheduleLine(index: i, labelController: TextEditingController()),
    );

    pendingStarts = List<int?>.filled(lineCount, null);
    previewEnds = List<int?>.filled(lineCount, null);
    ammoRemarks = [];
  }

  @override
  void dispose() {
    firstLabelController.dispose();
    secondLabelController.dispose();
    transformationController.dispose();

    for (final line in lines) {
      line.labelController.dispose();
    }

    super.dispose();
  }

  int _parseHeaderLabel(String value) {
    final text = value.trim().toUpperCase();

    if (text == 'H') return 0;

    final normalised = text.startsWith('+') ? text.substring(1) : text;
    final parsed = int.tryParse(normalised);
    if (parsed == null) return 0;

    return (parsed / 5).round() * 5;
  }

  String _formatHeaderLabel(int minutes) {
    if (minutes == 0) return 'H';
    if (minutes > 0) return '+$minutes';
    return '$minutes';
  }

  int _headerIntervalMinutes() {
    final first = _parseHeaderLabel(firstLabelController.text);
    final second = _parseHeaderLabel(secondLabelController.text);
    final diff = second - first;
    return diff == 0 ? 5 : diff;
  }

  double _minutesPerDot() {
    return _headerIntervalMinutes().abs() / 5.0;
  }

  int _headerValueForMajorTick(int majorTickIndex) {
    final first = _parseHeaderLabel(firstLabelController.text);
    final interval = _headerIntervalMinutes();
    return first + (majorTickIndex * interval);
  }

  Widget buildScheduleHeader(double width) {
    final spacing = (width - timelineMargin * 2) / (notchCount - 1);
    const double labelWidth = 46;

    return SizedBox(
      width: width,
      height: 34,
      child: Stack(
        children: [
          for (int i = 0; i < notchCount; i++)
            if (i % 5 == 0)
              Positioned(
                left: timelineMargin + i * spacing - labelWidth / 2,
                top: 0,
                width: labelWidth,
                child: i == 0
                    ? TextField(
                        controller: firstLabelController,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color:
                              _parseHeaderLabel(firstLabelController.text) == 0
                              ? Colors.red
                              : Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: headerInputDecoration,
                        onChanged: (_) => setState(() {}),
                      )
                    : i == 5
                    ? TextField(
                        controller: secondLabelController,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color:
                              _parseHeaderLabel(secondLabelController.text) == 0
                              ? Colors.red
                              : Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: headerInputDecoration,
                        onChanged: (_) => setState(() {}),
                      )
                    : Text(
                        _formatHeaderLabel(_headerValueForMajorTick(i ~/ 5)),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _headerValueForMajorTick(i ~/ 5) == 0
                              ? Colors.red
                              : Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
              ),
        ],
      ),
    );
  }

  int _lineTotalRounds(int lineIndex) {
    final minutesPerDot = _minutesPerDot();

    return lines[lineIndex].serials.fold(
      0,
      (sum, serial) => sum + serial.totalRoundsForMinutesPerDot(minutesPerDot),
    );
  }

  Widget _buildLineTotalBox(int lineIndex) {
    final total = _lineTotalRounds(lineIndex);

    return SizedBox(
      width: 46,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white38),
          borderRadius: BorderRadius.circular(100),
        ),
        child: Text(
          '$total',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.blueGrey,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  int? getTappedNotch(double dx, double width) {
    final spacing = (width - timelineMargin * 2) / (notchCount - 1);

    for (int i = 0; i < notchCount; i++) {
      final notchX = timelineMargin + i * spacing;
      final hitRadius = i % 5 == 0 ? 10.0 : 8.0;

      if ((dx - notchX).abs() <= hitRadius) {
        return i;
      }
    }

    return null;
  }

  SerialBlock? getTappedSerial({
    required int lineIndex,
    required int notchIndex,
  }) {
    for (final serial in lines[lineIndex].serials) {
      if (serial.containsIndex(notchIndex)) {
        return serial;
      }
    }
    return null;
  }

  bool canPlaceSerial({
    required List<SerialBlock> existing,
    required int newStart,
    required int newEnd,
  }) {
    for (final serial in existing) {
      final overlaps = newStart <= serial.end && newEnd >= serial.start;
      if (overlaps) return false;
    }
    return true;
  }

  String _serialFromIndex(int index) {
    return String.fromCharCode(97 + index);
  }

  String _normaliseFfe(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? '0' : trimmed;
  }

  String _ammoKey({
    required String type,
    required String ffe,
    required String rate,
  }) {
    return '$type|$ffe|$rate';
  }

  void _rebuildAmmoRemarksFromLines() {
    final Map<String, AmmoRemark> uniqueRemarks = {};
    int serialIndex = 0;

    for (final line in lines) {
      for (final serial in line.serials) {
        final ammoType = serial.remarksLetter.trim();
        final ammoFFE = _normaliseFfe(serial.remarksBinary);
        final ammoRate = serial.remarksNumber.trim();

        serial.remarksBinary = ammoFFE;

        if (ammoType.isEmpty || ammoRate.isEmpty) {
          serial.ammunitionSerial = '';
          continue;
        }

        final key = _ammoKey(type: ammoType, ffe: ammoFFE, rate: ammoRate);

        if (!uniqueRemarks.containsKey(key)) {
          final ammoSerial = _serialFromIndex(serialIndex++);
          uniqueRemarks[key] = AmmoRemark(
            ammunitionSerial: ammoSerial,
            ammunitionType: ammoType,
            ammunitionFFE: ammoFFE,
            ammunitionRate: ammoRate,
          );
        }

        serial.ammunitionSerial = uniqueRemarks[key]!.ammunitionSerial;
      }
    }

    ammoRemarks
      ..clear()
      ..addAll(uniqueRemarks.values);
  }

  Widget buildAmmoLegend() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white24),
      ),
      child: RichText(
        text: TextSpan(
          children: [
            const TextSpan(
              text: 'Remarks (J): ',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            TextSpan(
              text: ammoRemarks.isEmpty
                  ? 'No ammunition serials created yet'
                  : ammoRemarks.map((r) => r.displayLabel).join(' '),
              style: TextStyle(
                color: ammoRemarks.isEmpty ? Colors.white38 : Colors.white70,
                fontStyle: ammoRemarks.isEmpty
                    ? FontStyle.italic
                    : FontStyle.normal,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> showSerialDialog({
    required int lineIndex,
    required SerialBlock serial,
  }) async {
    final targetController = TextEditingController(text: serial.targetNumber);
    final letterController = TextEditingController(text: serial.remarksLetter);
    final binaryController = TextEditingController(text: serial.remarksBinary);
    final numberController = TextEditingController(text: serial.remarksNumber);

    String? selectedExistingAmmoSerial = serial.ammunitionSerial.isEmpty
        ? null
        : serial.ammunitionSerial;

    final result = await showDialog<_SerialDialogResult>(
      context: context,
      builder: (context) {
        final maxDialogWidth = MediaQuery.of(context).size.width < 600
            ? MediaQuery.of(context).size.width * 0.9
            : 500.0;

        return AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          content: StatefulBuilder(
            builder: (context, setDialogState) {
              return SizedBox(
                width: maxDialogWidth,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),
                      TextField(
                        controller: targetController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Target number',
                          labelStyle: TextStyle(color: Colors.white70),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.white38),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.red),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (ammoRemarks.isNotEmpty) ...[
                        const Text(
                          'Existing ammunition serial',
                          style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: selectedExistingAmmoSerial,
                          dropdownColor: const Color(0xFF2A2A2A),
                          style: const TextStyle(color: Colors.white),
                          iconEnabledColor: Colors.white,
                          decoration: const InputDecoration(
                            hintText: 'Select existing serial',
                            isDense: true,
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Colors.white38),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Colors.red),
                            ),
                          ),
                          items: ammoRemarks
                              .map(
                                (remark) => DropdownMenuItem<String>(
                                  value: remark.ammunitionSerial,
                                  child: Text(
                                    remark.displayLabel,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            setDialogState(() {
                              selectedExistingAmmoSerial = value;
                              if (value == null) return;

                              final selectedRemark = ammoRemarks.firstWhere(
                                (remark) => remark.ammunitionSerial == value,
                              );

                              letterController.text =
                                  selectedRemark.ammunitionType;
                              binaryController.text =
                                  selectedRemark.ammunitionFFE;
                              numberController.text =
                                  selectedRemark.ammunitionRate;
                            });
                          },
                        ),
                        const SizedBox(height: 18),
                      ],
                      const Text(
                        'Ammunition',
                        style: TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: 120,
                            child: DropdownButtonFormField<String>(
                              initialValue: letterController.text.isEmpty
                                  ? null
                                  : letterController.text,
                              dropdownColor: const Color(0xFF2A2A2A),
                              style: const TextStyle(color: Colors.white),
                              iconEnabledColor: Colors.white,
                              decoration: const InputDecoration(
                                hintText: 'Ammo',
                                isDense: true,
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.white38),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.red),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'Delay',
                                  child: Text('Delay'),
                                ),
                                DropdownMenuItem(
                                  value: 'PD',
                                  child: Text('PD'),
                                ),
                                DropdownMenuItem(
                                  value: 'PxL',
                                  child: Text('PxL'),
                                ),
                                DropdownMenuItem(
                                  value: 'PxH',
                                  child: Text('PxH'),
                                ),
                                DropdownMenuItem(
                                  value: 'Smoke',
                                  child: Text('Smoke'),
                                ),
                                DropdownMenuItem(
                                  value: 'Illum',
                                  child: Text('Illum'),
                                ),
                              ],
                              onChanged: (value) {
                                setDialogState(() {
                                  letterController.text = value ?? '';
                                  selectedExistingAmmoSerial = null;
                                });
                              },
                            ),
                          ),
                          SizedBox(
                            width: 72,
                            child: DropdownButtonFormField<String>(
                              initialValue: binaryController.text.isEmpty
                                  ? null
                                  : binaryController.text,
                              dropdownColor: const Color(0xFF2A2A2A),
                              style: const TextStyle(color: Colors.white),
                              iconEnabledColor: Colors.white,
                              decoration: const InputDecoration(
                                hintText: '0-10',
                                isDense: true,
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.white38),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.red),
                                ),
                              ),
                              items: List.generate(
                                11,
                                (index) => DropdownMenuItem(
                                  value: '$index',
                                  child: Text('$index'),
                                ),
                              ),
                              onChanged: (value) {
                                setDialogState(() {
                                  binaryController.text = value ?? '0';
                                  selectedExistingAmmoSerial = null;
                                });
                              },
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Text(
                              'rounds FFE followed by R',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 65,
                            child: DropdownButtonFormField<String>(
                              initialValue: numberController.text.isEmpty
                                  ? null
                                  : numberController.text,
                              dropdownColor: const Color(0xFF2A2A2A),
                              style: const TextStyle(color: Colors.white),
                              iconEnabledColor: Colors.white,
                              decoration: const InputDecoration(
                                hintText: '1-6',
                                isDense: true,
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.white38),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.red),
                                ),
                              ),
                              items: List.generate(
                                6,
                                (index) => DropdownMenuItem(
                                  value: '${index + 1}',
                                  child: Text('${index + 1}'),
                                ),
                              ),
                              onChanged: (value) {
                                setDialogState(() {
                                  numberController.text = value ?? '';
                                  selectedExistingAmmoSerial = null;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, _SerialDialogResult.delete),
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, _SerialDialogResult.save);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (!mounted || result == null) {
      targetController.dispose();
      letterController.dispose();
      binaryController.dispose();
      numberController.dispose();
      return;
    }

    final updatedSerial = SerialBlock(
      start: serial.start,
      end: serial.end,
      targetNumber: targetController.text.trim(),
      remarksLetter: letterController.text.trim(),
      remarksBinary: _normaliseFfe(binaryController.text),
      remarksNumber: numberController.text.trim(),
      ammunitionSerial: serial.ammunitionSerial,
    );

    targetController.dispose();
    letterController.dispose();
    binaryController.dispose();
    numberController.dispose();

    setState(() {
      if (result == _SerialDialogResult.delete) {
        lines[lineIndex].serials = lines[lineIndex].serials
            .where((s) => !identical(s, serial))
            .toList();
      } else if (result == _SerialDialogResult.save) {
        lines[lineIndex].serials = lines[lineIndex].serials.map((s) {
          return identical(s, serial) ? updatedSerial : s;
        }).toList();
      }

      _rebuildAmmoRemarksFromLines();
    });
  }

  Future<void> handleTimelineTap({
    required int lineIndex,
    required double dx,
    required double width,
  }) async {
    final tappedIndex = getTappedNotch(dx, width);
    if (tappedIndex == null) return;

    final tappedSerial = getTappedSerial(
      lineIndex: lineIndex,
      notchIndex: tappedIndex,
    );

    final pendingStart = pendingStarts[lineIndex];

    if (pendingStart == null) {
      if (tappedSerial != null) {
        await showSerialDialog(lineIndex: lineIndex, serial: tappedSerial);
        return;
      }

      setState(() {
        pendingStarts[lineIndex] = tappedIndex;
        previewEnds[lineIndex] = tappedIndex;
      });
      return;
    }

    if (tappedSerial != null) {
      setState(() {
        pendingStarts[lineIndex] = null;
        previewEnds[lineIndex] = null;
      });
      return;
    }

    final newStart = pendingStart < tappedIndex ? pendingStart : tappedIndex;
    final newEnd = pendingStart > tappedIndex ? pendingStart : tappedIndex;

    setState(() {
      pendingStarts[lineIndex] = null;
      previewEnds[lineIndex] = null;
    });

    if ((newEnd - newStart + 1) < minSerialLength) return;

    final allowed = canPlaceSerial(
      existing: lines[lineIndex].serials,
      newStart: newStart,
      newEnd: newEnd,
    );

    if (!allowed) return;

    final serial = SerialBlock(start: newStart, end: newEnd);

    setState(() {
      lines[lineIndex].serials = [...lines[lineIndex].serials, serial]
        ..sort((a, b) => a.start.compareTo(b.start));
    });

    await showSerialDialog(lineIndex: lineIndex, serial: serial);
  }

  void cancelPendingTap(int lineIndex) {
    setState(() {
      pendingStarts[lineIndex] = null;
      previewEnds[lineIndex] = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final mediaSize = MediaQuery.of(context).size;

    const double timelineWidth = 1100;
    const double timelineHeight = 50;
    const double leftPanelWidth = 110;
    const double totalRowWidth = leftPanelWidth + timelineWidth + 70;

    const double rowVisualHeight = 58;
    const double headerHeight = 52;
    const double footerHeight = 120;
    const double topBottomPadding = 40;

    final totalContentHeight =
        headerHeight +
        (lineCount * rowVisualHeight) +
        footerHeight +
        topBottomPadding;

    final fitScaleX = mediaSize.width / totalRowWidth;
    final fitScaleY = mediaSize.height / totalContentHeight;
    final fitScale = fitScaleX < fitScaleY ? fitScaleX : fitScaleY;

    final minutesPerDot = _minutesPerDot();
    final minutesPerDotText = minutesPerDot % 1 == 0
        ? minutesPerDot.toStringAsFixed(0)
        : minutesPerDot.toStringAsFixed(1);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: InteractiveViewer(
            clipBehavior: Clip.none,
            transformationController: transformationController,
            minScale: fitScale,
            maxScale: 3.0,
            constrained: false,
            panEnabled: false,
            boundaryMargin: const EdgeInsets.all(200),
            child: SingleChildScrollView(
              child: SizedBox(
                width: totalRowWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Row(
                        children: [
                          const SizedBox(width: leftPanelWidth),
                          SizedBox(
                            width: timelineWidth,
                            child: buildScheduleHeader(timelineWidth),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...List.generate(lineCount, (lineIndex) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 20,
                              child: Text(
                                '${lineIndex + 1}',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 80,
                              child: TextField(
                                controller: lines[lineIndex].labelController,
                                style: const TextStyle(color: Colors.white),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 8,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Colors.white38,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderSide: BorderSide(color: Colors.red),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapUp: (details) {
                                handleTimelineTap(
                                  lineIndex: lineIndex,
                                  dx: details.localPosition.dx,
                                  width: timelineWidth,
                                );
                              },
                              onLongPress: () {
                                cancelPendingTap(lineIndex);
                              },
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  size: const Size(
                                    timelineWidth,
                                    timelineHeight,
                                  ),
                                  painter: TimelinePainter(
                                    notchCount: notchCount,
                                    serials: List<SerialBlock>.from(
                                      lines[lineIndex].serials,
                                    ),
                                    previewStart: pendingStarts[lineIndex],
                                    previewEnd: previewEnds[lineIndex],
                                    minutesPerDot: minutesPerDot,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _buildLineTotalBox(lineIndex),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    Text(
                      '$minutesPerDotText minute(s) per dot. Tap once for start, tap again for end. Long press a line to cancel a pending bar.',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                    buildAmmoLegend(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ignore: unused_field
enum _SerialDialogResult { save, delete, cancel }

class TimelinePainter extends CustomPainter {
  final int notchCount;
  final List<SerialBlock> serials;
  final int? previewStart;
  final int? previewEnd;
  final double minutesPerDot;

  TimelinePainter({
    required this.notchCount,
    required this.serials,
    required this.previewStart,
    required this.previewEnd,
    required this.minutesPerDot,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final greyPaint = Paint()
      ..color = Colors.grey
      ..strokeWidth = 2;

    final redPaint = Paint()
      ..color = Colors.red
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final whitePaint = Paint()
      ..color = Colors.grey
      ..strokeWidth = 2;

    final previewPaint = Paint()
      ..color = Colors.orange
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final previewMarkerPaint = Paint()
      ..color = Colors.orange
      ..strokeWidth = 3;

    const textAboveStyle = TextStyle(
      color: Colors.white,
      fontSize: 12,
      fontWeight: FontWeight.bold,
    );

    const textBelowStyle = TextStyle(
      color: Colors.white,
      fontSize: 14,
      fontWeight: FontWeight.bold,
    );

    const roundsStyle = TextStyle(
      color: Colors.blueGrey,
      fontSize: 11,
      fontWeight: FontWeight.bold,
    );

    final double spacing = (size.width - timelineMargin * 2) / (notchCount - 1);
    final double centerY = size.height / 2;

    bool isInsideAnySerial(int i) {
      for (final serial in serials) {
        if (i >= serial.start && i <= serial.end) {
          return true;
        }
      }
      return false;
    }

    bool isBoundaryOfAnySerial(int i) {
      for (final serial in serials) {
        if (i == serial.start || i == serial.end) {
          return true;
        }
      }
      return false;
    }

    int? previewMin;
    int? previewMax;
    if (previewStart != null && previewEnd != null) {
      previewMin = previewStart! < previewEnd! ? previewStart! : previewEnd!;
      previewMax = previewStart! > previewEnd! ? previewStart! : previewEnd!;
    }

    for (int i = 0; i < notchCount; i++) {
      final double x = timelineMargin + i * spacing;

      final bool isBoundary = isBoundaryOfAnySerial(i);
      final bool isMajor = i % 5 == 0;
      final bool inSerial = isInsideAnySerial(i);

      final bool inPreview =
          previewMin != null &&
          previewMax != null &&
          i >= previewMin &&
          i <= previewMax;

      final bool isPreviewBoundary = i == previewStart || i == previewEnd;

      Paint paint = greyPaint;

      if (isBoundary) {
        paint = redPaint;
      } else if (inSerial && isMajor) {
        paint = whitePaint;
      } else if (inSerial) {
        paint = redPaint;
      }

      if (isMajor || isBoundary) {
        canvas.drawLine(
          Offset(x, centerY - 15),
          Offset(x, centerY + 15),
          paint,
        );
      } else {
        canvas.drawCircle(Offset(x, centerY), 3, paint);
      }

      if (inPreview) {
        if (isMajor || isPreviewBoundary) {
          canvas.drawLine(
            Offset(x, centerY - 12),
            Offset(x, centerY + 12),
            previewMarkerPaint,
          );
        } else {
          canvas.drawCircle(Offset(x, centerY), 2.5, previewMarkerPaint);
        }
      }
    }

    for (final serial in serials) {
      final startX = timelineMargin + serial.start * spacing;
      final endX = timelineMargin + serial.end * spacing;
      final midX = (startX + endX) / 2;

      canvas.drawLine(Offset(startX, centerY), Offset(endX, centerY), redPaint);

      if (serial.targetNumber.isNotEmpty) {
        final textPainter = TextPainter(
          text: TextSpan(text: serial.targetNumber, style: textAboveStyle),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout();

        final textX = midX - textPainter.width / 2;
        final textY = centerY - textPainter.height - 5;

        final bgPaint = Paint()..color = Colors.black;

        canvas.drawRect(
          Rect.fromLTRB(
            textX - 3,
            textY - 1,
            textX + textPainter.width + 3,
            textY + textPainter.height + 1,
          ),
          bgPaint,
        );

        textPainter.paint(canvas, Offset(textX, textY));
      }

      if (serial.ammunitionSerial.isNotEmpty) {
        final textPainter = TextPainter(
          text: TextSpan(text: serial.ammunitionSerial, style: textBelowStyle),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout();

        final textX = midX - textPainter.width / 2;
        final textY = centerY + 5;

        final bgPaint = Paint()..color = Colors.black;

        canvas.drawRect(
          Rect.fromLTRB(
            textX - 3,
            textY - 1,
            textX + textPainter.width + 3,
            textY + textPainter.height + 1,
          ),
          bgPaint,
        );

        textPainter.paint(canvas, Offset(textX, textY));
      }

      final totalRounds = serial.totalRoundsForMinutesPerDot(minutesPerDot);

      if (totalRounds > 0) {
        final roundsPainter = TextPainter(
          text: TextSpan(text: '$totalRounds', style: roundsStyle),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout();

        final roundsX = endX - roundsPainter.width - 8;
        final roundsY = centerY + 20 - roundsPainter.height;

        final bgPaint = Paint()..color = Colors.black;

        canvas.drawRect(
          Rect.fromLTRB(
            roundsX - 2,
            roundsY - 1,
            roundsX + roundsPainter.width + 2,
            roundsY + roundsPainter.height + 1,
          ),
          bgPaint,
        );

        roundsPainter.paint(canvas, Offset(roundsX, roundsY));
      }
    }

    if (previewMin != null && previewMax != null) {
      final startX = timelineMargin + previewMin * spacing;
      final endX = timelineMargin + previewMax * spacing;

      canvas.drawLine(
        Offset(startX, centerY),
        Offset(endX, centerY),
        previewPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant TimelinePainter oldDelegate) {
    if (oldDelegate.notchCount != notchCount ||
        oldDelegate.previewStart != previewStart ||
        oldDelegate.previewEnd != previewEnd ||
        oldDelegate.minutesPerDot != minutesPerDot ||
        oldDelegate.serials.length != serials.length) {
      return true;
    }

    for (int i = 0; i < serials.length; i++) {
      final a = oldDelegate.serials[i];
      final b = serials[i];

      if (a.start != b.start ||
          a.end != b.end ||
          a.targetNumber != b.targetNumber ||
          a.remarksLetter != b.remarksLetter ||
          a.remarksBinary != b.remarksBinary ||
          a.remarksNumber != b.remarksNumber ||
          a.ammunitionSerial != b.ammunitionSerial) {
        return true;
      }
    }

    return false;
  }
}
