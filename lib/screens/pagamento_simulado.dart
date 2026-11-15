import 'package:flutter/material.dart';
import '../model/servico_model.dart';

const _gold = Color(0xFFE19827);
String _money(num value) =>
    'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';

class PagamentoSimuladoScreen extends StatefulWidget {
  final List<ServicoModel> services;
  final String appointmentLabel;
  final double total;
  final int duration;
  final Future<Map<String, dynamic>> Function(String method) onConfirm;

  const PagamentoSimuladoScreen({
    super.key,
    required this.services,
    required this.appointmentLabel,
    required this.total,
    required this.duration,
    required this.onConfirm,
  });

  @override
  State<PagamentoSimuladoScreen> createState() =>
      _PagamentoSimuladoScreenState();
}

class _PagamentoSimuladoScreenState extends State<PagamentoSimuladoScreen> {
  String _method = 'pix';
  bool _declinedCard = false;
  bool _processing = false;
  String? _error;
  Map<String, dynamic>? _receipt;

  Future<void> _pay() async {
    if (_processing || _receipt != null) return;
    setState(() {
      _processing = true;
      _error = null;
    });
    try {
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      if (_method == 'cartao' && _declinedCard) {
        setState(
          () => _error =
              'Pagamento simulado recusado. Escolha o cartão aprovado ou Pix e tente novamente. Nenhuma reserva foi criada.',
        );
        return;
      }
      final result = await widget.onConfirm(_method);
      if (!mounted) return;
      setState(() => _receipt = result);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Widget _panel(List<Widget> children) => Card(
    color: const Color(0xFF1E1E1E),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: Colors.white12),
    ),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final payment = _receipt?['payment'] as Map?;
    final paidMethod = payment?['method'] ?? _method;
    return PopScope(
      canPop: !_processing && _receipt == null,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !_processing && _receipt != null) {
          Navigator.pop(context, true);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: Text(
            _receipt == null
                ? 'Pagamento simulado'
                : 'Comprovante da simulação',
          ),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.redAccent),
                  ),
                ),
              ElevatedButton.icon(
                onPressed: _processing
                    ? null
                    : (_receipt == null
                          ? _pay
                          : () => Navigator.pop(context, true)),
                icon: _processing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(_receipt == null ? Icons.lock_outline : Icons.check),
                label: Text(
                  _receipt != null
                      ? 'Concluir'
                      : _processing
                      ? 'Processando simulação...'
                      : 'Simular pagamento de ${_money(widget.total)}',
                ),
              ),
            ],
          ),
        ),
        body: AbsorbPointer(
          absorbing: _processing,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _gold.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _gold.withValues(alpha: .5)),
                ),
                child: const Text(
                  'SIMULAÇÃO • Nenhuma cobrança será realizada. Não informe dados bancários ou de cartão reais.',
                  style: TextStyle(color: _gold),
                ),
              ),
              const SizedBox(height: 16),
              if (_receipt != null) ...[
                const Center(
                  child: Icon(
                    Icons.check_circle_outline,
                    color: _gold,
                    size: 76,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Agendamento confirmado',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _gold,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pagamento simulado aprovado. Este comprovante não representa uma transação financeira.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
              ],
              _panel([
                const Text(
                  'Resumo do atendimento',
                  style: TextStyle(
                    color: _gold,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ...widget.services.map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(child: Text(s.nome)),
                        Text(_money(s.preco)),
                      ],
                    ),
                  ),
                ),
                const Divider(color: Colors.white24),
                Text(widget.appointmentLabel),
                Text('Duração: ${widget.duration} minutos'),
                const SizedBox(height: 12),
                Text(
                  'Total: ${_money(payment?['amount'] as num? ?? widget.total)}',
                  style: const TextStyle(
                    color: _gold,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ]),
              if (_receipt == null) ...[
                const SizedBox(height: 16),
                const Text(
                  'Forma de pagamento',
                  style: TextStyle(
                    color: _gold,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'pix',
                      label: Text('Pix'),
                      icon: Icon(Icons.pix),
                    ),
                    ButtonSegment(
                      value: 'cartao',
                      label: Text('Cartão'),
                      icon: Icon(Icons.credit_card),
                    ),
                  ],
                  selected: {_method},
                  onSelectionChanged: (values) => setState(() {
                    _method = values.first;
                    _error = null;
                  }),
                ),
                const SizedBox(height: 16),
                if (_method == 'pix')
                  _panel([
                    const Text(
                      'Pix demonstrativo',
                      style: TextStyle(
                        color: _gold,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Center(
                      child: Icon(Icons.qr_code_2, size: 112, color: _gold),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Imagem ilustrativa, sem chave ou código de pagamento válido. Use o botão abaixo para simular a confirmação.',
                    ),
                  ])
                else
                  _panel([
                    const Text(
                      'Cartão de demonstração',
                      style: TextStyle(
                        color: _gold,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<bool>(
                      initialValue: _declinedCard,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Escolha um cartão fictício',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: false,
                          child: Text('•••• 4242 — Aprovação'),
                        ),
                        DropdownMenuItem(
                          value: true,
                          child: Text('•••• 0002 — Recusa'),
                        ),
                      ],
                      onChanged: (value) => setState(() {
                        _declinedCard = value ?? false;
                        _error = null;
                      }),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'TITULAR DE TESTE\nValidade e código de segurança simulados.\nCrédito à vista • 1 parcela',
                    ),
                  ]),
                const SizedBox(height: 20),
                const SizedBox(height: 8),
                const Text(
                  'A reserva e o aviso ao administrador só são criados quando a simulação é aprovada e o horário ainda está disponível.',
                  style: TextStyle(color: Colors.white60),
                ),
              ] else ...[
                _panel([
                  Text(
                    'Forma: ${paidMethod == 'pix' ? 'Pix' : 'Cartão de teste'}',
                  ),
                  const Text('Situação: aprovado (simulação)'),
                  Text('Reserva: ${_receipt!['id']}'),
                  if (payment?['reference'] != null)
                    SelectableText('Comprovante: ${payment!['reference']}'),
                ]),
                const SizedBox(height: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
