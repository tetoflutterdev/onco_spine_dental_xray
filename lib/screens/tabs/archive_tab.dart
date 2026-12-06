import 'dart:io';
import 'package:flutter/material.dart';
import '../../models/xray_case.dart';
import '../../services/case_storage_service.dart';

class ArchiveTab extends StatefulWidget {
  final CaseStorageService storageService;
  final void Function(XrayCase selectedCase) onOpenCase;

  const ArchiveTab({
    super.key,
    required this.storageService,
    required this.onOpenCase,
  });

  @override
  State<ArchiveTab> createState() => _ArchiveTabState();
}

class _ArchiveTabState extends State<ArchiveTab> {
  XrayCategory? _filterCategory;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.storageService,
      builder: (context, _) {
        final all = widget.storageService.allCases;
        final filtered = _filterCategory == null
            ? all
            : all.where((c) => c.category == _filterCategory).toList();

        return Column(
          children: [
            // شريط الفلترة حسب التخصص
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Row(
                children: [
                  FilterChip(
                    label: Text('الكل (${all.length})'),
                    selected: _filterCategory == null,
                    onSelected: (_) => setState(() => _filterCategory = null),
                  ),
                  const SizedBox(width: 8),
                  ...XrayCategory.values.map((cat) {
                    final count = all.where((c) => c.category == cat).length;
                    return Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: FilterChip(
                        avatar: Icon(cat.icon, size: 16, color: cat.badgeColor),
                        label: Text('${cat.shortLabel} ($count)'),
                        selected: _filterCategory == cat,
                        onSelected: (_) =>
                            setState(() => _filterCategory = cat),
                      ),
                    );
                  }),
                ],
              ),
            ),

            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Text(
                        'لا توجد حالات محفوظة في هذا القسم حتى الآن.',
                        style: TextStyle(color: Colors.white60),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        final thumbPath = (item.annotatedImagePath != null &&
                                File(item.annotatedImagePath!).existsSync())
                            ? item.annotatedImagePath!
                            : item.enhancedImagePath;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(10),
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 58,
                                height: 58,
                                child: File(thumbPath).existsSync()
                                    ? Image.file(
                                        File(thumbPath),
                                        fit: BoxFit.cover,
                                      )
                                    : Icon(
                                        item.category.icon,
                                        color: item.category.badgeColor,
                                      ),
                              ),
                            ),
                            title: Text(
                              item.patientName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  '${item.category.shortLabel} • العمر: ${item.patientAge} سنة',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white70,
                                  ),
                                ),
                                if (item.findings.isNotEmpty)
                                  Text(
                                    item.findings.first.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: item.category.badgeColor,
                                    ),
                                  ),
                              ],
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Color(0xFFFF5A5F),
                              ),
                              onPressed: () =>
                                  widget.storageService.deleteCase(item.id),
                            ),
                            onTap: () => widget.onOpenCase(item),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
