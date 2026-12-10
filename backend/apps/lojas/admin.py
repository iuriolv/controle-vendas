from django.contrib import admin
from .models import Loja

# Register your models here.
@admin.register(Loja)
class LojaAdmin(admin.ModelAdmin):
    list_display = ('nome', 'codigo')
    search_fields = ('nome', 'codigo')
    ordering = ('nome',)