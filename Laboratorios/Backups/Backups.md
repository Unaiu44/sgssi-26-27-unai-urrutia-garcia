# Laboratorio: Backups

## Requisitos previos

- Máquina GNU/Linux: portátil, máquina virtual, o PC laboratorio (Entrar con credencial LDAP, solo usar usuario `lsi` si es necesario, mediante el comando `su - lsi`).
- Editor de código. En Visual Studio Code, pulsando ctrl+mayus+v renderiza este archivo de manera amigable (Sobre todo para imágenes).
- Repositorio GitHub de asignatura: puedes subir los programas desarrollados en el laboratorio.

## Backups UNIX

* Crea en el escritorio una carpeta llamada `Seguridad` y en su interior 5 archivos llamados `a`, `b`, `c`, `d` y `e`. Cada fichero puede tener el contenido que queráis (ej. `$ echo "A" > A`).

Vamos a usar la herramienta `rsync`, para realizar las copias de seguridad. Rsync es una herramienta UNIX muy común y está incluída por defecto en la mayoría de distribuciones de Linux Para ello, comenzaremos realizando una copia de seguridad completa de nuestra carpeta `Seguridad`, y a partir de ahí realizaremos copias de seguridad incrementales. 

* Crea una carpeta llamada `Backups` en el directorio /var/tmp.
Ejecuta el siguiente comando (Sustituir `usuario` por el usuario que corresponda): `$ rsync -av /home/usuario/Seguridad /var/tmp/Backups`

> ¿Qué hace exactamente ese comando? ¿Qué implican las opciones `a` y `v` que has usado? (`$ info rsync`)

El comando copia la carpeta Seguridad (con todo su contenido) dentro de /var/tmp/Backups, y deja el resultado en /var/tmp/Backups/Seguridad/. Es una copia completa porque el destino estaba vacío. Las opciones:

- -a (archive, modo archivo): es un atajo que equivale a -rlptgoD. Copia de forma recursiva (subcarpetas) y conserva enlaces simbólicos, permisos, fechas de modificación, grupo, propietario y archivos especiales. Es la opción normal para hcer backups, porque la copia queda lo más fiel posible a los originales.

- -v (verbose, detallado): muestra por pantalla qué archivos va copiando y un resumen final (bytes enviados, velocidad...)

...

* Ejecuta otra vez el comando, pero esta vez con un slash (“/”) al final del primer argumento: `$ rsync -av /home/usuario/Seguridad/ /var/tmp/Backups`

> ¿Qué diferencia hay con el comando sin slash?

Sin slash copia la carpeta en sí, así que dentro del destino se crea Seguridad/ con sus archivos: Backups/Seguridad/a. Mientras que con slash pocia solo el contenido de la carpeta, así que los archivos van directamente al destino: Backups/a.

* Modifica el contenido de los archivos `a` y `b` de la carpeta `Seguridad` y crea un nuevo archivo llamado `f`.
* Crea dentro de la carpeta `Backups` una carpeta cuyo nombre sea la fecha actual en formato aaaa-mm-dd.
* Crea dentro de la carpeta `Backups` una carpeta cuyo nombre sea `SeguridadLinkDest`.
* Situate mediante la terminal en la carpeta `Seguridad`.
* Ejecuta el siguiente comando, sustituyendo “fechaactual” por la fecha correspondiente en el formato indicado: `$ rsync -av --link-dest=/var/tmp/Backups/SeguridadLinkDest . /var/tmp/Backups/fechaactual`

> ¿Qué hace exactamente ese comando? ¿Qué aparece en el directorio con la fecha actual? ¿Qué significan los parametros “/var/tmp/Backups/SeguridadLinkDest”,”.”, y “/var/tmp/Backups/fechaactual” que se usan en el comando?

Hace una copia de seguridad incremental basada en enlaces duros. Para cada archivo de origen, rsync mira si ya existe uno idéntico en la carpeta indicada en --link-dest. Si existe, no lo copia: crea un enlace duro (otro nombre para los mismos datos en disco, sin gastar espacio). Si no existe o cambió, lo copia de verdad.

Los 6 archivos, a, b, c, d, e y f. Como SeguridadLinkDest está vacía, no hay nada con lo que comparar, así que todos se copian de verdad. Es una copia completa.

