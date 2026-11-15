import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../model/servico_model.dart';
import '../services/agendamento_service.dart';
import '../services/servico_service.dart';
import 'pagamento_simulado.dart';

const _gold = Color(0xFFE19827);
String money(num value) =>
    'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
String hour(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';
String dateLabel(String day) => day.split('-').reversed.join('/');
String errorMessage(Object error) =>
    error.toString().replaceFirst('Exception: ', '');

ThemeData agendaTheme(BuildContext context) => ThemeData.dark().copyWith(
  scaffoldBackgroundColor: Colors.black,
  colorScheme: const ColorScheme.dark(
    primary: _gold,
    secondary: _gold,
    surface: Color(0xFF1E1E1E),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.black,
    foregroundColor: _gold,
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: _gold,
      foregroundColor: Colors.black,
    ),
  ),
);

class BookingScreen extends StatefulWidget {
  final ServicoModel? initialService;
  final AgendamentoService? service;
  final Stream<List<ServicoModel>>? services;
  const BookingScreen({
    super.key,
    this.initialService,
    this.service,
    this.services,
  });
  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _selected = <String>{};
  late final _service = widget.service ?? AgendamentoService();
  late final Stream<List<ServicoModel>> _catalog =
      widget.services ?? ServicoService().streamServicos();
  DateTime? _date;
  int? _minute;
  List<int> _slots = [];
  bool _loading = false;
  bool _saving = false;
  String? _error;
  double? _total;
  int? _duration;
  int _generation = 0;
  String? _requestId;

  @override
  void initState() {
    super.initState();
    final id = widget.initialService?.id;
    if (id != null) _selected.add(id);
  }

  String get _day =>
      '${_date!.year}-${_date!.month.toString().padLeft(2, '0')}-${_date!.day.toString().padLeft(2, '0')}';

