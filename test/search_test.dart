import 'package:csc_picker/csc_picker.dart';
import 'package:csc_picker/src/choice_list.dart';
import 'package:csc_picker/src/fold.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('folds case, accents and punctuation', () {
    expect(foldText('São Tomé'), 'sao tome');
    expect(foldText('Łódź'), 'lodz');
    expect(foldText('İstanbul'), 'istanbul');
    expect(foldText('Đà Nẵng'), 'da nang');
    expect(foldText('Sa\u0303o'), 'sao');
    expect(foldText("Hawke's Bay"), 'hawkes bay');
    expect(foldText(' Guinea - Bissau '), 'guinea bissau');
    expect(foldText('دبي'), 'دبي');
    expect(foldText('New York'), 'new york');
    expect(foldText(' New  York '), 'new york');
    expect(foldText(''), '');
  });

  test('ranks codes, then prefixes, then words, then the rest', () {
    CscItem item(String title, [List<String> codes = const []]) => CscItem(
      field: CscField.country,
      value: title,
      title: title,
      codes: codes,
    );
    final index = ChoiceIndex([
      item('Romania'),
      item('Sultanate of Oman'),
      item('Oman'),
      item('Mexico', ['OM']),
    ]);
    expect(index.search('om').map((i) => i.title), [
      'Mexico',
      'Oman',
      'Sultanate of Oman',
      'Romania',
    ]);
    expect(index.search('  '), hasLength(4));
    expect(index.search('zzz'), isEmpty);
  });

  test('ignores an Arabic article only when nothing else matches', () {
    CscItem item(String title) =>
        CscItem(field: CscField.state, value: title, title: title);
    final index = ChoiceIndex([
      item('Sharqia'),
      item('Al Jawf'),
      item('El Oro'),
      item('Oromia'),
    ]);
    Iterable<String> titles(String query) =>
        index.search(query).map((i) => i.title);
    expect(titles('Al-Sharqia'), ['Sharqia']);
    expect(titles('ash sharqia'), ['Sharqia']);
    expect(titles('El Oro'), ['El Oro']);
    expect(titles('al'), ['Al Jawf']);
    expect(titles('Al-Nowhere'), isEmpty);
  });
}