Los parametros:
- /var/temp/Backups/SeguridadLinkDest: la carpeta de referencia con la que se compara (la copia anterior). Aquí está vacía porque es la primera.
- .: el origen, es decir, la carpeta actual (Seguridad). Por eso hay que estar dentro de ella. Copia su contenido, no la carpeta en sí.
- /var/tmp/Backups/fechaactual: el destino, la carpeta nueva donde se guarda la copia de hoy.

...

* En el directorio `Seguridad` borra el archivo `c`, añade cambios a los ficheros `a` y `e`, y crea un archivo llamado `g` (`$ echo "G" > G`).
* Vamos a simular el paso del tiempo. Crea dentro de la carpeta `Backups` una carpeta cuyo nombre sea la fecha de mañana en formato aaaa-mm-dd.
* Situáte mediante la terminal en el directorio `Seguridad` y ejecuta el siguiente comando, sustituyendo “fechamañana” por la fecha correspondiente en el formato indicado: `$ rsync -av --link-dest=/var/tmp/Backups/fechaactual . /var/tmp/Backups/fechamañana`.

> ¿Qué se encuentra en el directorio con la fecha de mañana? ¿Qué ha ocurrido y por qué?

Contiene a, b, d, e, f y g. No está c, porque se borró del origen y rsync solo copia lo que existe.

Qué ha pasado con cada archivo:
- a e y (modificados): se han copiado de verdad, con su contenido nuevo.
- g (nuevo): se ha copiado de verdad.
- b, d y f (sin cambios desde la copia de hoy): no se han copiado. Son enlaces duros a los de la carpeta de hoy, así que no ocupan espacio extra.

* Modifica el contenido del archivo `g`.

> ¿Qué comando sería necesario para realizar en la carpeta `Backups/fechapasadomañana` una copia de seguridad sólo con el fichero modificado desde la anterior copia de seguridad (La que tiene fecha de mañana)?

mkdir /var/tmp/Backups/$(date -d "+2 days" +%F)
cd ~/Escritorio/Seguridad
rsync -av --link-dest=/var/tmp/Backups/$(date -d tomorrow +%F) . /var/tmp/Backups/$(date -d "+2 days" +%F)

Es el mismo comando de antes, pero con --link-dest apuntando a la copia de mañana y el destino siendo la carpeta de pasado mañana. Así solo g  se copia de verdad, y el resto son enlaces duros.

* Borra todo el contenido del directorio `Seguridad`.

> ¿Qué comandos son necesarios para restaurar el contenido completo a partir de la penúltima de las copias de seguridad (La que tiene fecha de mañana)?

rsync -av /var/tmp/Backups/$(date -d tomorrow +%F)/ ~/Escritorio/Seguridad/
ls ~/Escritorio/Seguridad

Con el slash final del origen, se copia el contenido de la copia de mañana dentro de Seguridad. Recuperarás a, b, d, e, f y g (en el estado de ese día), y c no, porque ya no estaba en esa copia.

* Ejecuta el siguiente comando en varios directorios de la carpeta `Backups`: `$ ls -ali /var/tmp/Backups/fechamañana`

> Hay dos números importantes a tener en cuenta: (1) Antes de los permisos, un número con muchos dígitos, por ejemplo 1150561; (2) Después de los permisos, un número pequeño, siempre 1 o mayor (1, 2, o 3 en este caso) ¿Qué significan? ¿Qué utilidad pueden tener a la hora de hacer copias de seguridad?

1. (1) El número largo antes de los permisos es el inodo. Es el identificador único del archivo en el sistema de archivos, el "número de ficha" de los datos reales en disco. Dos nombres de archivo con el mismo inodo son en realidad el mismo archivo (los mismos datos).
2. (2) EL número pequeño después de los permisos es el contador de enlaces duros: cuántos nombres apuntan a ese mismo archivo. Un 1 significa que ese archivo solo existe con un nombre. Un 2 significa que lo comparten dos copias (por ejemplo la de hoy y la de mañana), y un 3 que la comparten 3.

Utilidad en los backups:

