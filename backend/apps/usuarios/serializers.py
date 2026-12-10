from rest_framework import serializers
from .models import Usuario
from apps.lojas.models import Loja


class UsuarioSerializer(serializers.ModelSerializer):

    loja = serializers.SerializerMethodField()

    class Meta:
        model = Usuario
        fields = [
            'id',
            'username',
            'tipo_usuario',
            'loja',
        ]

    def get_loja(self, obj):
        if obj.loja:
            return {
                'id': obj.loja.id,
                'nome': obj.loja.nome,
            }

        return None

class UsuarioCadastroSerializer(serializers.ModelSerializer):

    senha = serializers.CharField(
        write_only=True,
        min_length=8,
    )

    class Meta:
        model = Usuario
        fields = [
            'id',
            'username',
            'senha',
            'tipo_usuario',
            'loja',
        ]

    def validate(self, attrs):
        tipo_usuario = attrs.get('tipo_usuario')
        loja = attrs.get('loja')

        if tipo_usuario == 'ADMINISTRADOR' and loja:
            raise serializers.ValidationError({
                'loja': 'Administradores não devem possuir loja vinculada.'
            })

        if tipo_usuario == 'VENDEDOR' and not loja:
            raise serializers.ValidationError({
                'loja': 'Vendedores precisam estar vinculados a uma loja.'
            })

        return attrs

    def create(self, validated_data):
        senha = validated_data.pop('senha')

        usuario = Usuario(**validated_data)
        usuario.set_password(senha)
        usuario.save()

        return usuario

class UsuarioEdicaoSerializer(serializers.ModelSerializer):

    senha = serializers.CharField(
        write_only=True,
        required=False,
        min_length=8,
        allow_blank=False,
    )

    class Meta:
        model = Usuario
        fields = [
            'id',
            'username',
            'senha',
            'tipo_usuario',
            'loja',
        ]

    def validate(self, attrs):
        tipo_usuario = attrs.get(
            'tipo_usuario',
            self.instance.tipo_usuario,
        )

        loja = attrs.get(
            'loja',
            self.instance.loja,
        )

        if tipo_usuario == 'ADMINISTRADOR' and loja:
            raise serializers.ValidationError({
                'loja': 'Administradores não devem possuir loja vinculada.'
            })

        if tipo_usuario == 'VENDEDOR' and not loja:
            raise serializers.ValidationError({
                'loja': 'Vendedores precisam estar vinculados a uma loja.'
            })

        return attrs

    def update(self, instance, validated_data):
        senha = validated_data.pop('senha', None)

        for atributo, valor in validated_data.items():
            setattr(instance, atributo, valor)

        if senha:
            instance.set_password(senha)

        instance.save()

        return instance