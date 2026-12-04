import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A reusable first-run guide and system readiness checklist.
class GettingStartedPage extends StatefulWidget {
  const GettingStartedPage({super.key});

  @override
  State<GettingStartedPage> createState() => _GettingStartedPageState();
}

class _GettingStartedPageState extends State<GettingStartedPage>
    with WidgetsBindingObserver {
  static const _platform = MethodChannel('schoolrun/platform');
  static const _setup = MethodChannel('schoolrun/setup');
  Map<Object?, Object?>? _status;
  bool _loading = true;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setup.setMethodCallHandler((call) async {
      if (call.method == 'permissionsChanged') await _refresh();
    });
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _setup.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final requestId = ++_requestId;
    try {
      final status =
          await _platform.invokeMapMethod<Object?, Object?>('getSetupStatus');
      if (mounted && requestId == _requestId) {
        setState(() {
          _status = status;
          _loading = false;
        });
      }
    } on PlatformException {
      if (mounted && requestId == _requestId) setState(() => _loading = false);
    } on MissingPluginException {
      if (mounted && requestId == _requestId) setState(() => _loading = false);
    }
  }

  Future<void> _openSetting(String method) async {
    try {
      final opened = await _platform.invokeMethod<bool>(method);
      if (mounted && opened != true) _showError();
    } on PlatformException {
      if (mounted) _showError();
    } on MissingPluginException {
      if (mounted) _showError();
    }
  }

  void _showError() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('无法打开系统页面，请在系统设置中手动查找。'),
    ));
  }

  bool? _value(String key) => _status?[key] as bool?;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final mock = _value('mockLocation');
    final developer = _value('developerOptions');
    final location = _value('locationPermission');
    final locationEnabled = _value('locationEnabled');
    final overlay = _value('overlay');
    final activity = _value('activityRecognition');
    final notifications = _value('notifications');
    final notificationRequest = _value('notificationRequestAvailable');
    final nfcAvailable = _value('nfcAvailable');
    final nfcEnabled = _value('nfcEnabled');
    return Scaffold(
      appBar: AppBar(
        title: const Text('开始使用'),
        actions: [
          IconButton(
            tooltip: '刷新状态',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.alt_route),
            label: const Text('前往路线库'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text('从一条路线开始', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text('先检查需要的系统设置，再创建或导入路线。可选功能可以之后再开启。',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: colors.onSurfaceVariant, height: 1.45)),
          const SizedBox(height: 20),
          const _Step(
              number: '01',
              title: '准备路线',
              detail: '进入路线库，新建路线并在地图上添加至少两个点；也可以导入已有路线。'),
          const _Step(
              number: '02',
              title: '启动模拟',
              detail: '在路线库选择路线，设置速度和圈数，然后点击“开始模拟”。'),
          const _Step(
              number: '03',
              title: '控制与结束',
              detail: '返回桌面后可用悬浮窗暂停或继续；回到模拟页面点击“结束”可停止模拟。'),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: Text('系统准备', style: theme.textTheme.titleLarge)),
            if (_loading)
              const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2)),
          ]),
          const SizedBox(height: 6),
          Text('点击对应项目进入设置；返回后会自动重新检查。',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant)),
          const SizedBox(height: 12),
          if (!_loading && _status == null)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text('暂时无法检查系统状态，请点击右上角刷新。'),
            ),
          _SetupCard(
            icon: Icons.my_location,
            title: '模拟位置',
            status: mock,
            detail: developer == false
                ? '先在“关于手机”中开启开发者选项，再选择 RunToolBox 作为模拟位置应用。不同手机的开启方式可能不同。'
                : '在开发者选项的“选择模拟位置信息应用”中选择 RunToolBox，路线模拟需要此设置。',
            actions: [
              if (developer == false)
                _SetupAction(
                    '关于手机', () => _openSetting('openDeviceInfoSettings')),
              _SetupAction(
                  '开发者选项', () => _openSetting('openMockLocationSettings')),
            ],
          ),
          _SetupCard(
            icon: Icons.location_on_outlined,
            title: '定位权限',
            status: location,
            detail: '地图定位和路线录制需要精确位置；如果权限请求未出现，请到应用设置中开启。',
            actions: [
              _SetupAction(
                  '请求定位权限', () => _openSetting('requestLocationPermission')),
              _SetupAction('应用设置', () => _openSetting('openAppSettings')),
            ],
          ),
          _SetupCard(
            icon: Icons.location_searching,
            title: '设备位置信息',
            status: locationEnabled,
            detail: '使用当前位置或录制真实路线时，需要开启手机的位置信息。',
            actions: [
              _SetupAction('位置设置', () => _openSetting('openLocationSettings'))
            ],
          ),
          _SetupCard(
            icon: Icons.picture_in_picture_alt_outlined,
            title: '悬浮窗 · 可选',
            status: overlay,
            detail: '允许显示在其他应用上层，才能在离开应用后使用模拟控制小窗。',
            actions: [
              _SetupAction('悬浮窗设置', () => _openSetting('openOverlayPermission'))
            ],
          ),
          _SetupCard(
            icon: Icons.directions_walk,
            title: '身体活动 · 可选',
            status: activity,
            detail: '真实步数联动需要身体活动权限；按速度或步频模拟不依赖它。',
            actions: [
              _SetupAction(
                  '请求身体活动权限', () => _openSetting('requestActivityPermission')),
              _SetupAction('应用设置', () => _openSetting('openAppSettings')),
            ],
          ),
          _SetupCard(
            icon: Icons.notifications_outlined,
            title: '通知 · 可选',
            status: notifications,
            detail: '允许通知后，可以更方便地查看后台模拟服务的运行提示。',
            actions: [
              if (notificationRequest != false)
                _SetupAction('请求通知权限',
                    () => _openSetting('requestNotificationPermission')),
              _SetupAction('应用设置', () => _openSetting('openAppSettings')),
            ],
          ),
          _SetupCard(
            icon: Icons.nfc,
            title: 'NFC · 可选',
            status: nfcAvailable == false ? null : nfcEnabled,
            statusLabel: nfcAvailable == false ? '设备不支持' : null,
            detail: nfcAvailable == false
                ? '此设备未检测到 NFC；路线功能仍可使用。'
                : '读取 NFC 标签时需要设备支持并开启 NFC，路线功能不依赖它。',
            actions: [
              if (nfcAvailable != false)
                _SetupAction('NFC 设置', () => _openSetting('openNfcSettings'))
            ],
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(
      {required this.number, required this.title, required this.detail});
  final String number;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
            width: 42,
            child: Text(number,
                style: TextStyle(
                    color: colors.primary, fontWeight: FontWeight.w700))),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 3),
          Text(detail,
              style: TextStyle(color: colors.onSurfaceVariant, height: 1.4)),
        ])),
      ]),
    );
  }
}

