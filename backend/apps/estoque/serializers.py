from rest_framework import serializers
from .models import Produto, Estoque, MovimentacaoEstoque

class ProdutoSerializer(serializers.ModelSerializer):

    class Meta:
        model = Produto
        fields = [
            'id',
            'nome',
            'descricao',
            'preco_venda',
            'ativo',
        ]
        read_only_fields = ['id']


class EstoqueSerializer(serializers.ModelSerializer):

    produto_nome = serializers.CharField(
        source='produto.nome',
        read_only=True,
    )

    loja_nome = serializers.CharField(
        source='loja.nome',
        read_only=True,
    )

    class Meta:
        model = Estoque
        fields = [
            'id',
            'loja',
            'loja_nome',
            'produto',
            'produto_nome',
            'quantidade',
        ]
        read_only_fields = ['id']


class MovimentacaoEstoqueSerializer(serializers.ModelSerializer):

    produto_nome = serializers.CharField(
        source='estoque.produto.nome',
        read_only=True,
    )

    loja_nome = serializers.CharField(
        source='estoque.loja.nome',
        read_only=True,
    )

    usuario = serializers.StringRelatedField(read_only=True)

    class Meta:
        model = MovimentacaoEstoque
        fields = [
            'id',
            'estoque',
            'produto_nome',
            'loja_nome',
            'usuario',
            'tipo',
            'quantidade',
            'data_hora',
            'observacao',
        ]
        read_only_fields = [
            'id',
            'usuario',
            'data_hora',
        ]