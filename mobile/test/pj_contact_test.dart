import 'package:flutter_test/flutter_test.dart';
import 'package:si_melayur/services/pj_contact.dart';

void main() {
  test('Login help opens WhatsApp to the general PJ number', () {
    final uri = loginHelpUri();
    expect(uri.host, 'wa.me');
    expect(uri.path, '/6285253000485');
    expect(uri.queryParameters['text'], contains('belum bisa masuk'));
  });

  test('PJ chat numbers are normalised to the 62 prefix', () {
    expect(
      pjChatUri(phone: '+62 852-5300-0485', message: 'x').path,
      '/6285253000485',
    );
    expect(
      pjChatUri(phone: '0852 5300 0485', message: 'x').path,
      '/6285253000485',
    );
  });
}
