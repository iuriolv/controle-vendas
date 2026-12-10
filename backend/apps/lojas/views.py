from django.db.models import ProtectedError
from rest_framework.generics import ListCreateAPIView, DestroyAPIView
from rest_framework.permissions import IsAuthenticated
from rest_framework.exceptions import PermissionDenied, ValidationError
from .models import Loja
from .serializers import LojaSerializer

class LojaListView(ListCreateAPIView):
    queryset = Loja.objects.all()
    serializer_class = LojaSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        usuario = self.request.user

        if usuario.tipo_usuario == 'ADMINISTRADOR':
            return Loja.objects.all()

        return Loja.objects.none()

    def create(self, request, *args, **kwargs):
        if request.user.tipo_usuario != 'ADMINISTRADOR':
            raise PermissionDenied(
                'Somente administradores podem cadastrar lojas.'
            )

        return super().create(request, *args, **kwargs)

class LojaDetailView(DestroyAPIView):
    queryset = Loja.objects.all()
    serializer_class = LojaSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        usuario = self.request.user

        if usuario.tipo_usuario == 'ADMINISTRADOR':
            return Loja.objects.all()

        return Loja.objects.none()

    def perform_destroy(self, instance):
        if instance.usuarios.exists():
            raise ValidationError(
                'Não é possível excluir esta loja, '
                'pois existem usuários vinculados a ela.'
            )

        if instance.vendas.exists():
            raise ValidationError(
                'Não é possível excluir esta loja, '
                'pois existem vendas vinculadas a ela.'
            )

        try:
            instance.delete()
        except ProtectedError:
            raise ValidationError(
                'Não é possível excluir esta loja porque '
                'existem registros vinculados a ela.'
            )