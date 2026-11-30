import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

const updateChannel = MethodChannel('schoolrun/update');

class UpdateRelease {
  const UpdateRelease(this.version, this.notes, this.apkUrl);
  final String version;
  final String notes;
  final String? apkUrl;

  factory UpdateRelease.fromJson(Map<String, dynamic> json) {
    final version = json['tag_name'] as String? ?? '';
    if (parseVersion(version) == null) throw const FormatException('无法识别发布版本号');
    final assets = json['assets'];
    String? url;
    if (assets is List) {
      for (final item in assets) {
        if (item is Map &&
            (item['name'] as String? ?? '').toLowerCase().endsWith('.apk')) {
          final candidate =
              Uri.tryParse(item['browser_download_url'] as String? ?? '');
          if (candidate != null &&
              candidate.scheme == 'https' &&
              candidate.host.isNotEmpty) {
            url = candidate.toString();
            break;
          }
        }
      }
    }
    return UpdateRelease(version, json['body'] as String? ?? '', url);
  }
}

/// Compare semantic versions including prereleases; build metadata does not affect precedence.
List<String>? parseVersion(String text) {
  final match = RegExp(
          r'^[vV]?(\d+(?:\.\d+)*)(?:-([0-9A-Za-z.-]+))?(?:\+[0-9A-Za-z.-]+)?$')
      .firstMatch(text.trim());
  if (match == null) return null;
  return [match[1]!, match[2] ?? ''];
}

int compareVersions(String left, String right) {
  final a = parseVersion(left), b = parseVersion(right);
  if (a == null || b == null) throw const FormatException('无法识别版本号');
  final av = a[0].split('.').map(int.parse).toList();
  final bv = b[0].split('.').map(int.parse).toList();
  for (var i = 0; i < (av.length > bv.length ? av.length : bv.length); i++) {
    final result =
        (i < av.length ? av[i] : 0).compareTo(i < bv.length ? bv[i] : 0);
    if (result != 0) return result;
  }
  if (a[1] == b[1]) return 0;
  if (a[1].isEmpty) return 1;
  if (b[1].isEmpty) return -1;
  final ap = a[1].split('.'), bp = b[1].split('.');
  for (var i = 0; i < ap.length && i < bp.length; i++) {
    final an = int.tryParse(ap[i]), bn = int.tryParse(bp[i]);
    final result = an != null && bn != null
        ? an.compareTo(bn)
        : an != null
            ? -1
            : bn != null
                ? 1
                : ap[i].compareTo(bp[i]);
    if (result != 0) return result;
  }
  return ap.length.compareTo(bp.length);
}

Future<UpdateRelease> fetchRelease(String source) async {
  final host = source == 'github' ? 'api.github.com' : 'gitee.com';
  final path = source == 'github'
      ? '/repos/YaoZA233/SchoolRunToolBox/releases/latest'
      : '/api/v5/repos/YaoZA233/SchoolRunToolBox/releases/latest';
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
  try {
    final request = await client.getUrl(Uri.https(host, path));
    request.headers.set(HttpHeaders.userAgentHeader, 'SchoolRunToolBox');
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close().timeout(const Duration(seconds: 20));
    if (response.statusCode != 200)
      throw HttpException('服务器返回 ${response.statusCode}');
    final body = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 20));
    return UpdateRelease.fromJson(jsonDecode(body) as Map<String, dynamic>);
  } finally {
    client.close(force: true);
  }
}

Future<String> installedVersion() async =>
    (await updateChannel.invokeMethod<String>('version')) ?? '';

Future<void> checkForUpdates(BuildContext context, String source,
    {bool silent = false}) async {
  try {
    final current = await installedVersion();
    final release = await fetchRelease(source);
    if (!context.mounted) return;
    // A startup notice or another page may have opened while the request ran.
    while (silent &&
        context.mounted &&
        ModalRoute.of(context)?.isCurrent == false) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    if (!context.mounted) return;
    if (compareVersions(release.version, current) <= 0) {
      if (!silent)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('当前已是最新版本（$current）')));
      return;
    }
    await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
              title: Text('发现新版本 ${release.version}'),
              content: SizedBox(
                  width: double.maxFinite,
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            '当前版本 $current · ${source == 'github' ? 'GitHub' : 'Gitee'}'),
                        const SizedBox(height: 12),
                        Flexible(
                            child: Markdown(
                                data: release.notes.trim().isEmpty
                                    ? '暂无更新说明'
                                    : release.notes,
                                shrinkWrap: true,
                                onTapLink: (text, href, title) {
                                  final uri = Uri.tryParse(href ?? '');
                                  if (uri != null &&
                                      (uri.scheme == 'https' ||
                                          uri.scheme == 'http')) {
                                    const MethodChannel('schoolrun/platform')
                                        .invokeMethod<bool>(
                                            'openUrl', {'url': uri.toString()});
                                  }
                                })),
                        if (release.apkUrl == null)
                          const Text('此版本暂未提供 APK 下载，请稍后再试。'),
                      ])),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('稍后')),
                FilledButton(
                    onPressed: release.apkUrl == null
                        ? null
                        : () async {
                            try {
                              await updateChannel.invokeMethod<void>(
                                  'download', {
                                'url': release.apkUrl,
                                'version': release.version
                              });
                              if (!dialogContext.mounted) return;
                              Navigator.pop(dialogContext);
                              if (context.mounted)
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('已开始下载，完成后将打开安装界面')));
                            } catch (_) {
                              if (dialogContext.mounted)
                                ScaffoldMessenger.of(dialogContext)
                                    .showSnackBar(const SnackBar(
                                        content: Text('无法开始下载，请稍后重试')));
                            }
                          },
                    child: const Text('下载并安装'))
              ],
            ));
  } catch (error) {
    if (!silent && context.mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('检查更新失败：$error')));
  }
}
