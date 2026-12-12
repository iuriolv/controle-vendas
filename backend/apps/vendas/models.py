from django.db import models
from django.conf import settings
from apps.estoque.models import Produto

# Create your models here.
class Venda(models.Model):

    class FormaPagamento(models.TextChoices):
        DINHEIRO = 'DINHEIRO', 'Dinheiro'
        CARTAO_CREDITO = 'CARTAO_CREDITO', 'Cartão de Crédito'
        CARTAO_DEBITO = 'CARTAO_DEBITO', 'Cartão de Débito'
        PIX = 'PIX', 'Pix'
        OUTROS = 'OUTROS', 'Outros'

    loja = models.ForeignKey(
        'lojas.Loja',
        on_delete=models.PROTECT,
        related_name='vendas',
    )

    usuario = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name='vendas',
    )

    valor = models.DecimalField(
        max_digits=10,
        decimal_places=2,
    )

    forma_pagamento = models.CharField(
        max_length=20,
        choices=FormaPagamento.choices,
    )

    data_hora = models.DateTimeField(
        auto_now_add=True,
    )

    observacao = models.TextField(
        blank=True,
        null=True,
    )

    class Meta:
        db_table = 'vendas'
        ordering = ['-data_hora']
        indexes = [
            models.Index(fields=['loja', 'data_hora']),
            models.Index(fields=['forma_pagamento']),
        ]
        verbose_name = 'Venda'
        verbose_name_plural = 'Vendas'

    def __str__(self):
        return f'{self.loja.nome} - R$ {self.valor} - {self.forma_pagamento}'

class ItemVenda(models.Model):

    venda = models.ForeignKey(
        Venda,
        on_delete=models.CASCADE,
        related_name='itens',
    )

    produto = models.ForeignKey(
        Produto,
        on_delete=models.PROTECT,
        related_name='itens_venda',
    )

    quantidade = models.PositiveIntegerField()

    preco_unitario = models.DecimalField(
        max_digits=10,
        decimal_places=2,
    )

    class Meta:
        db_table = 'itens_venda'
        ordering = ['id']
        verbose_name = 'Item da venda'
        verbose_name_plural = 'Itens da venda'

    @property
    def subtotal(self):
        return self.quantidade * self.preco_unitario

    def __str__(self):
        return f'{self.produto.nome} - {self.quantidade} unidade(s)'