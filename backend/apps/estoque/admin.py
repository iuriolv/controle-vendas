from django.contrib import admin
from .models import Produto, Estoque, MovimentacaoEstoque

# Register your models here.
@admin.register(Produto)
class ProdutoAdmin(admin.ModelAdmin):
    list_display = ('id', 'nome', 'preco_venda', 'ativo')
    list_filter = ('ativo',)
    search_fields = ('nome',)

@admin.register(Estoque)
class EstoqueAdmin(admin.ModelAdmin):
    list_display = ('id', 'loja', 'produto', 'quantidade')
    list_filter = ('loja', 'produto')


@admin.register(MovimentacaoEstoque)
class MovimentacaoEstoqueAdmin(admin.ModelAdmin):
    list_display = ('id', 'estoque', 'tipo', 'quantidade', 'usuario', 'data_hora')
    list_filter = ('tipo', 'data_hora')