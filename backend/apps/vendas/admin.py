from django.contrib import admin
from .models import Venda

# Register your models here.
class VendaAdmin(admin.ModelAdmin):
    list_display = ('id', 'loja', 'usuario', 'valor', 'forma_pagamento', 'data_hora')
    list_filter = ('loja', 'forma_pagamento', 'data_hora')
    search_fields = ('loja__nome', 'usuario__username', 'valor', 'forma_pagamento')
    readonly_fields = (
        'data_hora', 'criada_em', 'atualizada_em')