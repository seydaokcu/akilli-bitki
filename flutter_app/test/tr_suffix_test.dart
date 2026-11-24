import 'package:akilli_bitki_app/app/helpers.dart' show accusative, genitive;
import 'package:akilli_bitki_app/utils/tr_suffix.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ayrılma ve yönelme ekleri', () {
    expect(fromNum(81), "81'den");
    expect(fromNum(60), "60'tan");
    expect(fromNum(40), "40'tan");
    expect(fromNum(30), "30'dan");
    expect(toNum(34), "34'e");
    expect(toNum(40), "40'a");
    expect(toNum(2), "2'ye");
    expect(toNum(6), "6'ya");
    expect(toNum(100), "100'e");
  });

  test('belirtme ve ilgi eki, rakamla biten adlar', () {
    expect(accusative('bitki2'), "bitki2'yi");
    expect(accusative('Aloe 10'), "Aloe 10'u");
    expect(accusative('Pothos'), "Pothos'u");
    expect(accusative('Monstera'), "Monstera'yı");
    expect(genitive('Monstera'), "Monstera'nın");
    expect(genitive('Pothos'), "Pothos'un");
    expect(genitive('Kaktüs'), "Kaktüs'ün");
    expect(genitive('bitki3'), "bitki3'ün");
  });
}
