# Laboratorio: Google Colab

## Requisitos previos

- Máquina GNU/Linux: portátil, máquina virtual, o PC laboratorio (Entrar con credencial LDAP, solo usar usuario `lsi` si es necesario, mediante el comando `su - lsi`).
- Editor de código. En Visual Studio Code, pulsando ctrl+mayus+v renderiza este archivo de manera amigable (Sobre todo para imágenes).
- Repositorio GitHub de asignatura: puedes subir los programas desarrollados en el laboratorio.
- Cuenta Google utilizada para servidor Google Cloud.

## Google Colab

### Introducción

[Google Colab](https://colab.research.google.com) es un entorno de desarrollo basado en [Jupyter Notebooks](https://jupyter.org) que permite ejecutar código Python en la nube sin instalar software adicional.

En este laboratorio aprenderemos a:

- Crear y ejecutar notebooks en Google Colab.
- Utilizar celdas de código y texto Markdown.
- Cargar y analizar datos.
- Entrenar un modelo sencillo de Machine Learning.
- Evaluar su rendimiento.
- Identificar algunos riesgos de seguridad relacionados con modelos de Machine Learning.

Trabajaremos con herramientas y conjuntos de datos públicos. No subas información personal, datos sensibles ni credenciales a Google Colab.

### Crear un notebook en Colab

Accede a [Colab](https://colab.research.google.com) con la misma cuenta de Google con la que creaste el servidor de Google Cloud. Crea un nuevo notebook (File; New Notebook) y renómbralo a `ml-sec.ipynb`.

Ejecuta la siguiente celda:

```python
print("Hi Colab World")
```

Añade una celda de texto.

> ¿Qué diferencia existe entre una celda de código y una celda de texto?

Una celda de código contiene Python (o comandos con !), se ejecuta con ▶ y muestra una salida debajo. Mientras que ua celda de texto contiene Markdown (títulos, listas, negritas) y no se ejecuta, solo se renderiza. Sirve para documentar y explicar el notebook.

> ¿Qué ocurre si ejecutas varias veces la misma celda?

Se vuelve a ejecutar el código desde cero cada vez, y el contador [n] aumenta. Si el código depende del estado previo (como rpint), el resultado es el mismo, pero si modifica variables (como x = x + 1) el resultado cambia en cada ejecución, porque Colab conserva en memoria las variables entre celdas. Por eso el orden de ejecución importa, no solo el orden en que aparecen las celdas.

### Conocer el entorno de ejecución

Ejecuta:

```python
import platform

print(platform.platform())
print(platform.python_version())
```

Comprueba la memoria disponible:

```python
!free -h
```

Comprueba el contenido del directorio actual:

```python
!ls
```

> ¿Dónde se ejecuta realmente el código?

En una máquina virtual Linux en los servidores de Google (en la nube), no en tu ordenador. Tu navegador solo envía el código y recibe los resultados.

> ¿Qué diferencia existe entre tu ordenador local y el entorno de ejecución de Colab?

- Ubicación y gestión: el enorno de Colab está en la nube y lo gestiona Google. Tu ordenador es fisisco y lo controlas tú.
- Recursos: en Colab son limitados y asignados por Google (RAM y CPU fijas, GPU opcional). En tu ordenador son los que tiene tu hardware.
- Persistencia: el entorno de Colab es terminal. Si se desconecta o se cierra, se borran los archivos y las variables. En tu ordenador los archivos se conservan.
- Software: Colab trae Python y librerías ya instaladas, sin que instales nada. En local debes instalarlas tú.
- Seguridad: lo que subes a Colab queda en infraestructura de tercero, por eso no se suben datos sensibles.

### Trabajar con datos

Importa las librerías necesarias:

```python
import pandas as pd
```

Carga un conjunto de datos público:

```python
url = "https://raw.githubusercontent.com/mwaskom/seaborn-data/master/iris.csv"

df = pd.read_csv(url)

df.head()
```

Obtén información general:

```python
df.info()
```

Obtén estadísticas descriptivas:

```python
df.describe()
```

> ¿Cuántas filas y columnas contiene el conjunto de datos?

150 filas y 5 columnas. Se ve en df.info(), donde pone 150 entries y Data columns (total 5 columns). También aparece con df.shape que devuelve (150, 5).

> ¿Qué representa cada columna?
Cada fila es una flor (una muestra de lirio). Las columnas son: 

1. sepal_length: longitud del sépalo (cm)
2. sepal_width: Anchura del sépalo (cm)
3. petal_length: Longitud del pétalo (cm)
4. petal_width: Anchura del pétalo (cm)
5. species: Esecie de la flor

Las cuatro primera son las características (lo que se mide). species es la etiqueta (lo que queremos que el modelo prediga). Hay 50 flores de cda especie.

### Visualizar los datos

Instala y utiliza bibliotecas de visualización:

```python
import seaborn as sns
import matplotlib.pyplot as plt
```

Visualiza las relaciones entre variables:

```python
sns.pairplot(df, hue="species")
plt.show()
```

> ¿Se distinguen visualmente las diferentes especies?
Sí, en parte:

- Setosa se separa claramente de las otras dos en casi todos los gráficos, formando un grupo aparte.
- Versicolor y virgínic forman grupos distintos, pero se solapan en la zona de contacto, así que algunas muestras son difíciles de separar a simple vista.

> ¿Qué variables parecen más útiles para clasificarlas?

petal_length y petal_width (largo y ancho del pétalo). En los gráficos donde aparecen, los grupos están más separados y con menos solapamiento. En cambio, sepal_width es la que peor separa las especies, porque sus valores están muy mezclados.

### Entrenar un modelo de Machine Learning

Importa las herramientas necesarias:

```python
from sklearn.model_selection import train_test_split
from sklearn.tree import DecisionTreeClassifier
from sklearn.metrics import accuracy_score
```

Separa datos y etiquetas:

```python
X = df.drop("species", axis=1)
y = df["species"]
```

Divide entrenamiento y prueba:

```python
X_train, X_test, y_train, y_test = train_test_split(
    X,
    y,
    test_size=0.3,
    random_state=42
)
```

Crea y entrena el modelo:

```python
model = DecisionTreeClassifier()
model.fit(X_train, y_train)
```

Realiza predicciones:

```python
predictions = model.predict(X_test)
```

Calcula la precisión:

```python
accuracy_score(y_test, predictions)
```

> ¿Qué significa la precisión obtenida?

El el porcentaje de predicciones correctas sobre el conjunto de prueba. Si sale 1.0, el modelo acertó la especie de las 45 flores que no había visto durante el entrenamiento.

> ¿Es suficiente una precisión elevada para confiar plenamente en el modelo?


- El conjunto de prueba es muy pequeño (45 muestras) y el dataset es muy sencillo, así que un buen resultado no garantiza buen comportamiento con datos reales más variados.

- Puede hav¡ber sobreajuste (overfuttung): el modelo puede ajustarse demasiado a los datos que ha visto y fallar con otros distintos.

- La precisión no cuenta toda la historia: no dice qué tipo de errores comete ni si falla más en una clase concreta, sobre todo si las clases están desbalanceadas.

- Los datos pueden estar sesgados o manipulados. Una precisión alta sobre datos envenenados no demuestra que el modelo sea fiable.

- No indica cómo se comportará ante entradas maliciosas o fuera de lo habitual.

### Interpretar el modelo

Visualiza el árbol de decisión:

```python
from sklearn.tree import plot_tree

plt.figure(figsize=(12,8))

plot_tree(
    model,
    feature_names=X.columns,
    class_names=model.classes_,
    filled=True
)

plt.show()
```

> ¿Qué variables aparecen cerca de la raíz del árbol?

Las variables del pétalo, normalmente petal_length ( o petal_width). La raíz suele tener una condición como petal_length <= 2.45, que separa a la setosa del resto de golpe. Justo debajo suele aparecer petal_width para distinguir versicolor de virginicia. Esto coincide con lo que vimos en el pairplot. En mi caso, petal_width <= 0.8 y clase versicolor.

> ¿Por qué puede ser útil entender cómo toma decisiones un modelo?

- Confianza y transparencia: permite comprobar que decide por razones lógicas y no por casualidades.
- Detectar errores de sesgos: si el modelo usa una variable que no debería, se nota.
- Depuración: sirve para entender por qué falla en ciertos casos.
- Seguridad: un modelo explicable es más fácil de auditar y de detectar si ha sido manipulado (por ejemplo, con datos envenenados).
- Cumplimiento normativo: en ámbitos sensibles (salud, finanzas) suele exigirse poder explicar decisiones automáticas.

### Guardar el notebook en GitHub

Selecciona: File; Save a copy in GitHub

O descarga el notebook: File; Download; Download .ipynb

Sube el notebook a tu repositorio de GitHub.

> ¿Qué ventajas tiene almacenar el notebook bajo control de versiones?

- Historial de cambios: puedes ver qué se modificóm cuándo y por qué, y volver a una versión anterior si algo se rompe.
- Copia de seguridad: el entorno de Colab es temporal, y GitHub conserva tu trabajo. 
- Reproducibilidad: otras personas ( o tú en el futuro) pueden volver a ejecutar exactamente el mismo análisis.
- Colaboración: varias personas pueden trabajar sobre el mismo notebook y revisar los cambios.
- Trazabilidad y seguridad: permite auditar quién cambió qué. Esto es relevante para detectar modificaciones no autorizadas en el código o los datos de un modelo.
- Portafolio: el repositorio sirve como evidencia de tus prácticas.

### Seguridad en Machine Learning

Los modelos de Machine Learning también presentan riesgos de seguridad. En esta sección analizaremos algunos ejemplos.

#### Envenenamiento de datos (Data Poisoning)

Un atacante modifica parte de los datos de entrenamiento para alterar el comportamiento del modelo.

Ejecuta:

```python
df_poisoned = df.copy()

df_poisoned.loc[0:10, "species"] = "setosa"
```

Observa las primeras filas:

```python
df_poisoned.head(15)
```

> ¿Qué efecto puede tener modificar etiquetas de entrenamiento?

El modelo aprende relaciones erróneas entre las características y las clases. Según cuántos datos se alteren y cómo, puede:

- Bajar la precisión en general.
- Fallar de forma dirigida, clasificando mal solo ciertos tipos de entrada, que es lo más peligroso porque pasa desapercibido.
- Introducir una puerta trasera (backdoor), con un comportamiento incorrecto que solo se activa ante una entrada concreta elegida por el atacante.

> ¿Por qué es importante verificar el origen y calidad de los datos?

- Los datos dson la base del modelo: un modelo es tan fiable como los datos con los que se entrena.
- Si los datos vienen de fuentes públicas, de usuarios o de terceros, un atacante puede manipularlos.
- Un modelo envenenado puede dar buenas métricas aparentes y aun así ser inseguro.
- Medidas útiles: usar fuentes de confianza, comprobar la integridad de los datos (hashes, firmas), detectar valores anómalos, revisar etiquetas sospechosas, controlar quién puede modificar el dataset y llevar un registro de cambios (de nuevo, el control de versiones).

#### Modelos con sesgos

Calcula cuántas muestras existen de cada clase:

```python
df["species"].value_counts()
```

> ¿Qué problemas podrían aparecer si una clase estuviera muy poco representada?

- El modelo tendría pocos ejemplos para aprender esa clase y no captaría bien sus patrones.
- Tendería a predecir casi siempre las clases mayoritarias, porque así minimiza el error global.
- Podría ser injusto o discriminatorio: en datos sobre personas, un grupo poco representado recibiría peores predicciones.
. Sería más facil de manipular, porque con pocos ejemplos bastan unas pocas muestras envenenadas para alterar esa clase.

> ¿Cómo afectaría esto a la calidad de las predicciones?

La precisión global puede parecer alta pero engañosa. Ejemplo: si el 95% de los datos son de una clase, 

un modelo que siempre diga esa clase acierta el 95% y es inutil para la clase minoritaria. La clase poco representada tendría muchos errores (falsos positivos), y habría que usar otras métricas (recall, precision, matriz de confusión) y técnicas de balanceo. (más datos, remuestreo, pesos por clase).
