class LottoDraw {
  final int drwNo;
  final DateTime drwNoDate;
  final List<int> numbers;
  final int bonus;

  LottoDraw({
    required this.drwNo,
    required this.drwNoDate,
    required this.numbers,
    required this.bonus,
  });

  factory LottoDraw.fromJson(Map<String, dynamic> j) {
    // returnValue가 "success"일 때만 유효
    if (j['returnValue'] != 'success') {
      throw Exception('회차 데이터 없음');
    }
    final nums = [
      j['drwtNo1'], j['drwtNo2'], j['drwtNo3'],
      j['drwtNo4'], j['drwtNo5'], j['drwtNo6'],
    ].map<int>((e) => (e as num).toInt()).toList()..sort();

    return LottoDraw(
      drwNo: (j['drwNo'] as num).toInt(),
      drwNoDate: DateTime.parse(j['drwNoDate']),
      numbers: nums,
      bonus: (j['bnusNo'] as num).toInt(),
    );
  }
}
