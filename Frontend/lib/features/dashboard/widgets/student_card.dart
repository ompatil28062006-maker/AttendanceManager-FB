import 'package:flutter/material.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants.dart';
import '../../../data/models/student.dart';
import 'remark_dialog.dart';

class StudentCard extends StatefulWidget {
  final Student student;
  final Function(String remark) onRemarkSubmitted;

  const StudentCard({
    super.key,
    required this.student,
    required this.onRemarkSubmitted,
  });

  @override
  State<StudentCard> createState() => _StudentCardState();
}

class _StudentCardState extends State<StudentCard> {
  bool _isExpanded = false;

  Future<void> _makeCall(String phoneNumber) async {
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    try {
      final res = await FlutterPhoneDirectCaller.callNumber(cleanPhone);
      if (res != true) {
        final uri = Uri.parse('tel:$cleanPhone');
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      try {
        final uri = Uri.parse('tel:$cleanPhone');
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (err) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error launching call for $phoneNumber: $err')),
          );
        }
      }
    }
  }

  void _handleCallPressed() {
    final studentPhone = widget.student.studentPhone?.trim();
    final fatherPhone = widget.student.fatherPhone?.trim();

    final hasStudent = studentPhone != null && studentPhone.isNotEmpty;
    final hasFather = fatherPhone != null && fatherPhone.isNotEmpty;

    if (hasStudent && hasFather) {
      // Bottom sheet to choose phone number
      showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Call ${widget.student.name}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primaryNavy),
              ),
              const SizedBox(height: 6),
              const Text('Select number to dial:', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              const SizedBox(height: 16),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.primaryNavyLight,
                  child: Icon(Icons.person, color: Colors.white),
                ),
                title: const Text('Student Phone'),
                subtitle: Text(studentPhone),
                trailing: const Icon(Icons.call, color: AppColors.statusSuccess),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _makeCall(studentPhone);
                },
              ),
              const Divider(),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.accentGold,
                  child: Icon(Icons.family_restroom, color: AppColors.primaryNavyDark),
                ),
                title: const Text('Father / Guardian Phone'),
                subtitle: Text(fatherPhone),
                trailing: const Icon(Icons.call, color: AppColors.statusSuccess),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _makeCall(fatherPhone);
                },
              ),
            ],
          ),
        ),
      );
    } else if (hasStudent) {
      _makeCall(studentPhone);
    } else if (hasFather) {
      _makeCall(fatherPhone);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No phone number available for this student')),
      );
    }
  }

  Future<void> _handleAddRemark() async {
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => RemarkDialog(
        studentName: widget.student.name,
        initialRemark: widget.student.remark,
      ),
    );

    if (result != null && result.isNotEmpty) {
      widget.onRemarkSubmitted(result);
    }
  }

  Color _getPercentColor(double percent) {
    return AppTheme.getAttendancePercentColor(percent);
  }

  Color _getPercentBg(double percent) {
    return AppTheme.getAttendancePercentBg(percent);
  }

  @override
  Widget build(BuildContext context) {
    final isDone = widget.student.status == 'done';
    final percentColor = _getPercentColor(widget.student.overallPercent);
    final percentBg = _getPercentBg(widget.student.overallPercent);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: isDone ? AppColors.statusDoneBg.withValues(alpha: 0.5) : AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDone ? AppColors.statusDone.withValues(alpha: 0.3) : AppColors.borderLight,
          width: isDone ? 1.5 : 1.0,
        ),
        boxShadow: isDone
            ? []
            : AppStyles.cardShadow,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // PRN & Percent Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: percentBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: percentColor.withValues(alpha: 0.4), width: 1.5),
                      ),
                      child: Text(
                        '${widget.student.overallPercent.toStringAsFixed(0)}%',
                        style: TextStyle(
                          color: percentColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Student Name & PRN
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  widget.student.name,
                                  style: AppStyles.cardTitle.copyWith(
                                    color: isDone ? AppColors.textSecondary : AppColors.textPrimary,
                                    decoration: isDone ? TextDecoration.lineThrough : null,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isDone)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.statusDoneBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.statusDone.withValues(alpha: 0.3)),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.check_circle_rounded, size: 13, color: AppColors.statusDone),
                                      SizedBox(width: 4),
                                      Text(
                                        'DONE',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.statusDone,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'PRN: ${widget.student.prn}  •  ${widget.student.overallAttended}/${widget.student.overallTotal} Attended',
                            style: AppStyles.captionText,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Remark display if available
                if (widget.student.remark != null && widget.student.remark!.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundSecondary,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.mark_chat_read_outlined, size: 16, color: AppColors.primaryNavy),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.student.remark!,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textPrimary,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Action Buttons Row (Call = Vibrant Filled CTA, Add Response = Secondary Outlined)
                Row(
                  children: [
                    // Call Button (Vibrant Emerald CTA)
                    Expanded(
                      flex: 4,
                      child: ElevatedButton.icon(
                        onPressed: _handleCallPressed,
                        icon: const Icon(Icons.call, size: 16),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Call'),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accentGreen,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Add / Edit Response Button (Outlined Secondary)
                    Expanded(
                      flex: 6,
                      child: OutlinedButton.icon(
                        onPressed: _handleAddRemark,
                        icon: Icon(isDone ? Icons.edit_note : Icons.add_comment_outlined, size: 16),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(isDone ? 'Edit Remark' : 'Add Response'),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDone ? AppColors.textSecondary : AppColors.primaryNavy,
                          side: BorderSide(color: isDone ? AppColors.borderLight : AppColors.primaryNavy, width: 1.2),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),

                    // Expand Subject Breakdown Button
                    const SizedBox(width: 4),
                    IconButton(
                      icon: Icon(
                        _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                        color: AppColors.textSecondary,
                      ),
                      tooltip: 'Subject Breakdown',
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        setState(() {
                          _isExpanded = !_isExpanded;
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Subject Breakdown Accordion
          if (_isExpanded) ...[
            const Divider(height: 1),
            Container(
              padding: const EdgeInsets.all(14),
              color: AppColors.backgroundLight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SUBJECT BREAKDOWN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMuted,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (widget.student.subjectBreakdown.isEmpty)
                    const Text('No detailed subject data available.', style: TextStyle(fontSize: 12, color: AppColors.textMuted))
                  else
                    ...widget.student.subjectBreakdown.entries.map((entry) {
                      final subName = entry.key;
                      final detail = entry.value;
                      final subColor = _getPercentColor(detail.percent);

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                subName,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '${detail.attended}/${detail.total}',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              width: 50,
                              alignment: Alignment.centerRight,
                              child: Text(
                                '${detail.percent.toStringAsFixed(0)}%',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: subColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
