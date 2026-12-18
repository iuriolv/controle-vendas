"""
URL configuration for config project.

The `urlpatterns` list routes URLs to views. For more information please see:
    https://docs.djangoproject.com/en/6.1/topics/http/urls/
Examples:
Function views
    1. Add an import:  from my_app import views
    2. Add a URL to urlpatterns:  path('', views.home, name='home')
Class-based views
    1. Add an import:  from other_app.views import Home
    2. Add a URL to urlpatterns:  path('', Home.as_view(), name='home')
Including another URLconf
    1. Import the include() function: from django.urls import include, path
    2. Add a URL to urlpatterns:  path('blog/', include('blog.urls'))
"""
import logging
import time
from django.contrib import admin
from django.urls import include, path
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView

logger = logging.getLogger(__name__)


class TokenObtainPairTimedView(TokenObtainPairView):

    def post(self, request, *args, **kwargs):
        inicio = time.perf_counter()

        response = super().post(request, *args, **kwargs)

        duracao = time.perf_counter() - inicio

        logger.warning(
            'TEMPO INTERNO AUTENTICACAO: %.3f segundos',
            duracao,
        )

        return response

urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/token/', TokenObtainPairTimedView.as_view(), name='token_obtain_pair'),
    path('api/token/refresh/', TokenRefreshView.as_view(), name='token_refresh'),
    path('api/vendas/', include('apps.vendas.urls')),
    path('api/usuarios/', include('apps.usuarios.urls')),
    path('api/lojas/', include('apps.lojas.urls')),
    path('api/estoque/', include('apps.estoque.urls')),
]