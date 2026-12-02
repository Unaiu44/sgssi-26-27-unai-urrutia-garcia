# Laboratorio: DevSecOps

## Requisitos previos

- Máquina GNU/Linux: portátil, máquina virtual, o PC laboratorio (Entrar con credencial LDAP, solo usar usuario `lsi` si es necesario, mediante el comando `su - lsi`).
- Editor de código. En Visual Studio Code, pulsando ctrl+mayus+v renderiza este archivo de manera amigable (Sobre todo para imágenes).
- Repositorio GitHub de asignatura: puedes subir los programas desarrollados en el laboratorio.

## DevSecOps

DevSecOps (Development, Security, Operations) integra la seguridad en el desarrollo y la operación del software. En este laboratorio construiremos una aplicación pequeña, ejecutaremos pruebas y análisis de seguridad y automatizaremos estas comprobaciones en GitHub Actions.

Usaremos herramientas sobre código y dependencias propios. No incluyas contraseñas, tokens ni otros secretos en el repositorio. Si un análisis encuentra un problema, revisa el resultado y corrige la causa antes de volver a ejecutar los controles.

## Preparar el proyecto

Crea un repositorio en GitHub llamado devsecops-demo y clonalo. Comprueba que tienes Python 3 y Docker:

```bash
python3 --version
docker --version
```

Crea un entorno virtual para que las dependencias del laboratorio no se mezclen con las del sistema:

```bash
python3 -m venv .venv
source .venv/bin/activate
```

Asegurate de que aparece `(.venv)` en la terminal, antes del prompt:

```bash
[bgpegarm@U113356 DevSecOpsDemo]$ source .venv/bin/activate
(.venv) [bgpegarm@U113356 DevSecOpsDemo]$
```

## Crear y probar una aplicación

Crea el archivo `app.py`:

```python
from flask import Flask

app = Flask(__name__)


@app.get("/")
def index():
    return {"message": "Aplicación de demostración DevSecOps"}
```

Crea el archivo `requirements.txt` con la dependencia de la aplicación:

```text
Flask>=3,<4
```

Instala la dependencia y ejecuta la aplicación localmente:

```bash
python -m pip install -r requirements.txt
flask --app app run
```

Visita <http://127.0.0.1:5000/> y comprueba la respuesta. Detén el servidor con `Ctrl+C`.

Crea `tests/test_app.py`:

```python
from app import app


def test_index():
    response = app.test_client().get("/")

    assert response.status_code == 200
    assert response.json == {
        "message": "Aplicación de demostración DevSecOps"
    }
```

Instala las herramientas de desarrollo y ejecuta la prueba:

```bash
python -m pip install pytest bandit pip-audit
python -m pytest
```

> ¿Qué comprueba la prueba y qué información ofrece si falla?

El test comprueba que el endpoint funciona y devuelve exactamente lo esperado; si falla, pytest te dice que línea del assert no se cumplió y qué valor obtuvo en vez del esperado.

> ¿Por qué instalamos las dependencias en un entorno virtual?

Usamos un entorno virtual para que las versiones de Flask, pytest, etc. de este proyecto no choquen con las de otros proyectos o con las del sistema.

> ¿Qué diferencia hay entre las dependencias de la aplicación y las herramientas de desarrollo?

Las dependencias de aplicación (requirements.txt, aquí Flask) son las que el programa necesita para funcionar en producción; als herramientas de desarrollo (opytest, bandit, pip-audit) solo se usan durante el desarrollo (pytest, bandit, pip.audit) solo se usan durante el desarrollo/pruebas y no se despliegan con la app.
bandit app.py
```

`pip-audit` comprueba si las dependencias declaradas tienen vulnerabilidades conocidas:

```bash
pip-audit -r requirements.txt
```

Si una herramienta informa de hallazgos, lee el detalle, identifica el archivo o paquete afectado y aplica una corrección. Vuelve a ejecutar las pruebas y los análisis para verificar el resultado.

> ¿Qué tipo de problemas puede encontrar Bandit? ¿Qué problemas no puede descartar?

Bandit encuentra patrones de código inseguros conocidos (inyecciones, uso de funciones peligrosas, criptografía débil...), pero no puede garantizar que el diseño general de la app sea seguro, ni detectar fallos de lógica de negocio.

> ¿Por qué una prueba correcta no demuestra por sí sola que la aplicación sea segura?

Un test que pasa solo confirma que ese comportamiento concreto funciona como se espera; no prueba que no haya otras vulnerabiilidades no cubiertas por ese test.

> ¿Qué información necesitas para decidir cómo responder a una vulnerabilidad de una dependencia?

Para decidir cómo responder a una vulnerabilidad de una dependencia necesitas saber: la severidad (CVSS), si tu código usa realmente la parte afectada, si hay una versión corregida disponible, y el impacto de actualizar (compatibilidad con el resto del proyecto).

## Construir y ejecutar un contenedor

Crea un archivo `Dockerfile` en el directorio del proyecto:

```dockerfile
FROM python:3.12-slim

WORKDIR /app

COPY requirements.txt .
RUN python -m pip install --no-cache-dir -r requirements.txt

COPY app.py .

