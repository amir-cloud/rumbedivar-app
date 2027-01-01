import 'package:flutter_test/flutter_test.dart';
import 'package:rumbedivar/models/store_config.dart';

void main() {
  test('parses support options from the WordPress config response', () {
    final config = AppConfig.fromJson({
      'success': true,
      'config': {
        'support': {
          'faq_enabled': 0,
          'whatsapp_enabled': 1,
          'whatsapp_number': '989121234567',
          'chat_enabled': true,
          'chat_title': 'گفتگوی آنلاین',
          'chat_url': 'https://chat.example.com',
        },
      },
    });

    expect(config.support.faqEnabled, isFalse);
    expect(config.support.whatsappEnabled, isTrue);
    expect(config.support.whatsappNumber, '989121234567');
    expect(config.support.chatEnabled, isTrue);
    expect(config.support.chatTitle, 'گفتگوی آنلاین');
    expect(config.support.chatUrl, 'https://chat.example.com');
  });

  test(
    'keeps FAQ enabled and contact links disabled when config is missing',
    () {
      final config = AppConfig.fromJson(const {'success': true, 'config': {}});

      expect(config.support.faqEnabled, isTrue);
      expect(config.support.whatsappEnabled, isFalse);
      expect(config.support.whatsappNumber, isEmpty);
      expect(config.support.chatEnabled, isFalse);
      expect(config.support.chatTitle, 'چت آنلاین');
      expect(config.support.chatUrl, isEmpty);
    },
  );
}
