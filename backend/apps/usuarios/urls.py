from django.urls import path
from .views import (UsuarioPerfilView, UsuarioListCreateView, UsuarioDetailView)

urlpatterns = [
    path('me/', UsuarioPerfilView.as_view(), name='usuario-perfil'),
    path('', UsuarioListCreateView.as_view(), name='usuarios-list'),
    path('<int:pk>/', UsuarioDetailView.as_view(), name='usuario-detail'),
]