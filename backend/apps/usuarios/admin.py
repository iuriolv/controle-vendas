from django.contrib import admin
from django.contrib.auth.admin import UserAdmin
from .models import Usuario

@admin.register(Usuario)
class UsuarioAdmin(UserAdmin):

    ordering = ('username',)

    list_display = (
        'username',
        'email',
        'tipo_usuario',
        'loja',
        'is_active',
        'is_staff',
    )

    list_filter = (
        'tipo_usuario',
        'loja',
        'is_active',
    )

    fieldsets = (
        (None, {
            'fields': ('username', 'password'),
        }),
        ('Informações pessoais', {
            'fields': ('first_name', 'last_name', 'email'),
        }),
        ('Permissões', {
            'fields': (
                'is_active',
                'is_staff',
                'is_superuser',
                'groups',
                'user_permissions',
            ),
        }),
        ('Datas importantes', {
            'fields': ('last_login', 'date_joined'),
        }),
        ('Controle de Vendas', {
            'fields': ('tipo_usuario', 'loja'),
        }),
    )

    add_fieldsets = (
        (None, {
            'classes': ('wide',),
            'fields': (
                'username',
                'password1',
                'password2',
                'tipo_usuario',
                'loja',
            ),
        }),
    )