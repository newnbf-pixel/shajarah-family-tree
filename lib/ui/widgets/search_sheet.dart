import 'package:material_ui/material_ui.dart';

import '../../state/family_tree_controller.dart';

class SearchSheet extends StatefulWidget {
  const SearchSheet({
    super.key,
    required this.controller,
    required this.onSelectMember,
  });

  final FamilyTreeController controller;
  final ValueChanged<String> onSelectMember;

  @override
  State<SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends State<SearchSheet> {
  final _queryCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final results = widget.controller.intel.search(_query);

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF152226) : const Color(0xFFFAF8F3),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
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
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: TextField(
              controller: _queryCtrl,
              autofocus: true,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'ابحث بالاسم، الفرع، الرمز النسبي (1.2)، أو المدينة...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _queryCtrl.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? const Center(
                    child: Text('لا توجد نتائج مطابقة للبحث.'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: results.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final m = results[index];
                      final meta = widget.controller.intel.metaById[m.id];
                      final color = widget.controller.intel.resolveNodeColor(
                        m.id,
                        widget.controller.colorMode,
                        isDark: isDark,
                      );
                      return ListTile(
                        tileColor:
                            isDark ? const Color(0xFF1D2D32) : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                          side: BorderSide(color: color.withValues(alpha: 0.25)),
                        ),
                        leading: CircleAvatar(
                          backgroundColor: color.withValues(alpha: 0.16),
                          child: Text(
                            meta?.lineageCode ?? '',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: color,
                            ),
                          ),
                        ),
                        title: Text(
                          m.displayNameWithTitle,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${meta?.fullPaternalLineage ?? ''}\n${meta?.activeBranchName ?? ''} • الجيل ${meta?.generation ?? ''}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        isThreeLine: true,
                        trailing: Icon(Icons.my_location_rounded, color: color),
                        onTap: () {
                          Navigator.pop(context);
                          widget.onSelectMember(m.id);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
