from django.urls import path
from .views import LojaListView, LojaDetailView

urlpatterns = [
    path('', LojaListView.as_view(), name='lojas-list'),
    path('<int:pk>/', LojaDetailView.as_view(), name='lojas-detail'),
]