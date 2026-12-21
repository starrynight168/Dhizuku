import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart' show GlyphIcon, Glyphs;
import 'package:prism_ui/prism_ui.dart' as prism;

import 'app_components.dart';
import 'app_navigation.dart';
import 'app_typography.dart';
import 'glyphs.dart';
import 'texts.dart';

class _LicenseItem {
  const _LicenseItem({
    required this.name,
    required this.subtitle,
    required this.bodies,
    this.url,
  });

  final String name;
  final String subtitle;
  final List<String> bodies;
  final String? url;
}

const String _apache2Notice = '''Apache License, Version 2.0

Licensed under the Apache License, Version 2.0 (the "License"); you may not use this software except in compliance with the License. You may obtain a copy of the License at:

https://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software distributed under the License is distributed on an "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied. See the License for the specific language governing permissions and limitations under the License.''';

const String _mitShizukuLicense = '''MIT License

Copyright (c) RikkaApps

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.''';

const List<_LicenseItem> _androidLicenses = [
  _LicenseItem(
    name: 'Dhizuku-SERVER_API',
    subtitle: '0.3.0 · Apache-2.0',
    url: 'https://github.com/iamr0s/Dhizuku-API',
    bodies: [_apache2Notice],
  ),
  _LicenseItem(
    name: 'Shizuku-API',
    subtitle: '13.1.5 · MIT',
    url: 'https://github.com/RikkaApps/Shizuku-API',
    bodies: [_mitShizukuLicense],
  ),
  _LicenseItem(
    name: 'AndroidHiddenApiBypass',
    subtitle: '6.2 · Apache-2.0',
    url: 'https://github.com/LSPosed/AndroidHiddenApiBypass',
    bodies: [_apache2Notice],
  ),
  _LicenseItem(
    name: 'Koin',
    subtitle: '4.2.2 · Apache-2.0',
    url: 'https://github.com/InsertKoinIO/koin',
    bodies: [_apache2Notice],
  ),
  _LicenseItem(
    name: 'AndroidX Core KTX',
    subtitle: '1.19.1 · Apache-2.0',
    url: 'https://developer.android.com/jetpack/androidx/releases/core',
    bodies: [_apache2Notice],
  ),
  _LicenseItem(
    name: 'AndroidX Lifecycle',
    subtitle: '2.11.0 · Apache-2.0',
    url: 'https://developer.android.com/jetpack/androidx/releases/lifecycle',
    bodies: [_apache2Notice],
  ),
  _LicenseItem(
    name: 'AndroidX Biometric',
    subtitle: '1.1.0 · Apache-2.0',
    url: 'https://developer.android.com/jetpack/androidx/releases/biometric',
    bodies: [_apache2Notice],
  ),
  _LicenseItem(
    name: 'AndroidX Room',
    subtitle: '2.8.5 · Apache-2.0',
    url: 'https://developer.android.com/jetpack/androidx/releases/room',
    bodies: [_apache2Notice],
  ),
  _LicenseItem(
    name: 'AndroidX Annotation',
    subtitle: '1.11.0 · Apache-2.0',
    url: 'https://developer.android.com/jetpack/androidx/releases/annotation',
    bodies: [_apache2Notice],
  ),
  _LicenseItem(
    name: 'Kotlin Standard Library',
    subtitle: '2.4.20 · Apache-2.0',
    url: 'https://github.com/JetBrains/kotlin',
    bodies: [_apache2Notice],
  ),
  _LicenseItem(
    name: 'Kotlinx Coroutines',
    subtitle: 'Apache-2.0',
    url: 'https://github.com/Kotlin/kotlinx.coroutines',
    bodies: [_apache2Notice],
  ),
];

class OpenSourceLicensesPage extends StatefulWidget {
  const OpenSourceLicensesPage({super.key});

  @override
  State<OpenSourceLicensesPage> createState() => _OpenSourceLicensesPageState();
}

