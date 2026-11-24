/// Sayılara Türkçe hâl eki: %81'den, %60'tan, %34'e, %40'a.
library;

String _spokenTail(int n) {
  n = n.abs();
  if (n == 0) return 'sıfır';
  const ones = ['', 'bir', 'iki', 'üç', 'dört', 'beş', 'altı', 'yedi', 'sekiz', 'dokuz'];
  const tens = ['', 'on', 'yirmi', 'otuz', 'kırk', 'elli', 'altmış', 'yetmiş', 'seksen', 'doksan'];
  if (n % 10 != 0) return ones[n % 10];
  if (n % 100 != 0) return tens[(n ~/ 10) % 10];
  if (n % 1000 != 0) return 'yüz';
  return 'bin';
}

bool _backVowel(String w) {
  for (var i = w.length - 1; i >= 0; i--) {
    if ('aıou'.contains(w[i])) return true;
    if ('eiöü'.contains(w[i])) return false;
  }
  return false;
}

/// Ayrılma hâli: 81 → "81'den", 60 → "60'tan".
String fromNum(num value) {
  final n = value.round();
  final w = _spokenTail(n);
  final hard = 'çfhkpsşt'.contains(w[w.length - 1]);
  return "$n'${hard ? 't' : 'd'}${_backVowel(w) ? 'a' : 'e'}n";
}

/// Yönelme hâli: 34 → "34'e", 40 → "40'a", 2 → "2'ye".
String toNum(num value) {
  final n = value.round();
  final w = _spokenTail(n);
  final vowelEnd = 'aeıioöuü'.contains(w[w.length - 1]);
  return "$n'${vowelEnd ? 'y' : ''}${_backVowel(w) ? 'a' : 'e'}";
}