- Ahorro de espacio: los archivos sin cambios se guardan una sola vez aunque aparezcan en muchas copias. Con du -sh sobre cada carpeta se ve: el espacio se cuenta solo una vez.
- Comprobar qué cambió entre dos copias: mismo inodo significa archivos sin cambios, y distinto inodo significa que se ha modificado.
- Borrar copias antiguas sin miedo: los datos de un archivo no desaparecen hasta que se elimina el último enlace. Si borras la copia de hoy, los archivos compartidos siguen existiendo en la de mañana.
- Cada copia es completa e independiente a la hora de restaurar, aunque ocupe poco.

## Automatización de tareas

* Crea un script Cron que realice una copia de seguridad incremental de la carpeta `Seguridad` cada día a las 12 del mediodía. Cada copia se deberá realizar en una carpeta distinta, cuyo nombre será la fecha del día que se hizo la respectiva copia. 

Al trabajar con Cron, si el comando que tiene que ejecutar Cron es muy largo o la tarea está compuesta por varios comandos a la vez, es muy común crear un Shell Script que es el que es ejecutado por Cron. 

## Copias de seguridad remotas

Realizar las copias de seguridad en la misma máquina en la que está la información que deseamos preservar no es una buena idea. Lo mejor es realizar las copias en una máquina remota: usa la máquina remota de Google Cloud para hacer las copias de seguridad en ella mediante el protocolo SSH. Recrea los ejercicios de la primera sección sobre rsync, pero haz las copias de seguridad en el servidor remoto Google Cloud mediante SSH. 

Pasos:

1. Entran en la máquina, saber la raíz (pwd) y asegurarse que rsync esta instalado.

2. Desde la máquina local crear la carpeta Backups: ssh USUARIO_REMOTO@IP_SERVIDOR "mkdir -p /home/USUARIO_REMOTO/Backups"

3. Recrear los ejercicios rsync, pero hacia el servidor: 

rsync -av -e ssh ~/Escritorio/Seguridad USUARIO_REMOTO@IP_SERVIDOR:/home/USUARIO_REMOTO/Backups

rsync -av -e ssh ~/Escritorio/Seguridad/ USUARIO_REMOTO@IP_SERVIDOR:/home/USUARIO_REMOTO/Backups

4. Copia con --link-dest:

cd ~/Escritorio/Seguridad

ssh USUARIO_REMOTO@IP_SERVIDOR "mkdir -p /home/USUARIO_REMOTO/Backups/SeguridadLinkDest"

rsync -av -e ssh --link-dest=/home/USUARIO_REMOTO/Backups/SeguridadLinkDest . USUARIO_REMOTO@IP_SERVIDOR:/home/USUARIO_REMOTO/Backups/$(date +%F)

5. Copia incremental de "mañana": rsync -av -e ssh --link-dest=/home/USUARIO_REMOTO/Backups/$(date +F) . USUARIO_REMOTO@IP_SERVIDOR:/home/USUARIO_REMOTO/Backups/$(date -d tomorrow +%F). Nota, en el primera fecha, falta un % delante de la F.

6. Comprobar en el servidor que se han creado los enlaces duros: ssh USUARIO_REMOTO@IP_SERVIDOR "ls -ali /home/USUARIO_REMOTO/Backups/$(date +F) /home/USUARIO_REMOTO/Backups/$(date -d tomorrow +%F)" Nota, en el primera fecha, falta un % delante de la F.

7 Restaurar desde el servidor hacia la maquina local: rsync -av -e ssh USUARIO_REMOTO@IP_SERVIDOR:/home/USUARIO_REMOTO/Backups/$(date -d tomorrow +%F)/ ~/Escritorio/Seguridad/

> ¿En qué cambia el comando rsync sobre SSH? 

- La ruta remota se escribe como usuario@servidor:/ruta. Ese : es lo que indica a rsync que es otra máquina.
- El transporte: rsync se conecta con SSH. Los datos viajan cifrados y autenticados, y se pide contraseña o clave.
- rsync debe estar instalado en ambos extremos, porque hay un rsync en cada lado que se comunica con el otro.
- Las rutas de opciones como --link-dest se interpretan en el servidor, no en tu máquina.
- e mantiene lo bueno de rsync: solo se transmiten las diferencias, lo que ahorra ancho de banda, y los enlaces duros funcionan en el sistema de archivos del servidor.

> ¿Cómo es la versión del comando cp sobre SSH?

scp -r ~/Escritorio/Seguridad USUARIO_REMOTO@IP_SERVIDOR:/home/USUARIO_REMOTO/Backups
