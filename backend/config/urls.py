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
        import time
        from django.contrib.auth import get_user_model
        from django.contrib.auth.hashers import check_password

        Usuario = get_user_model()
        inicio_total = time.perf_counter()

        inicio_busca = time.perf_counter()

        usuario = Usuario.objects.filter(
            username=request.data.get('username')
        ).first()

        tempo_busca = time.perf_counter() - inicio_busca

        inicio_senha = time.perf_counter()

        if usuario:
            check_password(
                request.data.get('password', ''),
                usuario.password,
            )

        tempo_senha = time.perf_counter() - inicio_senha
        response = super().post(request, *args, **kwargs)
        tempo_total = time.perf_counter() - inicio_total
        logger.warning(
            'DIAGNOSTICO LOGIN | '
            'BUSCA: %.3fs | '
            'HASH: %.3fs | '
            'TOTAL: %.3fs',
            tempo_busca,
            tempo_senha,
            tempo_total,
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