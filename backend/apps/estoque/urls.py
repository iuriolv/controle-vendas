from django.urls import path
from .views import InativarProdutoView, ProdutoListCreateView, EstoqueListView, MovimentacaoEstoqueListView, EntradaEstoqueView, LimparEstoqueView

urlpatterns = [
    path('produtos/', ProdutoListCreateView.as_view(), name='produtos-list'),
    path('produtos/<int:pk>/inativar/', InativarProdutoView.as_view(), name='produto-inativar'),
    path('', EstoqueListView.as_view(), name='estoque-list'),
    path('movimentacoes/', MovimentacaoEstoqueListView.as_view(), name='movimentacoes-estoque-list'),
    path('entradas/', EntradaEstoqueView.as_view(), name='estoque-entrada'),
    path('limpar/', LimparEstoqueView.as_view(), name='estoque-limpar'),
]