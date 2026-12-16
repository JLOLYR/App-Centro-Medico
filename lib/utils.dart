import 'package:intl/intl.dart';

String formatoPesos(num valor) =>
    '\$${NumberFormat.decimalPattern('es_CL').format(valor.round())}';

String fechaLarga(DateTime f) {
  final t = DateFormat("EEE, d MMM y", 'es').format(f);
  return t[0].toUpperCase() + t.substring(1);
}

String fechaCorta(DateTime f) => DateFormat('dd MMM', 'es').format(f);

String hora(DateTime f) => '${DateFormat('HH:mm').format(f)} hrs';

String diaCompleto(DateTime f) {
  final t = DateFormat("EEEE d 'de' MMMM", 'es').format(f);
  return t[0].toUpperCase() + t.substring(1);
}
