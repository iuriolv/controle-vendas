from rest_framework.generics import ListCreateAPIView, RetrieveUpdateDestroyAPIView
from rest_framework.exceptions import ValidationError
from rest_framework.response import Response
from rest_framework import status
from .models import Venda
from .serializers import VendaSerializer
from .permissions import VendaPermission

class VendaListCreateView(ListCreateAPIView):

    serializer_class = VendaSerializer
    permission_classes = [VendaPermission]

    def get_queryset(self):
        usuario = self.request.user

        vendas = Venda.objects.select_related(
            'loja',
            'usuario'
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
            raise ValidationError(
                'Tipo de usuário inválido.'
            )

class VendaDetailView(RetrieveUpdateDestroyAPIView):

    serializer_class = VendaSerializer
    permission_classes = [VendaPermission]

    def get_queryset(self):
        usuario = self.request.user

        vendas = Venda.objects.select_related(
            'loja',
            'usuario'
        )

        if usuario.tipo_usuario == 'ADMINISTRADOR':
            return vendas

        return vendas.filter(loja=usuario.loja)

    def put(self, request, *args, **kwargs):
        venda = self.get_object()

        serializer = self.get_serializer(
            venda,
            data=request.data
        )

        serializer.is_valid(raise_exception=True)
        serializer.save()

        return Response(serializer.data)

    def patch(self, request, *args, **kwargs):
        venda = self.get_object()

        serializer = self.get_serializer(
            venda,
            data=request.data,
            partial=True
        )

        serializer.is_valid(raise_exception=True)
        serializer.save()

        return Response(serializer.data)

    def delete(self, request, *args, **kwargs):
        venda = self.get_object()
        venda.delete()

        return Response(
            status=status.HTTP_204_NO_CONTENT
        )