USER 10001
EXPOSE 5000
CMD ["flask", "--app", "app", "run", "--host=0.0.0.0", "--port=5000"]
```

Construye la imagen:

```bash
docker build -t devsecops-demo .
```

Ejecuta el contenedor y publica el servicio solo en la interfaz local de la máquina:

```bash
docker run --rm -p 127.0.0.1:5000:5000 devsecops-demo
```

Visita <http://127.0.0.1:5000/> y detén el contenedor con `Ctrl+C`.

> ¿Qué instrucciones del Dockerfile instalan la dependencia y copian el código?

COPY requirements.txt + RUN pip instal... instalan la dependencia; COPY app.py copia el código de la aplicación.

> ¿Qué usuario ejecuta la aplicación dentro del contenedor?

La aplicación se ejecuta como el usuario 10001 (no root), gracias a USER 10001, reduciendo el impacto si alguien consigue ejecutar código dentro del contenedor.

> ¿Por qué el puerto se publica en `127.0.0.1` y no en todas las interfaces de red?

Se publica en 127.0.0.1 y no en 0.0.0.0 para que el servicio no sea accesible desde fuera de tu máquina ( otros equipos de la red no podrían conectarse), limitando la superficie de ataque mientras pruebas localmente.

> ¿Qué riesgos introduce incluir credenciales o archivos innecesarios en la imagen?

Incluir credenciales o archivos inecesarios en la imagen es peligroso porque cualquiera con acceso a la imagen (si se publica en un registro, o incluso solo con docker history / docker inspect) podría extraerlos, aunque luego los borres de capas posteriores.

Como comprobación adicional, puedes analizar la imagen con [Trivy](https://trivy.dev/). Para instalarlo, seguir las [instrucciones](https://trivy.dev/docs/latest/getting-started/installation/#debianubuntu-official):

```bash
sudo apt-get install wget gnupg
wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key | gpg --dearmor | sudo tee /usr/share/keyrings/trivy.gpg > /dev/null
echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb generic main" | sudo tee -a /etc/apt/sources.list.d/trivy.list
sudo apt-get update
sudo apt-get install trivy
```

Analizar imagen:

```bash
trivy image devsecops-demo
```

Revisa el resumen y las recomendaciones. Un escáner ayuda a priorizar riesgos, pero no sustituye la revisión de la imagen base ni garantiza que no existan vulnerabilidades.

## Automatizar los controles con GitHub Actions (DevSecOps)

En esta sección vamos a automatizar el trabajo anterior en un workflow de GitHub Actions, implementando una solución DevSecOps propiamente dicha. Crea el directorio oculto `.github/workflows` y el archivo `.github/workflows/security.yml` en la raíz del repositorio:

```yaml
name: Pruebas y seguridad

on:
  push:
  pull_request:

permissions:
  contents: read

jobs:
  checks:
    runs-on: ubuntu-latest
    steps:
      - name: Obtener el código
        uses: actions/checkout@v4

      - name: Preparar Python
        uses: actions/setup-python@v5
        with:
          python-version: "3.12"

      - name: Instalar dependencias y herramientas
        run: |
          python -m pip install --upgrade pip
          python -m pip install -r requirements.txt pytest bandit pip-audit

      - name: Ejecutar pruebas
        run: pytest

      - name: Analizar código
        run: bandit app.py

      - name: Auditar dependencias
        run: pip-audit -r requirements.txt

      - name: Construir imagen
        run: docker build -t devsecops-demo .
```

Guarda y sube los archivos al repositorio:

```bash
git add .github/ Dockerfile app.py requirements.txt test_app.py
git commit -m "Añadir laboratorio DevSecOps"
git push
```

Consulta la pestaña **Actions** del repositorio y comprueba el resultado de cada paso. Si un control falla, revisa sus mensajes, corrige el problema y vuelve a subir los cambios.

> ¿En qué eventos se ejecuta este flujo de trabajo?

El workflow se ejecuta en los eventos push y pull_request (cualquier subida de código o PR al repositorio).

> ¿Qué sucede con el flujo si una prueba o un análisis falla? (Prueba cambiando el test)

Si un test o análisis falla, el job se detiene en ese paso y se marca como fallido (x en rojo) en la pestaña Actions; los pasos siguientes no se ejecutan. Puedes comprobarlo cambiando algo en el test para que falle a propósito, subirlo, y ver el resultado en Actions.

>  ¿Por qué el workflow declara `contents: read` en vez de conceder permisos amplios?

permissions: contents: read sigue el principio de mínimo privilegio: el workflow solo necesita leer el código del repositorio, no escribir en él, crear releases, ni acceder a otros recursos. Dar permisos más amplios de los necesarios aumenta el riesgo si el workflow o una acción de terceros se ve comprometida.

> ¿Qué controles añadirías para comprobar secretos o analizar la imagen construida?

Controles adicionales útiles: un escáner de secretos (como gitleaks o trufflehog) para detectar credenciales accidentalmente commiteadas, y un paso de Trivy sobre la imagen construida (trivy image devsecops-demo) integrado en el propio workflow, para que el análisis de la imagen también sea automático en cada push.

## Mejora continua

La automatización da feedback repetible, pero el equipo sigue siendo responsable de interpretar los resultados y mantener los controles. En un proyecto real:

- Fija y actualiza las versiones de las dependencias de forma controlada.
- Revisa los permisos del pipeline y concede únicamente los necesarios.
- Protege los secretos con el almacén del sistema de CI; no los escribas en el código ni en los logs.
- Revisa periódicamente las imágenes base y reconstruye las imágenes para incorporar actualizaciones.
- Prioriza los hallazgos según su impacto y exposición, y documenta las decisiones.
