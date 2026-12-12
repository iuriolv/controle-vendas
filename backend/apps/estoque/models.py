from django.db import models
from django.conf import settings

# Create your models here.
class Produto(models.Model):
    nome = models.CharField(max_length=100)
    descricao = models.TextField(blank=True, null=True)
    preco_venda = models.DecimalField(
        max_digits=10,
        decimal_places=2,
    )
    ativo = models.BooleanField(default=True)

    class Meta:
        db_table = 'produtos'
        ordering = ['nome']
        verbose_name = 'Produto'
        verbose_name_plural = 'Produtos'

    def __str__(self):
        return self.nome

class Estoque(models.Model):
    loja = models.ForeignKey(
        'lojas.Loja',
        on_delete=models.PROTECT,
        related_name='estoques',
    )

    produto = models.ForeignKey(
        Produto,
        on_delete=models.PROTECT,
        related_name='estoques',
    )

    quantidade = models.PositiveIntegerField(default=0)

    class Meta:
        db_table = 'estoques'
        constraints = [
            models.UniqueConstraint(
                fields=['loja', 'produto'],
                name='estoque_unico_por_loja_produto',
            ),
        ]
        verbose_name = 'Estoque'
        verbose_name_plural = 'Estoques'

    def __str__(self):
        return f'{self.produto.nome} - {self.loja.nome}: {self.quantidade}'

class MovimentacaoEstoque(models.Model):

    class TipoMovimentacao(models.TextChoices):
        ENTRADA = 'ENTRADA', 'Entrada'
        SAIDA = 'SAIDA', 'Saída'
        AJUSTE_ENTRADA = 'AJUSTE_ENTRADA', 'Ajuste de entrada'
        AJUSTE_SAIDA = 'AJUSTE_SAIDA', 'Ajuste de saída'

    estoque = models.ForeignKey(
        Estoque,
        on_delete=models.PROTECT,
        related_name='movimentacoes',
    )

    usuario = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name='movimentacoes_estoque',
    )

    tipo = models.CharField(
        max_length=20,
        choices=TipoMovimentacao.choices,
    )

    quantidade = models.PositiveIntegerField()
    data_hora = models.DateTimeField(auto_now_add=True)
    observacao = models.TextField(blank=True, null=True)

    class Meta:
        db_table = 'movimentacoes_estoque'
        ordering = ['-data_hora']
        indexes = [
            models.Index(fields=['estoque', 'data_hora']),
            models.Index(fields=['tipo']),
        ]
        verbose_name = 'Movimentação de estoque'
        verbose_name_plural = 'Movimentações de estoque'