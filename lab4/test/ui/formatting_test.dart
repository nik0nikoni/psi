import 'package:currency_trends/ui/formatting.dart';
import 'package:flutter_test/flutter_test.dart';

String plain(String text) => text.replaceAll(' ', ' ').replaceAll(' ', ' ');

void main() {
  test('rates of regular size have 4 decimals', () {
    expect(plain(Fmt.rate(20.15)), '20,1500');
    expect(plain(Fmt.rate(0.0496)), '0,0496');
  });

  test('tiny rates get 6 decimals', () {
    expect(plain(Fmt.rate(0.000546)), '0,000546');
  });

  test('a small change of a large rate keeps 4 decimals', () {
    expect(plain(Fmt.signedRate(-0.0079, scale: 20.15)), '-0,0079');
    expect(plain(Fmt.signedRate(0.049, scale: 20.15)), '+0,0490');
  });

  test('a change of a tiny rate keeps 6 decimals', () {
    expect(plain(Fmt.signedRate(0.000012, scale: 0.0005)), '+0,000012');
  });

  test('money and percent', () {
    expect(plain(Fmt.money(2015)), '2 015,00');
    expect(plain(Fmt.money(0.0496)), '0,0496');
    expect(plain(Fmt.percent(-0.0392)), '-0,04 %');
    expect(plain(Fmt.percent(10)), '+10,00 %');
  });
}