  Future<void> _loadSlots() async {
    final generation = ++_generation;
    setState(() {
      _minute = null;
      _slots = [];
      _error = null;
      _total = null;
      _duration = null;
      _requestId = null;
      _loading = _date != null && _selected.isNotEmpty;
    });
    if (!_loading) return;
    try {
      final result = await _service.call('availableSlots', {
        'day': _day,
        'serviceIds': _selected.toList(),
      });
      if (!mounted || generation != _generation) return;
      setState(() {
        _slots = (result['slots'] as List).cast<int>();
        _total = (result['total'] as num).toDouble();
        _duration = (result['duration'] as num).toInt();
      });
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(() => _error = errorMessage(e));
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
      helpText: 'Selecione o dia',
      cancelText: 'Cancelar',
      confirmText: 'Selecionar',
      builder: (context, child) =>
          Theme(data: agendaTheme(context), child: child!),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
    await _loadSlots();
  }

  Future<void> _checkout(List<ServicoModel> services) async {
    if (_saving || _minute == null || _total == null || _duration == null) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final confirmed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (context) => Theme(
            data: agendaTheme(context),
            child: PagamentoSimuladoScreen(
              services: List.unmodifiable(services),
              appointmentLabel: '${dateLabel(_day)} às ${hour(_minute!)}',
              total: _total!,
              duration: _duration!,
              onConfirm: (method) async {
                _requestId ??= _service.newRequestId();
                return _service.call('createAppointment', {
                  'serviceIds': _selected.toList(),
                  'day': _day,
                  'minute': _minute,
                  'expectedTotal': _total,
                  'expectedDuration': _duration,
                  'requestId': _requestId,
                  'payment': {'simulated': true, 'method': method},
                });
              },
            ),
          ),
        ),
      );
      if (!mounted || confirmed != true) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Agendamento confirmado com pagamento simulado. Nenhuma cobrança realizada.',
          ),
        ),
      );
      Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: agendaTheme(context),
    child: Scaffold(
      appBar: AppBar(title: const Text('Seu agendamento')),
      body: StreamBuilder<List<ServicoModel>>(
        stream: _catalog,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Não foi possível carregar os serviços.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final catalog = snapshot.data!;
          final selected = catalog
              .where((s) => _selected.contains(s.id))
              .toList();
          final missing = selected.length != _selected.length;
          final previewTotal = selected.fold<double>(
            0,
            (n, s) => n + (s.preco * 100).round() / 100,
          );
          final previewDuration = selected.fold<int>(
            0,
            (n, s) => n + s.tempoMinutos,
          );
          final changed =
              _total != null &&
              ((_total! - previewTotal).abs() > .005 ||
                  _duration != previewDuration);
          return AbsorbPointer(
            absorbing: _saving,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Escolha seus serviços',
                  style: TextStyle(
                    color: _gold,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Combine serviços e escolha o horário. Na próxima etapa, simule o pagamento sem cobrança real.',
                ),
                if (catalog.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('Nenhum serviço disponível.'),
                  ),
                ...catalog.map(
                  (s) => Card(
                    child: CheckboxListTile(
                      value: _selected.contains(s.id),
                      title: Text(s.nome),
                      subtitle: Text(
                        '${money(s.preco)} • ${s.tempoMinutos} min',
                      ),
                      activeColor: _gold,
                      onChanged: (value) {
                        setState(() {
                          if (value == true) {
                            _selected.add(s.id!);
                          } else {
                            _selected.remove(s.id);
                          }
                        });
                        _loadSlots();
                      },
                    ),
                  ),
                ),
                if (missing)
                  TextButton(
                    onPressed: () {
                      setState(
                        () => _selected.removeWhere(
                          (id) => !catalog.any((s) => s.id == id),
                        ),
                      );
                      _loadSlots();
                    },
                    child: const Text('Serviço removido. Atualizar carrinho'),
                  ),
                const SizedBox(height: 16),
                Text(
                  'Resumo: ${selected.length} serviço(s) • $previewDuration min • ${money(previewTotal)}',
                  style: const TextStyle(
                    color: _gold,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: _chooseDate,
                  icon: const Icon(Icons.calendar_month),
                  label: Text(_date == null ? 'Escolher dia' : dateLabel(_day)),
                ),
                const Text(
                  'Segunda a sábado, 09:00–19:00 • horário de Brasília',
                  style: TextStyle(color: Colors.white60),
                ),
                const SizedBox(height: 16),
                if (_loading) const Center(child: CircularProgressIndicator()),
                if (!_loading &&
                    _date != null &&
                    _selected.isNotEmpty &&
                    _slots.isEmpty &&
                    _error == null)
                  const Text(
                    'Nenhum horário disponível. Escolha outro dia ou reduza os serviços.',
                  ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _slots
                      .map(
                        (minute) => ChoiceChip(
                          label: Text(hour(minute)),
                          selected: _minute == minute,
                          onSelected: (_) => setState(() {
                            _minute = minute;
                            _requestId = null;
                          }),
                        ),
                      )
                      .toList(),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  ),
                if (_date != null && _selected.isNotEmpty)
                  TextButton(
                    onPressed: _loadSlots,
                    child: const Text('Atualizar horários e valores'),
                  ),
                if (changed)
                  const Text(
                    'Os serviços foram atualizados. Atualize os horários e valores antes de confirmar.',
                    style: TextStyle(color: _gold),
                  ),
                const SizedBox(height: 20),
                if (_minute != null)
                  Text(
                    '${dateLabel(_day)} às ${hour(_minute!)} • ${money(_total ?? previewTotal)}',
                  ),
                ElevatedButton.icon(
                  onPressed:
                      !_saving &&
                          !_loading &&
                          !missing &&
                          !changed &&
                          _minute != null &&
                          _total != null
                      ? () => _checkout(selected)
                      : null,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check),
                  label: Text(
                    _saving ? 'Aguarde...' : 'Continuar para pagamento',
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class AppointmentsView extends StatefulWidget {
  final bool isAdmin;
  const AppointmentsView({super.key, this.isAdmin = false});
  @override
  State<AppointmentsView> createState() => _AppointmentsViewState();
}

class _AppointmentsViewState extends State<AppointmentsView> {
  final _service = AgendamentoService();
  late final _stream = _service.streamAppointments(widget.isAdmin);
  final _busy = <String>{};

  Future<void> _update(String id, String status) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Theme(
        data: agendaTheme(context),
        child: AlertDialog(
          title: Text(
            status == 'cancelado'
                ? 'Cancelar agendamento?'
                : 'Concluir atendimento?',
          ),
          content: Text(
            status == 'cancelado'
                ? 'O horário será liberado para outra reserva.'
                : 'O atendimento será marcado como concluído.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Voltar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy.add(id));
    try {
      await _service.call('updateAppointment', {'id': id, 'status': status});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorMessage(e))));
      }
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: agendaTheme(context),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.isAdmin ? 'Agenda da barbearia' : 'Meus agendamentos',
                  style: const TextStyle(
                    color: _gold,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (!widget.isAdmin)
                IconButton(
                  tooltip: 'Novo agendamento',
                  icon: const Icon(Icons.add, color: _gold),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BookingScreen()),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _stream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text(
                    'Não foi possível carregar a agenda. Entre novamente ou tente mais tarde.',
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snapshot.data!.docs.toList()
                ..sort(
                  (a, b) => (b.data()['startsAt'] as Timestamp).compareTo(
                    a.data()['startsAt'] as Timestamp,
                  ),
                );
              if (docs.isEmpty) {
                return const Center(
                  child: Text('Nenhum agendamento encontrado.'),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final d = doc.data();
                  final active = d['status'] == 'confirmado';
                  final started = (d['startsAt'] as Timestamp)
                      .toDate()
                      .isBefore(DateTime.now());
                  final status =
                      {
                        'confirmado': 'Confirmado',
                        'cancelado': 'Cancelado',
                        'concluido': 'Concluído',
                      }[d['status']] ??
                      d['status'];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: const BorderSide(color: Colors.white12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${dateLabel(d['day'] as String)} • ${hour(d['minute'] as int)}',
                            style: const TextStyle(
                              color: _gold,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (widget.isAdmin)
                            Text(
                              '${d['customerName']} • ${d['customerPhone']}',
                            ),
                          ...(d['items'] as List).map(
                            (item) => Text(
                              '${item['nome']} • ${money(item['preco'] as num)}',
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${d['duration']} min • ${money(d['total'] as num)} • $status',
                          ),
                          if (d['payment'] is Map) ...[
                            const SizedBox(height: 8),
                            Text(
                              '${(d['payment'] as Map)['method'] == 'pix' ? 'Pix' : 'Cartão de teste'} • ${(d['payment'] as Map)['status'] == 'cancelado' ? 'Simulação cancelada' : 'Pagamento simulado aprovado'}',
                              style: const TextStyle(color: _gold),
                            ),
                          ],
                          if (active)
                            Wrap(
                              spacing: 8,
                              children: [
                                if (widget.isAdmin || !started)
                                  TextButton(
                                    onPressed: _busy.contains(doc.id)
                                        ? null
                                        : () => _update(doc.id, 'cancelado'),
                                    child: const Text('Cancelar'),
                                  ),
                                if (widget.isAdmin && started)
                                  TextButton(
                                    onPressed: _busy.contains(doc.id)
                                        ? null
                                        : () => _update(doc.id, 'concluido'),
                                    child: const Text('Concluir'),
                                  ),
                              ],
                            ),
                          if (_busy.contains(doc.id))
                            const LinearProgressIndicator(),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}
