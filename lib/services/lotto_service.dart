import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'lotto_model.dart';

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
      debugPrint('HTTP ${res.statusCode} body=$body');
      throw Exception('HTTP ${res.statusCode}');
    }

    Map<String, dynamic> j;
    try {
      j = jsonDecode(body) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('JSON decode fail: $e raw=$body');
      throw Exception('JSON 파싱 실패');
    }

    if (j['returnValue'] != 'success') {
      debugPrint('drwNo=$drwNo returnValue=${j['returnValue']} raw=$body');
      throw Exception('회차 데이터 없음($drwNo)');
    }

    return LottoDraw.fromJson(j);
  }

  /// 최신 회차 근처부터 아래로 내려가며 첫 success를 찾는다.
  static Future<LottoDraw> fetchLatest({int hint = 1250, int maxProbe = 200}) async {
    for (int i = 0; i < maxProbe; i++) {
      final n = hint - i;
      if (n <= 0) break;
      try {
        return await fetchDraw(n);
      } catch (e) {
        await Future.delayed(const Duration(milliseconds: 120));
      }
    }
    throw Exception('최신 회차 탐색 실패(hint=$hint)');
  }

  /// 디버그: 확실한 회차 하나(1100)만 조회해보는 함수
  static Future<LottoDraw> debugFetchKnown() => fetchDraw(1100);
}
