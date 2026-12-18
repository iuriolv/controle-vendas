from collections import defaultdict
from datetime import date
from decimal import Decimal
from django.db.models import Sum, Count
from django.utils import timezone
from rest_framework.generics import ListCreateAPIView, RetrieveUpdateDestroyAPIView
from rest_framework.exceptions import ValidationError, MethodNotAllowed, PermissionDenied
from rest_framework.views import APIView
from rest_framework.response import Response
from apps.lojas.models import Loja
from .models import Venda, ItemVenda
from .serializers import VendaSerializer
from .permissions import VendaPermission
from django.db import transaction

class VendaListCreateView(ListCreateAPIView):
    serializer_class = VendaSerializer
    permission_classes = [VendaPermission]

    def get_queryset(self):
        usuario = self.request.user

        vendas = Venda.objects.select_related(
            'loja',
            'usuario'
        ).prefetch_related(
            'itens',
            'itens__produto'
        )

        if usuario.tipo_usuario == 'ADMINISTRADOR':
            return vendas

        return vendas.filter(loja=usuario.loja)

    def perform_create(self, serializer):
        usuario = self.request.user

        if usuario.tipo_usuario == 'VENDEDOR':
            serializer.save(
                usuario=usuario,
                loja=usuario.loja
            )

        elif usuario.tipo_usuario == 'ADMINISTRADOR':
            serializer.save(usuario=usuario)

        else:
            raise ValidationError('Tipo de usuário inválido.')

class VendaDetailView(RetrieveUpdateDestroyAPIView):
    serializer_class = VendaSerializer
    permission_classes = [VendaPermission]

    def get_queryset(self):
        usuario = self.request.user

        vendas = Venda.objects.select_related(
            'loja',
            'usuario'
        ).prefetch_related(
            'itens',
            'itens__produto'
        )

        if usuario.tipo_usuario == 'ADMINISTRADOR':
            return vendas

        return vendas.filter(loja=usuario.loja)

    def put(self, request, *args, **kwargs):
        raise MethodNotAllowed('PUT')

    def patch(self, request, *args, **kwargs):
        raise MethodNotAllowed('PATCH')

    def delete(self, request, *args, **kwargs):
        raise MethodNotAllowed('DELETE')

class FechamentoDiarioView(APIView):
    permission_classes = [VendaPermission]

    def get(self, request):
        usuario = request.user

        if usuario.tipo_usuario == 'VENDEDOR':
            loja = usuario.loja

        else:
            loja_id = request.query_params.get('loja')

            if not loja_id:
                raise ValidationError({
                    'loja': 'O administrador deve informar a loja.'
                })

            try:
                loja = Loja.objects.get(pk=loja_id)

            except (Loja.DoesNotExist, ValueError):
                raise ValidationError({
                    'loja': 'Loja não encontrada.'
                })

        data_informada = request.query_params.get('data')

        if data_informada:
            try:
                data_fechamento = date.fromisoformat(
                    data_informada
                )

            except ValueError:
                raise ValidationError({
                    'data': 'Informe a data no formato AAAA-MM-DD.'
                })

        else:
            data_fechamento = timezone.localdate()

        vendas = Venda.objects.filter(
            loja=loja,
            data_hora__date=data_fechamento
        )

        resumo = vendas.aggregate(
            quantidade_vendas=Count('id'),
            faturamento_total=Sum('valor')
        )

        faturamento_total = (
            resumo['faturamento_total'] or Decimal('0.00')
        )

        pagamentos = vendas.values(
            'forma_pagamento'
        ).annotate(
            quantidade_vendas=Count('id'),
            faturamento=Sum('valor')
        ).order_by('forma_pagamento')

        faturamento_por_pagamento = [
            {
                'forma_pagamento': pagamento['forma_pagamento'],
                'quantidade_vendas': pagamento['quantidade_vendas'],
                'faturamento': f"{pagamento['faturamento'] or Decimal('0.00'):.2f}",
            }
            for pagamento in pagamentos
        ]

        itens_venda = ItemVenda.objects.filter(
            venda__in=vendas
        ).select_related('produto')

        resumo_produtos = defaultdict(lambda: {
            'produto_id': None,
            'produto_nome': '',
            'quantidade': 0,
            'faturamento': Decimal('0.00'),
        })

        for item in itens_venda:
            produto = resumo_produtos[item.produto_id]
            produto['produto_id'] = item.produto_id
            produto['produto_nome'] = item.produto.nome
            produto['quantidade'] += item.quantidade
            produto['faturamento'] += (
                item.preco_unitario * item.quantidade
            )

        total_unidades = sum(
            produto['quantidade']
            for produto in resumo_produtos.values()
        )

        produtos_resultado = [
            {
                'produto_id': produto['produto_id'],
                'produto_nome': produto['produto_nome'],
                'quantidade': produto['quantidade'],
                'faturamento': f"{produto['faturamento']:.2f}",
            }
            for produto in sorted(
                resumo_produtos.values(),
                key=lambda produto: produto['produto_nome']
            )
        ]

        vendas_antigas = vendas.filter(
            itens__isnull=True
        ).aggregate(
            faturamento=Sum('valor')
        )

        faturamento_sem_itens = (
            vendas_antigas['faturamento'] or Decimal('0.00')
        )

        return Response({
            'data': data_fechamento.isoformat(),
            'loja': loja.nome,
            'quantidade_vendas': resumo['quantidade_vendas'],
            'total_unidades_vendidas': total_unidades,
            'faturamento_total': f"{faturamento_total:.2f}",
            'faturamento_por_produto': produtos_resultado,
            'faturamento_por_forma_pagamento': faturamento_por_pagamento,
            'faturamento_vendas_sem_itens': (
                f"{faturamento_sem_itens:.2f}"
            ),
        })
    
