import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const LottoApp());

class LottoApp extends StatelessWidget {
  const LottoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '로또 추천 앱',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
      ),
      home: const Home(),
    );
  }
}

/// 홈: 하단 3탭 (추천 / 전회차 / 히스토리)
class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = const [
      RecommendTab(),
      LottoTab(),
      HistoryTab(),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('로또 추천 앱')),
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.auto_awesome), label: '추천'),
          NavigationDestination(icon: Icon(Icons.history_edu), label: '전회차'),
          NavigationDestination(icon: Icon(Icons.list), label: '히스토리'),
        ],
      ),
    );
  }
}

//////////////////////////////
// 추천 탭
//////////////////////////////
class RecommendTab extends StatefulWidget {
  const RecommendTab({super.key});
  @override
  State<RecommendTab> createState() => _RecommendTabState();
}

class _RecommendTabState extends State<RecommendTab> {
  List<int> nums = [];
  bool saving = false;

  List<int> _generate() {
    final r = Random();
    final s = <int>{};
    while (s.length < 6) {
      s.add(r.nextInt(45) + 1);
    }
    final list = s.toList()..sort();
    return list;
  }

  Future<void> _save() async {
    if (nums.isEmpty) return;
    setState(() => saving = true);
    try {
      final items = await Store.load();
      items.insert(0, nums);
      await Store.save(items);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('히스토리에 저장했습니다.')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('번호 추천', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              if (nums.isNotEmpty)
                Wrap(
                  spacing: 10, runSpacing: 10,
                  children: nums.map((n) => CircleAvatar(radius: 22, child: Text('$n'))).toList(),
                )
              else
                const Text('아래 버튼을 눌러 번호를 생성하세요.'),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => setState(() => nums = _generate()),
                icon: const Icon(Icons.casino),
                label: const Text('번호 생성'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: saving || nums.isEmpty ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('히스토리에 저장'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

//////////////////////////////
// 전회차 조회 탭 (동행복권 API)
//////////////////////////////
class LottoTab extends StatefulWidget {
  const LottoTab({super.key});
  @override
  State<LottoTab> createState() => _LottoTabState();
}

class _LottoTabState extends State<LottoTab> {
  String status = '조회 전';
  List<int> nums = [];
  int bonus = 0;
  String title = '';
  bool loading = false;

  Future<void> _run(Future<void> Function() task) async {
    if (loading) return;
    setState(() => loading = true);
    try {
      await task();
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _fetchKnown1100() async {
    setState(() {
      status = '1100회 조회 중...';
      nums = [];
      bonus = 0;
      title = '';
    });
    try {
      final d = await LottoService.fetchDraw(1100);
      setState(() {
        nums = d.numbers;
        bonus = d.bonus;
        title = '${d.drwNo}회';
        status = '완료(고정 회차)';
      });
    } catch (e) {
      setState(() => status = '실패: $e');
    }
  }

  Future<void> _fetchLatest() async {
    setState(() {
      status = '최신 회차 조회 중...';
      nums = [];
      bonus = 0;
      title = '';
    });
    try {
      final d = await LottoService.fetchLatest(hint: 1250);
      setState(() {
        nums = d.numbers;
        bonus = d.bonus;
        title = '${d.drwNo}회';
        status = '완료(최신)';
      });
    } catch (e) {
      setState(() => status = '실패: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title.isEmpty ? '전회차 번호 조회' : title,
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              if (nums.isNotEmpty)
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: nums
                      .map((n) => CircleAvatar(
                            radius: 22,
                            child: Text('$n', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ))
                      .toList(),
                )
              else
                Text(status),
              if (bonus > 0) ...[
                const SizedBox(height: 8),
                Text('보너스: $bonus'),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: loading ? null : () => _run(_fetchKnown1100),
                      icon: const Icon(Icons.bug_report_outlined),
                      label: const Text('1100회 테스트 조회'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: loading ? null : () => _run(_fetchLatest),
                      icon: const Icon(Icons.refresh),
                      label: const Text('최신 회차 불러오기'),
                    ),
                  ),
                ],
              ),
              if (loading) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
              ],
              const SizedBox(height: 8),
              Text(
                status,
                style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.secondary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 동행복권 API 모델
class LottoDraw {
  final int drwNo;
  final DateTime date;
  final List<int> numbers;
  final int bonus;

  LottoDraw({
    required this.drwNo,
    required this.date,
    required this.numbers,
    required this.bonus,
  });

  factory LottoDraw.fromJson(Map<String, dynamic> j) {
    final nums = [
      j['drwtNo1'], j['drwtNo2'], j['drwtNo3'],
      j['drwtNo4'], j['drwtNo5'], j['drwtNo6'],
    ].map<int>((e) => (e as num).toInt()).toList()
      ..sort();

    // ✅ 이름있는 매개변수로 생성자 호출 (이전 에러 원인 해결)
    return LottoDraw(
      drwNo: (j['drwNo'] as num).toInt(),
      date: DateTime.parse(j['drwNoDate']),
      numbers: nums,
      bonus: (j['bnusNo'] as num).toInt(),
    );
  }
}

/// 동행복권 API 호출
class LottoService {
  static const String _base =
      'https://www.dhlottery.co.kr/common.do?method=getLottoNumber&drwNo=';

  static Future<LottoDraw> fetchDraw(int drwNo) async {
    final uri = Uri.parse('$_base$drwNo');

    final res = await http
        .get(uri, headers: {
          'Accept': 'application/json',
          'User-Agent': 'LottoApp/1.0 (+flutter)'
        })
        .timeout(const Duration(seconds: 10));

    final body = utf8.decode(res.bodyBytes);
    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode}');
    }

    Map<String, dynamic> j;
    try {
      j = jsonDecode(body) as Map<String, dynamic>;
    } catch (e) {
      throw Exception('JSON 파싱 실패');
    }

    if (j['returnValue'] != 'success') {
      throw Exception('회차 데이터 없음($drwNo)');
    }

    return LottoDraw.fromJson(j);
  }

  /// hint에서 아래로 내려가며 첫 success 회차를 찾는다.
  static Future<LottoDraw> fetchLatest({int hint = 1250, int maxProbe = 200}) async {
    for (int i = 0; i < maxProbe; i++) {
      final n = hint - i;
      if (n <= 0) break;
      try {
        return await fetchDraw(n);
      } catch (_) {
        await Future.delayed(const Duration(milliseconds: 120));
      }
    }
    throw Exception('최신 회차 탐색 실패(hint=$hint)');
  }
}

//////////////////////////////
// 히스토리 탭 (로컬 저장)
//////////////////////////////
class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key});
  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  List<List<int>> items = [];
  bool loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      items = await Store.load();
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _clear() async {
    await Store.save([]);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('저장된 번호가 없습니다.'),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('새로고침'),
            ),
          ],
        ),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              const Text('히스토리', style: TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              TextButton.icon(
                onPressed: _clear,
                icon: const Icon(Icons.delete_sweep_outlined),
                label: const Text('전체 삭제'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (_, i) {
              final a = items[i];
              return Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8, runSpacing: 8,
                      children: a.map((n) => Chip(label: Text('$n'))).toList(),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// 간단 로컬 저장소 (SharedPreferences)
class Store {
  static const _key = 'history';

  static Future<List<List<int>>> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null) return [];
    final List data = jsonDecode(raw);
    return data.map<List<int>>((e) => (e as List).cast<int>()).toList();
  }

  static Future<void> save(List<List<int>> items) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(items));
  }
}
