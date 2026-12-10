from rest_framework import serializers
from .models import Loja


class LojaSerializer(serializers.ModelSerializer):

    class Meta:
        model = Loja
        fields = [
            'id',
            'nome',
            'codigo',
        ]