class _OpenSourceLicensesPageState extends State<OpenSourceLicensesPage> {
  List<_LicenseItem>? _flutterLicenses;
  Object? _loadError;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadFlutterLicenses();
  }

  Future<void> _loadFlutterLicenses() async {
    try {
      final grouped = <String, List<String>>{};
      await for (final entry in LicenseRegistry.licenses) {
        final text = entry.paragraphs
            .map((paragraph) {
              final prefix = paragraph.indent > 0
                  ? '  ' * paragraph.indent
                  : '';
              return '$prefix${paragraph.text}';
            })
            .join('\n\n')
            .trim();
        if (text.isEmpty) continue;
        for (final package in entry.packages) {
          final list = grouped.putIfAbsent(package, () => <String>[]);
          if (!list.contains(text)) list.add(text);
        }
      }
      final sortedNames = grouped.keys.toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      if (!mounted) return;
      setState(() {
        _loadError = null;
        _flutterLicenses = sortedNames
            .map(
              (name) => _LicenseItem(
                name: name,
                subtitle: '',
                bodies: grouped[name]!,
              ),
            )
            .toList();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _flutterLicenses = const <_LicenseItem>[];
      });
    }
  }

  void _openDetail(BuildContext context, _LicenseItem item) {
    Navigator.of(context).push(
      dhizukuPageRoute<void>((_) => _OpenSourceLicenseDetailPage(item: item)),
    );
  }

  String _licenseCountLabel(BuildContext context, int count) =>
      tr(context, 'license_count').replaceAll('{count}', '$count');

  List<_LicenseItem> _filter(List<_LicenseItem> items) {
    final normalized = _query.trim().toLowerCase();
    if (normalized.isEmpty) return items;
    return items
        .where(
          (item) =>
              item.name.toLowerCase().contains(normalized) ||
              item.subtitle.toLowerCase().contains(normalized),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = prism.Theme.of(context).colorScheme;
    final androidItems = _filter(_androidLicenses);
    final flutterItems = _flutterLicenses == null
        ? null
        : _filter(_flutterLicenses!);
    return DhizukuScaffold(
      appBar: DhizukuAppBar(title: Text(tr(context, 'open_source_licenses'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          prism.SearchField(
            hintText: tr(context, 'search'),
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 16),
          if (androidItems.isNotEmpty) ...[
            DhizukuSectionTitle(tr(context, 'licenses_android_group')),
            DhizukuCard(
              child: Column(
                children: [
                  for (var i = 0; i < androidItems.length; i++) ...[
                    if (i > 0) const DhizukuDivider(indent: 16, endIndent: 16),
                    DhizukuListRow(
                      title: Text(androidItems[i].name),
                      subtitle: Text(androidItems[i].subtitle),
                      trailing: const GlyphIcon(Glyphs.chevronForward),
                      onPressed: () => _openDetail(context, androidItems[i]),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
          DhizukuSectionTitle(tr(context, 'licenses_flutter_group')),
          if (flutterItems == null)
            DhizukuCard(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(context, 'licenses_loading'),
                      style: AppTypography.supportingText(context).copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const prism.LinearProgressIndicator(),
                  ],
                ),
              ),
            )
          else if (_loadError != null)
            DhizukuCard(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  '$_loadError',
                  style: AppTypography.supportingText(context).copyWith(
                    color: colors.error,
                  ),
                ),
              ),
            )
          else if (flutterItems.isEmpty)
            DhizukuCard(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  tr(context, 'licenses_empty'),
                  style: AppTypography.supportingText(context).copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            DhizukuCard(
              child: Column(
                children: [
                  for (var i = 0; i < flutterItems.length; i++) ...[
                    if (i > 0) const DhizukuDivider(indent: 16, endIndent: 16),
                    DhizukuListRow(
                      title: Text(flutterItems[i].name),
                      subtitle: Text(
                        _licenseCountLabel(
                          context,
                          flutterItems[i].bodies.length,
                        ),
                      ),
                      trailing: const GlyphIcon(Glyphs.chevronForward),
                      onPressed: () => _openDetail(context, flutterItems[i]),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _OpenSourceLicenseDetailPage extends StatelessWidget {
  const _OpenSourceLicenseDetailPage({required this.item});

  final _LicenseItem item;

  @override
  Widget build(BuildContext context) {
    final colors = prism.Theme.of(context).colorScheme;
    return DhizukuScaffold(
      appBar: DhizukuAppBar(title: Text(item.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          if (item.url != null) ...[
            DhizukuCard(
              child: DhizukuListRow(
                leading: const GlyphIcon(DhizukuGlyphs.openInNew),
                title: Text(tr(context, 'license_project_homepage')),
                subtitle: Text(item.url!),
                trailing: const GlyphIcon(Glyphs.chevronForward),
                onPressed: () => openDhizukuUrl(context, item.url!),
              ),
            ),
            const SizedBox(height: 16),
          ],
          for (var i = 0; i < item.bodies.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            DhizukuCard(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  item.bodies[i],
                  style: AppTypography.supportingText(context).copyWith(
                    height: 1.5,
                    color: colors.onSurface,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
