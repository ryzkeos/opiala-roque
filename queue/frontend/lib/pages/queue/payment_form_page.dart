import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/dynamic_form.dart';
import '../../components/common/layout.dart';
import '../../components/common/states.dart';
import '../../components/common/toast.dart';
import '../../services/api_client.dart';
import '../../state/app_scope.dart';
import '../../theme/tokens.dart';
import '../../components/common/justify_row.dart';

class PaymentTarget {
  const PaymentTarget({
    required this.order_id,
    required this.order_code,
    required this.buyer_name,
    required this.open_centavos,
    this.ticket_id,
    this.visit_id,
  });
  final int order_id;
  final String order_code;
  final String buyer_name;
  final int open_centavos;
  final int? ticket_id;
  final int? visit_id;
}

Future<void> open_payment_form(BuildContext context, PaymentTarget target) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => PaymentFormPage(target)));

class PaymentFormPage extends StatefulWidget {
  const PaymentFormPage(this.target, {super.key});
  final PaymentTarget target;

  @override
  State<PaymentFormPage> createState() => _PaymentFormPageState();
}

class _PaymentFormPageState extends State<PaymentFormPage> {
  Uint8List? _proof;

  Future<void> _take_photo() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 1600,
      imageQuality: 75,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (mounted) setState(() => _proof = bytes);
  }

  Future<void> _save(Map<String, Object?> values) async {
    if (values['method'] != 'cash' && values['reference_number'] == null) {
      throw ValidationError({'reference_number': 'Enter the reference number'});
    }
    final session = AppScope.of(context);
    final target = widget.target;
    final paid_at = DateTime.now().toUtc().toIso8601String();
    int? proof_id;
    var is_photo_dropped = false;
    if (_proof != null) {
      try {
        proof_id = await session.api.upload(_proof!, 'payment_proof');
      } on ApiException catch (error) {
        if (!error.is_network) rethrow;
        is_photo_dropped = true;
      }
    }
    final is_sent = await session.sync.submit(
      '/api/payments',
      {
        ...values,
        'order_id': target.order_id,
        'ticket_id': target.ticket_id,
        'visit_id': target.visit_id,
        'proof_upload_id': proof_id,
        'paid_at': paid_at,
      },
      '${format_money(values['amount_centavos'])} | ${target.order_code} | ${target.buyer_name}',
    );
    if (!mounted) return;
    show_toast(
      context,
      is_sent
          ? 'Payment sent for verification'
          : is_photo_dropped
          ? 'Saved on this device without the photo'
          : 'Saved on this device. It will send later',
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.target;
    return DetailScaffold(
      title: 'Record Payment',
      children: [
        DetailList([
          ('Buyer', target.buyer_name),
          ('Order', target.order_code),
          ('Open Balance', format_money(target.open_centavos)),
        ]),
        const SizedBox(height: Spacing.LG),
        const NoticeBanner('Count the money and check it before you save'),
        DynamicForm(
          specs: PAYMENT_FIELDS,
          submit_label: 'Save Payment',
          initial: {
            'amount_centavos': target.open_centavos,
            'method': 'cash',
            'received_from': target.buyer_name,
          },
          footer: [
            JustifyRow(
              justify: RowJustify.between,
              children: [
                AppButton(
                  _proof == null ? 'Add Proof Photo' : 'Retake Proof Photo',
                  icon: 'camera',
                  tone: ButtonTone.secondary,
                  on_press: _take_photo,
                ),
              ],
            ),
            if (_proof != null)
              Padding(
                padding: const EdgeInsets.only(top: Spacing.SM),
                child: Image.memory(_proof!, height: 180, fit: BoxFit.contain),
              ),
          ],
          on_submit: _save,
        ),
      ],
    );
  }
}
