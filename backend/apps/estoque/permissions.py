from rest_framework.permissions import BasePermission

class EstoquePermission(BasePermission):

    def has_permission(self, request, view):
        usuario = request.user

        if not usuario or not usuario.is_authenticated:
            return False

        if usuario.tipo_usuario == 'ADMINISTRADOR':
            return True

        if usuario.tipo_usuario == 'VENDEDOR':
            return usuario.loja is not None

        return False