class _SetupAction {
  const _SetupAction(this.label, this.onPressed);
  final String label;
  final VoidCallback onPressed;
}

class _SetupCard extends StatelessWidget {
  const _SetupCard(
      {required this.icon,
      required this.title,
      required this.status,
      required this.detail,
      required this.actions,
      this.statusLabel});
  final IconData icon;
  final String title;
  final bool? status;
  final String detail;
  final String? statusLabel;
  final List<_SetupAction> actions;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
          child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: colors.primary, size: 21),
            const SizedBox(width: 10),
            Expanded(
                child:
                    Text(title, style: Theme.of(context).textTheme.titleSmall)),
            const SizedBox(width: 8),
            Text(
                statusLabel ??
                    (status == null
                        ? '未检查'
                        : status!
                            ? '已开启'
                            : '未开启'),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: status == true
                        ? colors.primary
                        : colors.onSurfaceVariant)),
          ]),
          const SizedBox(height: 8),
          Text(detail,
              style: TextStyle(color: colors.onSurfaceVariant, height: 1.4)),
          if (actions.isNotEmpty)
            Wrap(spacing: 8, children: [
              for (final action in actions)
                TextButton(
                    onPressed: action.onPressed, child: Text(action.label)),
            ]),
        ]),
      )),
    );
  }
}
