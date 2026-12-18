from django.db import transaction
from rest_framework.generics import ListCreateAPIView, ListAPIView
from rest_framework.views import APIView
from rest_framework.exceptions import ValidationError, PermissionDenied
from rest_framework.response import Response
from apps.lojas.models import Loja
from .models import Produto, Estoque, MovimentacaoEstoque
from .serializers import ProdutoSerializer, EstoqueSerializer, MovimentacaoEstoqueSerializer
from .permissions import EstoquePermission

class ProdutoListCreateView(ListCreateAPIView):
    queryset = Produto.objects.all()
    serializer_class = ProdutoSerializer
    permission_classes = [EstoquePermission]

    def get_queryset(self):
        return Produto.objects.filter(ativo=True)

    def perform_create(self, serializer):
        if self.request.user.tipo_usuario != 'ADMINISTRADOR':
            raise PermissionDenied(
                'Somente administradores podem cadastrar produtos.'
            )

        serializer.save()

class EstoqueListView(ListAPIView):
    serializer_class = EstoqueSerializer
    permission_classes = [EstoquePermission]

    def get_queryset(self):
        usuario = self.request.user

        estoques = Estoque.objects.select_related(
            'loja',
            'produto',
        ).filter(produto__ativo=True)

        if usuario.tipo_usuario == 'ADMINISTRADOR':
            loja_id = self.request.query_params.get('loja')

            if loja_id:
                estoques = estoques.filter(loja_id=loja_id)

            return estoques

        return estoques.filter(loja=usuario.loja)

class MovimentacaoEstoqueListView(ListAPIView):
    serializer_class = MovimentacaoEstoqueSerializer
    permission_classes = [EstoquePermission]

    def get_queryset(self):
        usuario = self.request.user

        movimentacoes = MovimentacaoEstoque.objects.select_related(
            'estoque',
            'estoque__produto',
            'estoque__loja',
            'usuario',
        )

        if usuario.tipo_usuario == 'ADMINISTRADOR':
            return movimentacoes

        return movimentacoes.filter(estoque__loja=usuario.loja)

class EntradaEstoqueView(ListCreateAPIView):
    serializer_class = MovimentacaoEstoqueSerializer
    permission_classes = [EstoquePermission]

    def get_queryset(self):
        usuario = self.request.user

        movimentacoes = MovimentacaoEstoque.objects.select_related(
            'estoque',
            'estoque__produto',
            'estoque__loja',
            'usuario',
        )

        if usuario.tipo_usuario == 'ADMINISTRADOR':
            return movimentacoes.filter(
                tipo=MovimentacaoEstoque.TipoMovimentacao.ENTRADA
            )

        return movimentacoes.none()

    def create(self, request, *args, **kwargs):
        usuario = request.user

        if usuario.tipo_usuario != 'ADMINISTRADOR':
            raise PermissionDenied(
                'Somente administradores podem registrar entradas.'
            )

        loja_id = request.data.get('loja')
        produto_id = request.data.get('produto')
        quantidade = request.data.get('quantidade')
        observacao = request.data.get('observacao', '')

        try:
            quantidade = int(quantidade)
        except (TypeError, ValueError):
            raise ValidationError({
                'quantidade': 'Informe uma quantidade inteira válida.'
            })

        if quantidade <= 0:
            raise ValidationError({
                'quantidade': 'A quantidade deve ser maior que zero.'
            })

        try:
            loja = Loja.objects.get(pk=loja_id)
        except (Loja.DoesNotExist, ValueError, TypeError):
            raise ValidationError({
                'loja': 'Loja não encontrada.'
            })

        try:
            produto = Produto.objects.get(
                pk=produto_id,
                ativo=True,
            )
        except (Produto.DoesNotExist, ValueError, TypeError):
            raise ValidationError({
                'produto': 'Produto não encontrado ou inativo.'
            })

        with transaction.atomic():
            estoque, _ = Estoque.objects.get_or_create(
                loja=loja,
                produto=produto,
                defaults={'quantidade': 0},
            )

            estoque = Estoque.objects.select_for_update().get(
                pk=estoque.pk
            )

            estoque.quantidade += quantidade
            estoque.save(update_fields=['quantidade'])

            movimentacao = MovimentacaoEstoque.objects.create(
                estoque=estoque,
                usuario=usuario,
                tipo=MovimentacaoEstoque.TipoMovimentacao.ENTRADA,
                quantidade=quantidade,
                observacao=observacao,
            )

        serializer = self.get_serializer(movimentacao)

        return Response(
            serializer.data,
            status=201,
        )

class LimparEstoqueView(APIView):
    permission_classes = [EstoquePermission]

    def post(self, request):
        usuario = request.user

        if usuario.tipo_usuario != 'ADMINISTRADOR':
            raise PermissionDenied(
                'Somente administradores podem limpar o estoque.'
            )

        loja_id = request.data.get('loja')
        todas = request.data.get('todas', False)

        if not isinstance(todas, bool):
            raise ValidationError({
                'todas': 'Informe um valor booleano válido.'
            })

        if todas and loja_id is not None:
            raise ValidationError(
                'Informe uma loja específica ou selecione todas as lojas.'
            )

        if not todas and loja_id is None:
            raise ValidationError({
                'loja': 'Informe a loja ou selecione todas as lojas.'
            })

        filtro = Estoque.objects.filter(quantidade__gt=0)

        if not todas:
            try:
                loja = Loja.objects.get(pk=loja_id)
            except (Loja.DoesNotExist, ValueError, TypeError):
                raise ValidationError({
                    'loja': 'Loja não encontrada.'
                })

            filtro = filtro.filter(loja=loja)

        produtos_ajustados = 0
        quantidade_total = 0

        with transaction.atomic():
            estoques = list(
                filtro.select_for_update().select_related(
                    'produto',
                    'loja',
                )
            )

            for estoque in estoques:
                quantidade_anterior = estoque.quantidade

                MovimentacaoEstoque.objects.create(
                    estoque=estoque,
                    usuario=usuario,
                    tipo=(
                        MovimentacaoEstoque.TipoMovimentacao.AJUSTE_SAIDA
                    ),
                    quantidade=quantidade_anterior,
                    observacao=(
                        'Limpeza de estoque realizada pelo administrador.'
                    ),
                )

                estoque.quantidade = 0
                estoque.save(update_fields=['quantidade'])

                produtos_ajustados += 1
                quantidade_total += quantidade_anterior

        return Response({
            'mensagem': 'Limpeza de estoque realizada com sucesso.',
            'produtos_ajustados': produtos_ajustados,
            'quantidade_total': quantidade_total,
        })

class InativarProdutoView(APIView):
    permission_classes = [EstoquePermission]

    def post(self, request, pk):
        if request.user.tipo_usuario != 'ADMINISTRADOR':
            raise PermissionDenied(
                'Somente administradores podem inativar produtos.'
            )

        with transaction.atomic():
            try:
                produto = Produto.objects.select_for_update().get(
                    pk=pk,
                    ativo=True,
                )
            except Produto.DoesNotExist:
                raise ValidationError({
                    'produto': 'Produto nao encontrado ou ja inativo.'
                })

            produto.ativo = False
            produto.save(update_fields=['ativo'])

        return Response({
            'mensagem': 'Produto inativado com sucesso.',
            'produto': produto.nome,
        })