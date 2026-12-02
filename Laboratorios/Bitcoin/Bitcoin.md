# Laboratorio: Bitcoin

## Requisitos previos

- Máquina GNU/Linux: portátil, máquina virtual, o PC laboratorio (Entrar con credencial LDAP, solo usar usuario `lsi` si es necesario, mediante el comando `su - lsi`).
- Editor de código. En Visual Studio Code, pulsando ctrl+mayus+v renderiza este archivo de manera amigable (Sobre todo para imágenes).
- Repositorio GitHub de asignatura: puedes subir los programas desarrollados en el laboratorio.
- Docker y Docker Compose instalados y funcionando (Ver [laboratorio Docker](../Docker/Docker.md)).
- `openssl` y `xxd` instalados (`sudo apt install openssl xxd`).

## Introducción

[Bitcoin](https://bitcoin.org/bitcoin.pdf) es una red peer-to-peer y un protocolo que permite transferir valor entre dos partes sin necesidad de un intermediario de confianza (banco, pasarela de pago, etc.). Fue descrito en 2008 por Satoshi Nakamoto en el artículo [Bitcoin: A Peer-to-Peer Electronic Cash System](s70423-290181-707862.pdf), que combina herramientas que ya hemos visto en la asignatura (funciones resumen, cifrado asimétrico, firmas digitales) para resolver el problema del "doble gasto" sin un servidor central.

Los elementos principales del protocolo son:

- **Blockchain**: una cadena de bloques donde cada bloque contiene un conjunto de transacciones. Cada bloque incluye el hash (SHA-256) del bloque anterior, de modo que los bloques quedan encadenados: modificar un bloque antiguo obligaría a recalcular todos los bloques posteriores.
- **Prueba de trabajo (Proof of Work)**: para añadir un bloque nuevo a la cadena, los mineros tienen que encontrar un valor tal que el hash del bloque sea menor que un objetivo (`target`) determinado por la dificultad de la red. Encontrar ese valor requiere mucho cómputo, pero comprobar que es válido es inmediato.
- **Monederos, claves y direcciones**: cada usuario genera un par de claves asimétricas. La clave privada permite firmar transacciones (demostrar propiedad de los fondos) y la dirección pública se deriva de la clave pública aplicando funciones resumen (SHA-256 y RIPEMD-160).
- **Transacciones y UTXO**: en vez de un balance de cuenta, Bitcoin utiliza un modelo de "salidas de transacción no gastadas" (UTXO). Cada transacción consume una o varias salidas de transacciones anteriores (entradas) y genera nuevas salidas, algunas para el destinatario y otra, opcionalmente, como "cambio" de vuelta al emisor.

Montar un nodo completo de Bitcoin conectado a la red real (*mainnet*) requiere descargar y validar toda la blockchain (cientos de GB) y esperar tiempos de bloque reales (~10 minutos). Para este laboratorio usaremos **regtest**, un modo de Bitcoin Core pensado para desarrollo y pruebas locales: funciona de manera totalmente aislada, sin conectarse a ningún otro nodo, y permite minar bloques de forma instantánea bajo demanda. Esto nos permite experimentar con monederos, minado y transacciones sin usar dinero real ni esperar.

## Instalación y configuración

En vez de compilar o instalar Bitcoin Core directamente en el sistema, vamos a ejecutar un nodo `bitcoind` dentro de un contenedor, usando la imagen [`ruimarinho/bitcoin-core`](https://hub.docker.com/r/ruimarinho/bitcoin-core).

Descarga la imagen:

```bash
docker pull ruimarinho/bitcoin-core
```

Ejecuta un contenedor con el nodo en modo `regtest`:

```bash
docker run -d --name bitcoind-regtest ruimarinho/bitcoin-core -regtest=1 -server=1 -fallbackfee=0.0002
```

> ¿Qué hacen los parámetros `-regtest=1` y `-server=1`?

- -regtest=1: arranca el nodo en el modo regression test. Crea una blockchain privada y local, aislada de la red real, que no se conecta a ningún otro nodo. Tiene dificultad mínima, así que se pueden minar bloques al instante, y las monedas no tienen valor.
- -server=1: activa el servidor RPC del nodo, es decir, que acepte órdenes desde afuera. Sin esto, bitcoin-cli no podría comunicarse con el nodo para pedirle cosas como "crea una dirección" o "mina un bloque".

El parámetro `-fallbackfee` fija una comisión por defecto para las transacciones: en una red real la comisión se estima a partir de la actividad reciente de la red, pero en nuestra `regtest` local, recién creada, todavía no hay datos suficientes para hacer esa estimación.

Comprueba que el contenedor está funcionando:

```bash
docker ps
```

El cliente de línea de comandos `bitcoin-cli` ya viene instalado en la imagen. Como el proceso `bitcoind` se ejecuta dentro del contenedor con el usuario `bitcoin`, hay que indicarlo al ejecutar comandos mediante `docker exec`:

```bash
docker exec -u bitcoin bitcoind-regtest bitcoin-cli -regtest getblockchaininfo
```

> En el resultado anterior, ¿Cuántos bloques tiene la cadena? ¿Por qué?

0 bloques. Es una cadena recién creada en la que todavía no se ha minado nada. Solo existe el bloque génesis (el primero, de altura 0), que viene incluido de fábrica. Más adelante lo minaremos nosotros y el número subirá.

Para no repetir `docker exec -u bitcoin bitcoind-regtest bitcoin-cli` en cada comando, puedes definir un alias en la terminal (sólo dura mientras la terminal esté abierta):

```bash
alias bitcoin-cli="docker exec -u bitcoin bitcoind-regtest bitcoin-cli -regtest"
bitcoin-cli getblockchaininfo
```

## Monederos y direcciones

Crea un monedero (wallet) en el nodo:

```bash
bitcoin-cli createwallet "labw"
```

Genera una dirección nueva dentro del monedero:

```bash
bitcoin-cli getnewaddress
```

Guarda la dirección en una variable para reutilizarla:

```bash
ADDR=$(bitcoin-cli getnewaddress)
echo $ADDR
```

Cada dirección tiene detrás un par de claves. Para verlo:

```bash
bitcoin-cli getaddressinfo $ADDR
```

> ¿Qué campo contiene la clave pública?

El campo pubkey. Es una cadena hexadecimal de 66 caracteres (la clave pública comprimida).

> ¿Qué campo contiene el resultado de aplicar funciones resumen a la clave pública?

El campo witness_program. Es el resultado de aplicar SHA-256 y luego RIPEMD-160 a k¡la clave pública. La dirección es esta información codificada en un formato legible, con un prefijo y un código de control.

Vamos a comprobar manualmente que esa dirección realmente se obtiene aplicando un resumen hash a la clave pública. Sustituye `PUBKEY` por el valor del campo `pubkey` obtenido arriba:

```bash
echo -n "PUBKEY" | xxd -r -p | openssl dgst -sha256 -binary | openssl dgst -rmd160
```

> ¿Coincide el resultado con el campo `witness_program` de `getaddressinfo`? ¿Qué pasaría con la dirección si cambiase un solo carácter de la clave pública?

Si, coincide exactamente. Así se comprueba que una dirección no es más que un hash de la clave pública. 

Si cambiase un solo carácter de la clave pública, el hash saldría completamente distinto (efecto avalancha de las funciones hash), y por tanto la dirección sería otra, sin relación con la original. Además, los fondos enviados a esa dirección nueva no podrías gastarlos, porque no tendrías una clave privada que corresponda a esa clave pública alterada.

Tus claves privadas nunca deberían salir de tu monedero. Por defecto, un monedero de Bitcoin Core es un monedero "HD" (jerárquico determinista): a partir de una única clave privada maestra se derivan todas las direcciones. Para verla (**Sólo en este entorno de pruebas, nunca en un monedero real**):

```bash
bitcoin-cli listdescriptors true
```

> En el campo `desc`, ¿Qué parte corresponde a la clave privada maestra (empieza por `tprv`)? Si alguien obtiene esa clave, ¿Qué puede hacer con los fondos asociados a todas las direcciones del monedero?

La clave privada maestra es la cadena larga que empieza por tprv. Lo que va después es la ruta de derivación, es decir, las instrucciones para generar cada dirección a partir de esa clave.

Quien consiga esa clave puede derivar las claves privadas de todas las direcciones del monedero (las ya creadas y las futuras), firmar transacciones y gastar todos los fondos asociados. Es equivalente a tener la llave maestra de la caja fuerte, por eso nunca debe salir del monedero, ni mostrarse, ni guardarse en lugares inseguros. Fijate también en que hay varias lineas de descriptores: unas para recibir y otras para las direcciones de cambio.

## Mineria y prueba de trabajo

En `regtest` no hay otros mineros con los que competir, así que podemos pedirle directamente al nodo que mine bloques y que la recompensa de cada bloque vaya a una dirección concreta:

```bash
bitcoin-cli generatetoaddress 101 $ADDR
```

> ¿Por qué pedimos 101 bloques en vez de 1 (Pista: `bitcoin-cli getbalance`, y busca información sobre el "periodo de madurez" de las recompensas de minado)?

Por el periodo de madurez: las recompensas de minado (transacciones coinbase) no se pueden gastar hasta que han pasado 100 bloques más encima de ellas. Se hace así porque, si la cadena se reorganiza y el bloque desaparece, esas monedas dejarían de existir, y no se quiere que alguien las haya gastado ya.

Si minases solo 1 bloque, el saldo disponible sería 0 (la recomensa estaría "inmaduro"). Con 101, la recomensa del bloque 1 ya ha madurado y se puede usar.

Comprueba el saldo del monedero:

```bash
bitcoin-cli getbalance
```

Inspecciona el último bloque minado:

```bash
HASH_BLOCK=$(bitcoin-cli getbestblockhash)
bitcoin-cli getblock $HASH_BLOCK
```

> ¿Qué campo contiene el hash del bloque anterior (`previousblockhash`)? ¿Para qué sirve este campo?

El campo previousblockhash. Sirve para encadenar bloques: cada vloque incluye el hash del anterior, y ese hash depende de todo su contenido. Si alguien modificara un bloque antiguo, su hash cambiaría, se rompería el enlace con el siguientem y habría que recalcular (y volver a haver la prueba de trabajo) todos los bloques posteriores. Eso es lo que hace a la blockchain prácticamente inmutable.

> ¿Qué campo contiene el `nonce`? ¿Para qué se usa en la prueba de trabajo?

El campo nonce. Es un número de 32 bits que el minero va cambiando una y otra vez para obtener un hash distinto de la cabecera del bloque cada vez. La cabecera tiene datos fijos (versión, hash anterior, raíz de las transacciones, fecha, dificultad), así que el nonce es lo único que se puede variar para "probar suerte". El minero repite hasta encontrar un valor cuyo hash esté por debajo del objetivo (target). Es la parte difícil de calcular, pero cualquiera puede verificarla con un solo hash.

> ¿Qué campos reflejan la dificultad de minado (`bits`, `difficulty`)? ¿Por qué en `regtest` la dificultad es tan baja?

- bits: codifica el target (el valor que debe superar el hash) en u formato compacto. CUanto menor es el objetivo, más difícil es minar.
- diffivulty: es el mismo dato expresado como un número relativo. En regtest sale un valor minúsculo.

Es tan baja a propósito: regtest es un entorno de pruebas, y se configura con un objetivo enorme para que casi cualquier hash sirva y los bloques se minen al instante. En la red real la dificultad es astronómica porque miles de ineros compiten y la red ajusta la dificultad para que salga un bloue cada ~10 minutos.

Siguiendo el campo `previousblockhash` de bloque en bloque, ¿A qué bloque se llega al final? Puedes automatizar el recorrido con un script, o hacerlo a mano varias veces.

Comando: 

```bash
H=$(bitcoin-cli getbestblockhash)
while true; do
  INFO=$(bitcoin-cli getblock $H)
  echo "$INFO" | grep -E '"(height|hash)"'
  H=$(echo "$INFO" | grep previousblockhash | cut -d'"' -f4)
  [ -z "$H" ] && break
done
```

Al bloque génesis (el bloque de altura 0), el primero de la cadena. Es el único que no tiene previousblockhash, porque no hay ningún bloque antes. Va incluido en el propio software y todos los nodos lo conocen.


## Transacciones y UTXOs

Genera una segunda dirección, que representará a otro usuario (Por ejemplo un compañero o compañera de clase):

```bash
ADDR_2=$(bitcoin-cli getnewaddress "destiny")
```

Envía una cantidad desde el monedero a la nueva dirección:

```bash
TXID=$(bitcoin-cli sendtoaddress $ADDR_2 1.5)
echo $TXID
```

La transacción está ahora en la mempool, es decir, en espera de ser incluida en un bloque:

```bash
bitcoin-cli getmempoolentry $TXID
```

> ¿Qué pasaría si, antes de confirmar esta transacción, intentásemos gastar las mismas monedas en otra transacción diferente (Doble gasto)? ¿Quién lo evita en una red real, donde sí hay varios mineros compitiendo?

EL nodo rechazaría la segunda transacción, porque entra en conflicto con la primera: intenta gastar una salida que ya esta comprometida (en Bitcoin solo se puede gastar cada UTXO una vez). Puedes comprobarlo, aunque el nodo permite sustituciones si la primera está marcada como reemplazable (RBF).

En una red real lo evita el consenso de la red: cada nodo valida que las entradas de una transacción no hayan sido gastadas ya, y los mineros solo incluyen una de las dos conflictivas en un bloque. Si aparecen dos versiones, gana la que quede en la cadena con más trabajo acumulado y la otra se considera inválida. Reescribir la historia para deshacerlo exigiría rehacer toda la prueba de trabajo desde ese bloque, lo que cuesta una cantida enorme de cómputo.

Mina un bloque para confirmar la transacción:

```bash
bitcoin-cli generatetoaddress 1 $ADDR
```

Consulta la transacción ya confirmada:

```bash
bitcoin-cli gettransaction $TXID
```

Para ver el detalle completo de entradas y salidas (modelo UTXO) necesitamos también el hash del bloque que la confirma:

```bash
HASH_BLOCK=$(bitcoin-cli getbestblockhash)
bitcoin-cli getrawtransaction $TXID true $HASH_BLOCK
```

> ¿Cuántas entradas (`vin`) y cuántas salidas (`vout`) tiene la transacción?

vin tiene 1 entrada y vout 2.

> Una de las salidas va a `$ADDR_2`. ¿A qué dirección va la otra salida, y qué representa?

Va a otra dirección del monedero y es el cambio. En Bitcoin no s epuede gastar "una parte" de una UTXO: se hasta entera, y lo que sobra se devuelve a una dirección del emisor. Aquí: se gasta la UTXO de 50 BTC, 1.5 BTC van a $ADDR_" y el resto vuelve como cambio. Puedes comprobar que es tuya pasando esa dirección por bitcoin-cli getaddressinfo DIRECCION y mirando que ismine sea true.

> Calcula la diferencia entre el valor total de las entradas y el valor total de las salidas. ¿A qué corresponde esa diferencia?

Entradas (50 BTC) menos la suma de las salidas (1.5 + cambio) da una pequeña cantidad: es la comisión (fee) para el minero. La que no se asigna a ninguna salida se la queda el minero que incluya la transacción en un bloque. Es muy pequeña y depende del tamaó de la transacción y del fichero -fallbackfee que configuramos. Para verla directamente: bitcoin-cli gettransaction $TXID y mirar el campo fee (saldrá en negativo).

Para comprobar el valor de la entrada, mirar txid y el vout del campo vin, y consultar esa transacción anterior (era la coinbase del bloque 1): bitcoin-cli getrawtransaction TXID_DE_VIN true $(bitcoin-cli getblockhash 1).

Una UTXO (Unspent Transaction Output, o salida de transacción no gastada) es la cantidad de bitcoin que queda disponible tras una transacción y que aún no se ha gastado. El saldo de una billetera no es un número único en una cuenta, sino la suma de todas las UTXO asociadas a sus direcciones.

## Explorando la red con un explorador de bloques

Para visualizar la blockchain de manera más cómoda que con `bitcoin-cli`, vamos a desplegar un explorador de bloques web conectado a nuestro nodo, usando Docker Compose. Primero para los contenedores anteriores y borra todo lo necesario.

Sitúa la terminal en un directorio nuevo y crea un archivo `docker-compose.yml` con el siguiente contenido:

```yaml
services:
  bitcoind:
    image: ruimarinho/bitcoin-core
    container_name: bitcoind-explorer
    command:
      - -regtest=1
      - -server=1
      - -rpcallowip=0.0.0.0/0
      - -rpcbind=0.0.0.0
      - -rpcuser=labw
      - -rpcpassword=labw
      - -fallbackfee=0.0002

  explorer:
    image: getumbrel/btc-rpc-explorer:v3.5.1
    depends_on:
      - bitcoind
    environment:
      BTCEXP_HOST: 0.0.0.0
      BTCEXP_BITCOIND_HOST: bitcoind
      BTCEXP_BITCOIND_PORT: 18443
      BTCEXP_BITCOIND_USER: labw
      BTCEXP_BITCOIND_PASS: labw
      BTCEXP_NETWORK: regtest
    ports:
      - "3002:3002"
```

Este archivo define dos servicios: `bitcoind`, con un nuevo nodo en `regtest` (independiente del contenedor `bitcoind-regtest` de los apartados anteriores), y `explorer`, la aplicación web [btc-rpc-explorer](https://github.com/janoside/btc-rpc-explorer), que se conecta al servicio `bitcoind` usando su nombre de servicio como host (Docker Compose crea una red donde los contenedores se resuelven entre sí por nombre).

Despliega los servicios:

```bash
docker compose up -d
```

Mina algunos bloques y realiza alguna transacción en este nuevo nodo, repitiendo los pasos de los apartados 3, 4 y 5. Sustituye el comando principal:

```bash
alias bitcoin-cli="docker exec -u bitcoin bitcoind-explorer bitcoin-cli -regtest -rpcuser=labw -rpcpassword=labw"
```

Después visita el explorador en <http://localhost:3002>.

> Busca en el explorador un bloque y una transacción que hayas creado. ¿Coincide la información con la que obtenías mediante `bitcoin-cli`?

Sí, coincide. El explorador no inventa nada: consulta al mismo nodo por RPD y presenta los datos de forma visual. Puedes verificar que son los mismos: el hash del bloque, su altura, el nonce, bits y dificultad, el hash del bloque anterior, el número de transacciones, y en la transacción las entradas, las dalidas (1.5 BTC a $ADDR_2 más el cambio) y la comisión. La diferencia es solo la presentación: más cómodo, con enlaces entre bloques y transacciones, y calcula por ti cosas como la comisión.

> Navega hacia atrás, bloque a bloque, hasta llegar al bloque de altura 0. ¿Cómo se llama ese bloque especial?

Se llama bloque génesis. Es el primero de la cadena, el único que no apunta a ningún bloque anterior, y viene incluido en el propio software de Bitcoin Core. En el explorador, se puede ir hacia atras con el enlace del bloque anterior, o saltar directamente a la altura 0.

![Bitcoin explorer](bitcoin_explorer_inicio.png)

![Bitcoin explorer tx](bitcoin_explorer_tx.png)

Para parar los servicios:

```bash
docker compose down
```