from django.urls import path
from .views import VendaListCreateView, VendaDetailView

urlpatterns = [
    path('', VendaListCreateView.as_view(), name='vendas-list-create'),
    path('<int:pk>/', VendaDetailView.as_view(), name='vendas-detail'),
]