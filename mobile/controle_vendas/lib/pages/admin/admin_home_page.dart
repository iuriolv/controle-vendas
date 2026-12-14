import 'package:material_ui/material_ui.dart';
import '../../main.dart';
import 'lojas_page.dart';
import 'usuarios_page.dart';
import 'vendas/vendas_page.dart';
import 'dashboard_page.dart';
import 'estoque_page.dart';
import 'movimentacoes_page.dart';
import 'fechamento_page.dart';

class AdminHomePage extends StatelessWidget {
  final String username;
  final VoidCallback onLogout;

  const AdminHomePage({
    super.key,
    required this.username,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.roxoEscuro,
        foregroundColor: AppColors.branco,
        title: const Text(
          'Painel Administrativo',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: onLogout,
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.roxo,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bem-vindo!',
                    style: TextStyle(
                      color: AppColors.branco,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    username,
                    style: const TextStyle(
                      color: AppColors.branco,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            _AdminMenuCard(
              icon: Icons.dashboard_outlined,
              titulo: 'Dashboard',
              descricao: 'Visualizar métricas e estatísticas do sistema',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const DashboardPage(),
                  ),
                );
              },
            ),

            const SizedBox(height: 28),

            const Text(
              'Gerenciamento',
              style: TextStyle(
                color: AppColors.roxoEscuro,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _AdminMenuCard(
              icon: Icons.point_of_sale_outlined,
              titulo: 'Vendas',
              descricao: 'Acompanhar e gerenciar vendas',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const VendasPage(),
                  ),
                );
              },
            ),
            _AdminMenuCard(
              icon: Icons.attach_money_outlined,
              titulo: 'Fechamento',
              descricao: 'Fechamento diário de vendas',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const FechamentoPage(),
                  ),
                );
              },
            ),
            _AdminMenuCard(
              icon: Icons.inventory_2_outlined,
              titulo: 'Estoque',
              descricao: 'Gerenciar produtos e movimentações de estoque',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const EstoquePage(),
                  ),
                );
              },
            ),
            _AdminMenuCard(
              icon: Icons.history_outlined,
              titulo: 'Movimentações',
              descricao: 'Visualizar as movimentações de estoque',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const MovimentacoesPage(),
                  ),
                );
              },
            ),
            _AdminMenuCard(
              icon: Icons.store_outlined,
              titulo: 'Lojas',
              descricao: 'Gerenciar lojas cadastradas',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const LojasPage(),
                  ),
                );
              },
            ),
            _AdminMenuCard(
              icon: Icons.people_outline,
              titulo: 'Usuários',
              descricao: 'Gerenciar administradores e vendedores',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const UsuariosPage(),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            Center(
              child: Text(
                'AÇAÍ-LÂNDIA • CONTROLE DE VENDAS',
                style: TextStyle(
                  color: AppColors.textoSecundario,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminMenuCard extends StatelessWidget {
  final IconData icon;
  final String titulo;
  final String descricao;
  final VoidCallback onTap;

  const _AdminMenuCard({
    required this.icon,
    required this.titulo,
    required this.descricao,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: AppColors.branco,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borda),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.roxo.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: AppColors.roxo,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: const TextStyle(
                          color: AppColors.roxoEscuro,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        descricao,
                        style: const TextStyle(
                          color: AppColors.textoSecundario,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textoSecundario,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}