class FechamentoPeriodoView(APIView):
    permission_classes = [VendaPermission]

    def get(self, request):
        usuario = request.user

        if usuario.tipo_usuario == 'VENDEDOR':
            loja = usuario.loja
        else:
            loja_id = request.query_params.get('loja')

            if not loja_id:
                raise ValidationError({
                    'loja': 'O administrador deve informar a loja.'
                })

            try:
                loja = Loja.objects.get(pk=loja_id)
            except (Loja.DoesNotExist, ValueError):
                raise ValidationError({
                    'loja': 'Loja não encontrada.'
                })

        data_inicio = request.query_params.get('data_inicio')
        data_fim = request.query_params.get('data_fim')

        if not data_inicio or not data_fim:
            raise ValidationError({
                'datas': 'Informe a data inicial e a data final.'
            })

        try:
            data_inicio = date.fromisoformat(data_inicio)
            data_fim = date.fromisoformat(data_fim)
        except ValueError:
            raise ValidationError({
                'datas': 'Informe as datas no formato AAAA-MM-DD.'
            })

        if data_inicio > data_fim:
            raise ValidationError({
                'datas': 'A data inicial não pode ser posterior à data final.'
            })

        vendas = Venda.objects.filter(
            loja=loja,
            data_hora__date__range=(data_inicio, data_fim)
        )

        resumo = vendas.aggregate(
            quantidade_vendas=Count('id'),
            faturamento_total=Sum('valor')
        )

        faturamento_total = (
            resumo['faturamento_total'] or Decimal('0.00')
        )

        pagamentos = vendas.values(
            'forma_pagamento'
        ).annotate(
            quantidade_vendas=Count('id'),
            faturamento=Sum('valor')
        ).order_by('forma_pagamento')

        faturamento_por_pagamento = [
            {
                'forma_pagamento': pagamento['forma_pagamento'],
                'quantidade_vendas': pagamento['quantidade_vendas'],
                'faturamento': f"{pagamento['faturamento'] or Decimal('0.00'):.2f}",
            }
            for pagamento in pagamentos
        ]

        itens_venda = ItemVenda.objects.filter(
            venda__in=vendas
        ).select_related('produto')

        resumo_produtos = defaultdict(lambda: {
            'produto_id': None,
            'produto_nome': '',
            'quantidade': 0,
            'faturamento': Decimal('0.00'),
        })

        for item in itens_venda:
            produto = resumo_produtos[item.produto_id]
            produto['produto_id'] = item.produto_id
            produto['produto_nome'] = item.produto.nome
            produto['quantidade'] += item.quantidade
            produto['faturamento'] += (
                item.preco_unitario * item.quantidade
            )

        total_unidades = sum(
            produto['quantidade']
            for produto in resumo_produtos.values()
        )

        produtos_resultado = [
            {
                'produto_id': produto['produto_id'],
                'produto_nome': produto['produto_nome'],
                'quantidade': produto['quantidade'],
                'faturamento': f"{produto['faturamento']:.2f}",
            }
            for produto in sorted(
                resumo_produtos.values(),
                key=lambda produto: produto['produto_nome']
            )
        ]

        vendas_antigas = vendas.filter(
            itens__isnull=True
        ).aggregate(
            faturamento=Sum('valor')
        )

        faturamento_sem_itens = (
            vendas_antigas['faturamento'] or Decimal('0.00')
        )

        return Response({
            'data_inicio': data_inicio.isoformat(),
            'data_fim': data_fim.isoformat(),
            'loja': loja.nome,
            'quantidade_vendas': resumo['quantidade_vendas'],
            'total_unidades_vendidas': total_unidades,
            'faturamento_total': f"{faturamento_total:.2f}",
            'faturamento_por_produto': produtos_resultado,
            'faturamento_por_forma_pagamento': faturamento_por_pagamento,
            'faturamento_vendas_sem_itens': (
                f"{faturamento_sem_itens:.2f}"
            ),
        })

class LimparVendasView(APIView):
    permission_classes = [VendaPermission]

    def post(self, request):
        if request.user.tipo_usuario != 'ADMINISTRADOR':
            raise PermissionDenied(
                'Somente administradores podem limpar as vendas.'
            )

        with transaction.atomic():
            quantidade_vendas = Venda.objects.count()
            quantidade_itens = ItemVenda.objects.count()

            Venda.objects.all().delete()

        return Response({
            'mensagem': 'Histórico de vendas limpo com sucesso.',
            'vendas_excluidas': quantidade_vendas,
            'itens_excluidos': quantidade_itens,
        })