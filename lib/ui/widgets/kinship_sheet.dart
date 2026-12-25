import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';
import '../pdf_preview_screen.dart';

class KinshipSheet extends StatefulWidget {
  const KinshipSheet({
    super.key,
    required this.controller,
    this.initialFromId,
  });

  final FamilyTreeController controller;
  final String? initialFromId;

  @override
  State<KinshipSheet> createState() => _KinshipSheetState();
}

class _KinshipSheetState extends State<KinshipSheet> {
  String? _fromId;
  String? _toId;

  @override
  void initState() {
    super.initState();
    final members = widget.controller.document.members;
    _fromId = widget.initialFromId ??
        widget.controller.selectedMemberId ??
        (members.isNotEmpty ? members.first.id : null);
    if (members.length > 1) {
      _toId = members
          .firstWhere((m) => m.id != _fromId, orElse: () => members.last)
          .id;
    } else {
      _toId = _fromId;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final members = widget.controller.document.members;
    final result = (_fromId != null && _toId != null)
        ? widget.controller.intel.computeKinship(_fromId!, _toId!)
        : null;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF152226) : const Color(0xFFFAF8F3),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 4.5,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
            child: Row(
              children: [
                const Icon(Icons.hub_rounded, color: Color(0xFFC6933A)),
                const SizedBox(width: 8),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'حاسبة صلة القرابة الذكية',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'احسب درجة القرابة والجد المشترك بين أي فردين في الشجرة',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
              children: [
                _buildMemberDropdown(
                  label: 'الفرد الأول (المرجع)',
                  value: _fromId,
                  members: members,
                  onChanged: (v) => setState(() => _fromId = v),
                ),
                const SizedBox(height: 10),
                Center(
                  child: IconButton.filledTonal(
                    tooltip: 'تبديل الطرفين',
                    onPressed: () {
                      setState(() {
                        final tmp = _fromId;
                        _fromId = _toId;
                        _toId = tmp;
                      });
                    },
                    icon: const Icon(Icons.swap_vert_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                _buildMemberDropdown(
                  label: 'الفرد الثاني (المراد معرفة قرابته)',
                  value: _toId,
                  members: members,
                  onChanged: (v) => setState(() => _toId = v),
                ),
                const SizedBox(height: 16),
                if (result != null) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1D2D32) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFC6933A),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFC6933A)
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                result.relationshipTitle,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFB47B1B),
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'المسافة: ${result.upSteps + result.downSteps}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          result.detailedExplanation,
                          style: const TextStyle(fontSize: 13.5, height: 1.5),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'مسار النسب الرابط:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            for (var i = 0;
                                i < result.pathMemberIds.length;
                                i++) ...[
                              _PathChip(
                                name: widget.controller.intel
                                        .memberById[result.pathMemberIds[i]]
                                        ?.name ??
                                    '',
                                isLca: result.pathMemberIds[i] ==
                                    result.lowestCommonAncestorId,
                              ),
                              if (i < result.pathMemberIds.length - 1)
                                const Icon(Icons.arrow_back_rounded, size: 14),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            widget.controller.setKinshipComparison(
                              result.fromId,
                              result.toId,
                            );
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.route_rounded, size: 18),
                          label: const Text('تتبع على الشجرة'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PdfPreviewScreen(
                                  controller: widget.controller,
                                  kinshipCertificate: result,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.picture_as_pdf_rounded,
                            size: 18,
                          ),
                          label: const Text('طباعة PDF'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberDropdown({
    required String label,
    required String? value,
    required List<FamilyMember> members,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: members.map((m) {
        final meta = widget.controller.intel.metaById[m.id];
        return DropdownMenuItem<String>(
          value: m.id,
          child: Text(
            '${meta?.lineageCode ?? ''} • ${m.displayNameWithTitle} (${meta?.activeBranchName ?? ''})',
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }
}

class _PathChip extends StatelessWidget {
  const _PathChip({required this.name, required this.isLca});

  final String name;
  final bool isLca;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isLca
            ? const Color(0xFFC6933A)
            : Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isLca ? '★ $name' : name,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: isLca ? Colors.white : null,
        ),
      ),
    );
  }
}
