from rest_framework.generics import (RetrieveAPIView, ListCreateAPIView, RetrieveUpdateDestroyAPIView)
from rest_framework.permissions import IsAuthenticated
from rest_framework.exceptions import PermissionDenied

from .models import Usuario
from .serializers import (
    UsuarioSerializer,
    UsuarioCadastroSerializer,
    UsuarioEdicaoSerializer,
)

class UsuarioPerfilView(RetrieveAPIView):
    serializer_class = UsuarioSerializer
    permission_classes = [IsAuthenticated]

    def get_object(self):
        return self.request.user

class UsuarioListCreateView(ListCreateAPIView):
    queryset = Usuario.objects.all().order_by('username')
    permission_classes = [IsAuthenticated]

    def get_serializer_class(self):
        if self.request.method == 'POST':
            return UsuarioCadastroSerializer

        return UsuarioSerializer

    def get_queryset(self):
        if self.request.user.tipo_usuario != 'ADMINISTRADOR':
            raise PermissionDenied(
                'Somente administradores podem gerenciar usuários.'
            )

        return Usuario.objects.all().order_by('username')

    def create(self, request, *args, **kwargs):
        if request.user.tipo_usuario != 'ADMINISTRADOR':
            raise PermissionDenied(
                'Somente administradores podem cadastrar usuários.'
            )

        return super().create(request, *args, **kwargs)

class UsuarioDetailView(RetrieveUpdateDestroyAPIView):
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        if self.request.user.tipo_usuario != 'ADMINISTRADOR':
            raise PermissionDenied(
                'Somente administradores podem editar usuários.'
            )

        return Usuario.objects.all()

    def get_serializer_class(self):
        if self.request.method in ['PUT', 'PATCH']:
            return UsuarioEdicaoSerializer

        return UsuarioSerializer