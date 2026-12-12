from decimal import Decimal
from django.db import transaction
from rest_framework import serializers
from apps.lojas.models import Loja
from apps.estoque.models import Produto, Estoque, MovimentacaoEstoque
from .models import Venda, ItemVenda

class ItemVendaSerializer(serializers.ModelSerializer):
    produto = serializers.PrimaryKeyRelatedField(
        queryset=Produto.objects.filter(ativo=True)
    )

    produto_nome = serializers.CharField(
        source='produto.nome',
        read_only=True
    )

    subtotal = serializers.ReadOnlyField()

    class Meta:
        model = ItemVenda
        fields = [
            'id',
            'produto',
            'produto_nome',
            'quantidade',
            'preco_unitario',
            'subtotal',
        ]
        read_only_fields = [
            'id',
            'preco_unitario',
            'subtotal',
        ]

    def validate_quantidade(self, value):
        if value <= 0:
            raise serializers.ValidationError(
                'A quantidade deve ser maior que zero.'
            )
        return value

class VendaSerializer(serializers.ModelSerializer):

    loja = serializers.PrimaryKeyRelatedField(
        queryset=Loja.objects.all(),
        required=False
    )

    usuario = serializers.StringRelatedField(read_only=True)
    itens = ItemVendaSerializer(many=True)
    valor = serializers.DecimalField(
        max_digits=10,
        decimal_places=2,
        read_only=True
    )

    class Meta:
        model = Venda
        fields = [
            'id',
            'loja',
            'usuario',
            'itens',
            'valor',
            'forma_pagamento',
            'data_hora',
            'observacao',
        ]

        read_only_fields = [
            'id',
            'usuario',
            'valor',
            'data_hora',
        ]

    def validate(self, attrs):
        request = self.context.get('request')
        usuario = request.user

        if usuario.tipo_usuario == 'VENDEDOR':
            loja_enviada = attrs.get('loja')

            if loja_enviada and loja_enviada.id != usuario.loja_id:
                raise serializers.ValidationError({
                    'loja': 'Você só pode registrar vendas para sua própria loja.'
                })

        elif usuario.tipo_usuario == 'ADMINISTRADOR':
            loja = attrs.get('loja')

            if not loja:
                raise serializers.ValidationError({
                    'loja': 'O administrador deve informar a loja da venda.'
                })

        produtos = [item['produto'].id for item in attrs['itens']]

        if len(produtos) != len(set(produtos)):
            raise serializers.ValidationError({
                'itens': 'Não repita o mesmo produto. Informe a quantidade total em um único item.'
            })

        return attrs

    def create(self, validated_data):
        itens = validated_data.pop('itens')
        usuario = validated_data['usuario']
        loja = validated_data['loja']

        with transaction.atomic():

            produto_ids = sorted(
                item['produto'].id for item in itens
            )

            estoques = list(
                Estoque.objects.select_for_update()
                .filter(
                    loja=loja,
                    produto_id__in=produto_ids
                )
                .order_by('id')
            )

            estoques_por_produto = {
                estoque.produto_id: estoque
                for estoque in estoques
            }

            if len(estoques_por_produto) != len(produto_ids):
                raise serializers.ValidationError({
                    'itens': 'Não existe registro de estoque para um ou mais produtos nesta loja.'
                })

            valor_total = Decimal('0.00')

            for item in itens:
                produto = item['produto']
                quantidade = item['quantidade']

                estoque = estoques_por_produto[produto.id]

                if estoque.quantidade < quantidade:
                    raise serializers.ValidationError({
                        'estoque': (
                            f'Estoque insuficiente para {produto.nome}. '
                            f'Disponível: {estoque.quantidade}; '
                            f'solicitado: {quantidade}.'
                        )
                    })

                valor_total += produto.preco_venda * quantidade

            venda = Venda.objects.create(
                **validated_data,
                valor=valor_total
            )

            for item in itens:
                produto = item['produto']
                quantidade = item['quantidade']

                estoque = estoques_por_produto[produto.id]

                ItemVenda.objects.create(
                    venda=venda,
                    produto=produto,
                    quantidade=quantidade,
                    preco_unitario=produto.preco_venda
                )

                estoque.quantidade -= quantidade
                estoque.save(update_fields=['quantidade'])

                MovimentacaoEstoque.objects.create(
                    estoque=estoque,
                    usuario=usuario,
                    tipo=MovimentacaoEstoque.TipoMovimentacao.SAIDA,
                    quantidade=quantidade,
                    observacao=f'Saída referente à venda #{venda.id}'
                )

            return venda