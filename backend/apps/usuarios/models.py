from django.db import models
from django.contrib.auth.models import AbstractUser
from django.core.exceptions import ValidationError

# Create your models here.
class Usuario(AbstractUser):

    class TipoUsuario(models.TextChoices):
        ADMINISTRADOR = 'ADMINISTRADOR', 'Administrador'
        VENDEDOR = 'VENDEDOR', 'Vendedor'

    tipo_usuario = models.CharField(
        max_length=20,
        choices=TipoUsuario.choices,
        default=TipoUsuario.VENDEDOR
    )

    loja = models.ForeignKey(
        'lojas.Loja',
        on_delete=models.PROTECT,
        null=True,
        blank=True,
        related_name='usuarios'
    )

    class Meta:
        verbose_name = 'Usuário'
        verbose_name_plural = 'Usuários'

    def clean(self):
        super().clean()

        if self.tipo_usuario == self.TipoUsuario.ADMINISTRADOR and self.loja:
            raise ValidationError('Um usuário administrador não pode estar associado a uma loja.')

        if self.tipo_usuario == self.TipoUsuario.VENDEDOR and not self.loja:
            raise ValidationError('Um usuário vendedor deve estar associado a uma loja.')

    def __str__(self):
        return self.username