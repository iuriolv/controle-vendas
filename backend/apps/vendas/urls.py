from django.urls import path
from .views import VendaListCreateView, VendaDetailView, FechamentoDiarioView, FechamentoPeriodoView

urlpatterns = [
    path('', VendaListCreateView.as_view(), name='vendas-list-create'),
    path('fechamento/', FechamentoDiarioView.as_view(), name='fechamento-diario'),
    path('fechamento-periodo/', FechamentoPeriodoView.as_view(), name='fechamento-periodo'),
    path('<int:pk>/', VendaDetailView.as_view(), name='vendas-detail'),
]