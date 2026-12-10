from rest_framework import serializers
from apps.lojas.models import Loja
from .models import Venda

class VendaSerializer(serializers.ModelSerializer):

    loja = serializers.PrimaryKeyRelatedField(
        queryset=Loja.objects.all(),
        required=False
    )

    usuario = serializers.StringRelatedField(read_only=True)

    class Meta:
        model = Venda

        fields = [
            'id',
            'loja',
            'usuario',
            'valor',
            'forma_pagamento',
            'data_hora',
            'observacao',
        ]

        read_only_fields = [
            'id',
            'usuario',
            'data_hora',
            'criada_em',
            'atualizada_em',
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

            loja = attrs.get(
                'loja',
                self.instance.loja if self.instance else None
            )

            if not loja:
                raise serializers.ValidationError({
                    'loja': 'O administrador deve informar a loja da venda.'
                })

        return attrs