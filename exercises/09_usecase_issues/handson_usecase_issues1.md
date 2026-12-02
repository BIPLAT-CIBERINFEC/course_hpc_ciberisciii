# Curso de iniciación al HPC-CIBER

BiPLAT-CIBERINFEC · adaptado del curso de BU-ISCIII

## Práctica 9: Casos Prácticos y Problemas conocidos

- [Curso de iniciación al HPC-CIBER](#curso-de-iniciación-al-hpc-ciber)
  - [Práctica 9: Casos Prácticos y Problemas conocidos](#práctica-9-casos-prácticos-y-problemas-conocidos)
    - [Descripción](#descripción)
    - [Ejercicios](#ejercicios)
      - [1. Reservar más recursos de los disponibles](#1-reservar-más-recursos-de-los-disponibles)
      - [2. Un trabajo utiliza más memoria de la solicitada](#2-un-trabajo-utiliza-más-memoria-de-la-solicitada)
      - [3. Load average](#3-load-average)
      - [4. Problemas de espacio](#4-problemas-de-espacio)
      - [5. Permisos y grupo en las distintas particiones](#5-permisos-y-grupo-en-las-distintas-particiones)
      - [6. Gestión de ficheros](#6-gestión-de-ficheros)
      - [7. Lanzar un pipeline de Nextflow en un caso real: Ejecución, revisión e interpretación](#7-lanzar-un-pipeline-de-nextflow-en-un-caso-real-ejecución-revisión-e-interpretación)
      - [8. BONUS: Caso práctico: Descarga con nf-core/fetchngs y preprocesamiento con fastp](#8-bonus-caso-práctico-descarga-con-nf-corefetchngs-y-preprocesamiento-con-fastp)

### Descripción

En esta práctica se trabajará con situaciones reales y problemas comunes que pueden aparecer en entornos de computación de alto rendimiento (HPC). El objetivo es aprender a identificar, diagnosticar y resolver incidencias, así como adoptar buenas prácticas en la gestión de recursos y ejecución de trabajos.

> Conéctate al nodo de acceso `login01` como en la práctica 4: consola del portal de Zscaler o `ssh <usuario>@<IP acabada en .10>` (MobaXterm o terminal con el cliente Zscaler). En `login01` no se lanza ningún análisis ni copias grandes: todo con `srun` o `sbatch`, en la partición `test`.

> **Ojo:** el HPC-CIBER aplicará una política de autolimpiado de los ficheros inactivos de `/scratch`. Hoy no está activa, pero en esta práctica `work/`, las cachés de imágenes y los resultados intermedios viven en `/scratch`: no dejes ahí nada que no estés usando y conserva en `/data-ciber` lo que quieras guardar. `[CONFIRMAR: plazo de la política de autolimpiado; el manual habla de unos 45 días]`

### Ejercicios

#### 1. Reservar más recursos de los disponibles

Vamos a intentar reservar más recursos de los disponibles para comprobar cómo el trabajo no entra en cola.

Para ver los recursos límite de los nodos de los que disponemos podemos ejecutar: `sinfo -o "%P %l %D %c %m"`:

```bash
PARTITION      TIMELIMIT   NODES  CPUS  MEMORY
long_ciber1    10-00:00:00    10   128  515186
middle_ciber1  2-00:00:00     10   128  515186
short_ciber1*  12:00:00       10   128  515186
test           1-00:00:00     11   128  515186+
gpu            2-00:00:00      2   104  515186
```

Para ver la información de las particiones ejecutamos `sinfo` (los estados de los nodos de este ejemplo son orientativos):

```bash
$ sinfo
PARTITION      AVAIL  TIMELIMIT  NODES  STATE NODELIST
short_ciber1*     up   12:00:00     10   idle cn[01-10]
middle_ciber1     up 2-00:00:00     10   idle cn[01-10]
long_ciber1       up 10-00:00:0     10   idle cn[01-10]
test              up 1-00:00:00     11   idle cn[01-10],fn01
gpu               up 2-00:00:00      2   idle gpu[01-02]
```

Podemos ver que tenemos un máximo de 128 cpus (lógicas, es decir, hilos) y un máximo de memoria de 515186Mb en los nodos normales (el nodo `fat` `fn01`, que solo está en `test`, tiene 2.058.200 Mb), además tenemos 5 tipos de colas: las `long`, con un tiempo límite de 10 días, las `middle` con un tiempo límite de 2 días, las `short` con un tiempo límite de 12h (la partición por defecto), `test` con un tiempo límite de 1 día (la de las prácticas) y `gpu` con un tiempo límite de 2 días.

Para ver el estado de mis trabajos en la cola con información útil:

```bash
squeue --me -o "%7i %75j %8T %10u %5a %10P %8Q %5D %11l %8M %7C %7m %R"
```

Si lanzamos un trabajo reservando más recursos de los que disponemos ejecutando:

Más CPUs:

```bash
srun --partition=test --cpus-per-task 129 --output MORE_CPUS.%j.log --job-name MORE_CPUS sleep 1
```

Observamos:

```bash
srun: error: CPU count per node can not be satisfied
srun: error: Unable to allocate resources: Requested node configuration is not available
```

Más memoria:

```bash
# Más memoria
srun --partition=test --output MORE_MEM.%j.log --mem 5150000M --job-name MORE_MEM sleep 1
```

Observamos:

```bash
srun: error: Memory specification can not be satisfied
srun: error: Unable to allocate resources: Requested node configuration is not available
```

`[CONFIRMAR: mensajes exactos de srun con 129 CPUs y con 5150000M en test (el nodo fat fn01 tiene 2.058.200 MB)]`

Más tiempo:

```bash
# Más tiempo (en segundo plano; --input=none evita que srun lea del terminal)
srun --input=none --output MORE_TIME.%j.log --partition short_ciber1 --time 2-00:00:00 --job-name MORE_TIME sleep 1 &
```

Observamos (salida orientativa):

```bash
srun: Requested partition configuration not available now
srun: job 123456 queued and waiting for resources
```

Pero si observamos nuestra cola veremos (salida orientativa):

```bash
123456  MORE_TIME                                                                   PENDING  alumno00   <cuenta>  short_ciber1  17928    1     2-00:00:00  0:00     1       4G      (PartitionTimeLimit)
```

`[CONFIRMAR: que el HPC-CIBER deja el trabajo en PD con PartitionTimeLimit (EnforcePartLimits) y no lo rechaza al enviarlo; y la memoria por defecto del trabajo (la columna 4G del ejemplo)]`

Nos sale `PartitionTimeLimit` y nunca va a ejecutarse. Hay que matar el trabajo con `scancel JOB_ID`, puede ser que se mate solo al tiempo pero hay que comprobarlo siempre. El numero es el JOB_ID del gestor de colas.

Recomendaciones:

- Revisar siempre el numero máximo de recursos disponibles
- Reservar siempre lo que creamos que va a necesitar un proceso:
  - Reservar más recursos hará que tengamos menos prioridad en la cola
  - Reservar menos recursos hará que el proceso se pare y tengamos que volver a empezar

#### 2. Un trabajo utiliza más memoria de la solicitada

Vamos a ejecutar un trabajo que utilice más memoria de la solicitada para observar el comportamiento del sistema.

Ejecutamos:

```bash
srun --partition=test --time=00:05:00 --mem=300M bash -lc 'python3 -c "import time; b=[]; [ (b.append(bytearray(5*1024*1024)), time.sleep(0.1)) for _ in range(200) ]"'
```

Observamos:

```bash
slurmstepd-cnXX: error: Detected 1 oom_kill event in StepId=123457.0. Some of the step tasks have been OOM Killed.
srun: error: cnXX: task 0: Out Of Memory
```

`[CONFIRMAR: que el HPC-CIBER limita la memoria por trabajo (cgroups) y mata el proceso con este mensaje]`

Recomendaciones:

- Revisar siempre el numero máximo de recursos disponibles
- Reservar siempre lo que creamos que va a necesitar un proceso:
  - Reservar más recursos hará que tengamos menos prioridad en la cola
  - Reservar menos recursos hará que el proceso se pare y tengamos que volver a empezar

#### 3. Load average

Vamos a simular un **load average** elevado y analizar su impacto.

Ejecutamos:

```bash
# Reserva 4 CPUs pero lanza 16 procesos CPU-bound
# Nota: mantén N <= 32 para no saturar el nodo
srun --partition=test --time=00:03:00 -c 4 --chdir=/scratch/infec/hpccourse --pty bash -lc '
  echo "CPUs reservadas: $SLURM_CPUS_PER_TASK"
  echo $(hostname)
  N=16
  # Lanzamos N procesos que consumen CPU
  for i in $(seq 1 $N); do yes > /dev/null & done
  # Observamos la carga durante ~90s (18 x 5 s) para que suba el promedio de 1 min
  for i in {1..18}; do uptime; sleep 5; done
  # Limpiamos solo los hijos creados en este shell
  pkill -P $$ yes || true
'
```

Observamos:

```bash
# Salida orientativa de uptime (puede variar)
 14:22:17 up 10 days,  2:03,  1 user,  load average: 6.10, 3.00, 1.50
 14:22:47 up 10 days,  2:03,  1 user,  load average: 12.30, 5.80, 2.20
 14:23:17 up 10 days,  2:04,  1 user,  load average: 18.00, 9.00, 3.90
```

- Además podemos entrar al nodo de cómputo para ver el `load-average` y cómo se están ejecutando en `htop`. Hay que hacerlo **durante la prueba**: abre una segunda terminal conectada a `login01` (otra pestaña de MobaXterm o del portal de Zscaler) mientras la primera sigue ejecutando el `srun` anterior, y entra en el nodo que ha mostrado `hostname`:

```bash
srun --partition=test --nodelist=NODO_DE_COMPUTO --cpus-per-task=2 --mem=2G --time=00:30:00 --pty bash -l
htop
```

Veríamos en `htop` algo así: las 128 CPUs lógicas del nodo (0–127), las que están ocupadas al 100 %, la memoria (503 GB) y el `Load average`. Durante la prueba, el load average sube por encima de las CPUs que hemos reservado.

![htop en un nodo de cómputo del HPC-CIBER](htop_loadaverage.png)

Recomendaciones:

- Ajustar `--cpus-per-task (-c)` al paralelismo real del trabajo.
- Evitar oversubscription: no lanzar más hilos/procesos de los CPUs reservados.
- En OpenMP, alinear `OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK`.
- En MPI/Multithread, revisar mapeo/afinidad (p. ej. `--cpu-bind`, `--hint=nomultithread`).
- Si el `load average` sostenido supera los cores del nodo (p. ej. > 128), el nodo puede pasar a estado no disponible/`drain` por las políticas de salud. Avisar a soporte si ocurre. `[CONFIRMAR: política de salud de nodos del HPC-CIBER]`

Nota: el `load average` es un promedio exponencial (1/5/15 min). El valor de 1 minuto tarda decenas de segundos en reflejarse; por eso alargamos la observación a ~90s. Si necesitas superar 4 antes, incrementa `N` (siempre ≤ 32) o prolonga el tiempo de observación.

#### 4. Problemas de espacio

Antes de seguir, define las variables de tu carpeta del curso (las del docente y las tuyas). **Las variables `export` se pierden al abrir otra terminal**: si usas una segunda terminal, vuelve a definirlas.

```bash
# Tu carpeta del curso (la que creaste en prácticas anteriores) y la del docente
export COURSE_NAME="$(basename "$(ls -d /data-ciber/infec/hpccourse/*_HPC-COURSE_${USER} | head -n 1)")"
export DATA_DIR="/data-ciber/infec/hpccourse/${COURSE_NAME}"
export SCRATCH_DIR="/scratch/infec/hpccourse/${COURSE_NAME}"
export ANALYSIS_DIR="${DATA_DIR}/ANALYSIS"
export TEMPLATE_ANALYSIS_DIR="$(ls -d /data-ciber/infec/hpccourse/*_HPC-COURSE_profesor00 | head -n 1)/ANALYSIS"

echo "$COURSE_NAME"
test -d "$DATA_DIR/RAW" || echo "Revisa COURSE_NAME"
```

`[CONFIRMAR: que la carpeta del docente es legible por los alumnos]`

En ocasiones cuando estemos trabajando en el HPC podemos observar este error `No space left on device`. Este se debe a que el espacio de alguna de las particiones que estamos empleando está llena. Vamos a revisar el tamaño de las particiones para gestionar el almacenamiento de forma eficiente.

Ejecutamos:

```bash
df -h
```

Observamos (se muestran solo los sistemas de ficheros del HPC; valores orientativos):

```bash
Filesystem                          Size  Used Avail Use% Mounted on
IP:/<export>                        1.1P  154T  946T  14% /hpcciber/home
IP:/<export>                        1.1P  154T  946T  14% /data-ciber
IP:/scratchFS                        20T   11T  8.8T  57% /scratch
```

`/hpcciber/home` y `/data-ciber` son el mismo volumen. `/scratch` es otro sistema de ficheros, más rápido y mucho más pequeño. `[CONFIRMAR: que el df -h de login01 muestra estos tres sistemas con estos nombres]`

Aquí podemos ver que el uso de `/scratch` es del 57% y que quedan 8.8T libres. Si llegara al 100% ya no se podría escribir nada más en `/scratch`, y a todos los trabajos que escriban ahí les saldría `No space left on device`. `/scratch` tiene 20Tb de memoria para compartir entre todos los usuarios de CIBER. No es una unidad de almacenamiento sino una unidad de cómputo, por lo que no debe permanecer nada ahí que no se vaya a computar a corto plazo, ya que el almacenamiento es limitado y además habrá autolimpiado de los ficheros inactivos. `[CONFIRMAR: plazo del autolimpiado]`

En estos casos habría que observar qué carpetas son las que más especio ocupan para borrarlas lo antes posible. Esto se realiza con el siguiente comando, que lanzamos con `srun` para no cargar el nodo de acceso:

```bash
cd "$SCRATCH_DIR/ANALYSIS"
srun --partition=test --cpus-per-task=1 --mem=1G --time=00:10:00 du -sh ./*
```

Observamos (ejemplo orientativo):

```bash
4.0K    ./00-reads
81G     ./08-scientific-workflows-nextflow
78G     ./09-use-cases
40K     ./07-scripting-and-parallelization
0       ./samples_id.txt
```

La primera columna es el espacio (en K, M o G) que ocupa un archivo o carpeta y la segunda es el nombre del archivo o carpeta. Es este ejemplo concreto tendríamos que revisar las carpetas `./08-scientific-workflows-nextflow` y `./09-use-cases` para ver si alguno de los archivos que tienen dentro se puede borrar (normalmente `work/`). Esto solo en el caso de que siga necesitando computar con estos archivos; si no, habría que copiar la carpeta a una unidad de almacenamiento a largo plazo (`/data-ciber`, con `srun rsync`, como verás en el ejercicio 6) y borrarlo de `/scratch/infec/hpccourse`.

Recomendaciones:

- Siempre que hayamos terminado un análisis, eliminar las carpetas temporales (work, tmp...)
- Evitar almacenar archivos grandes redundantes (.bam, .sorted.bam, .sorted.trimmed.bam...)
- Siempre que hayamos terminado con una carpeta, copiarla a una unidad de almacenamiento a largo plazo.

#### 5. Permisos y grupo en las distintas particiones

El área `/scratch` está pensada para E/S rápida en los nodos de cómputo. En muchos clústeres se monta como solo lectura en el nodo de acceso (login), pero **en el HPC-CIBER sí puedes escribir en `/scratch` desde `login01`**. Eso no quiere decir que se pueda lanzar trabajo desde ahí: en el nodo de acceso solo se hacen comprobaciones pequeñas como las de este ejercicio, y los análisis y las copias grandes van siempre con `srun` o `sbatch`.

Cada proyecto es un grupo. El del curso es `hpccourse` y da acceso a `/data-ciber/infec/hpccourse` y a `/scratch/infec/hpccourse`. Comprobemos los permisos:

1. Tu grupo y los permisos de las carpetas del proyecto, desde el nodo de acceso (login):

```bash
groups
ls -ld /data-ciber/infec/hpccourse /scratch/infec/hpccourse /data-ciber/infec/hpccourse/common
```

Observamos que entre tus grupos aparece `hpccourse` y que las carpetas del proyecto pertenecen a ese grupo. `[CONFIRMAR: salida real de groups y de ls -ld (propietario, grupo y permisos de las tres carpetas)]`

2. Escritura en `/scratch` desde el nodo de acceso (login), con un fichero vacío:

```bash
cd /scratch/infec/hpccourse
touch test_file_${USER}.txt
ls -l test_file_${USER}.txt
```

Observamos que el fichero se crea correctamente. `[CONFIRMAR: que los alumnos pueden crear ficheros directamente en /scratch/infec/hpccourse y no solo dentro de su carpeta]`

3. Escritura desde un nodo de cómputo (sesión interactiva):

```bash
srun --partition=test --cpus-per-task=2 --mem=2G --time=00:30:00 --pty bash -l
hostname
cd /scratch/infec/hpccourse
ls -l test_file_${USER}.txt
touch test_file_${USER}_cn.txt
ls -l test_file_${USER}_cn.txt
```

Observamos que desde el nodo de cómputo ves el mismo fichero (es el mismo `/scratch`) y que también puedes crear otros.

4. La carpeta común del curso es de solo lectura para los alumnos:

```bash
touch /data-ciber/infec/hpccourse/common/test_file_${USER}.txt
```

Observamos un error de permisos:

```bash
touch: cannot touch '/data-ciber/infec/hpccourse/common/test_file_alumno00.txt': Permission denied
```

`[CONFIRMAR: mensaje exacto (Permission denied o Read-only file system)]`

Para dejarlo limpio, borramos los ficheros y salimos del nodo de cómputo:

```bash
rm -f /scratch/infec/hpccourse/test_file_${USER}.txt /scratch/infec/hpccourse/test_file_${USER}_cn.txt
exit
```

Recomendaciones:

- Trabajar en `/scratch` con `srun`/`sbatch` (nodos de cómputo), aunque desde login se pueda escribir.
- Si lanzas trabajos por lotes, usa `--chdir /scratch/infec/hpccourse` y rutas absolutas o relativas a esa carpeta.
- No uses `/scratch` como almacenamiento a largo plazo; limpia archivos temporales al terminar.

#### 6. Gestión de ficheros

En este ejercicio vamos a crear scripts y alias reutilizables para trabajar de forma cómoda y segura con `/scratch/infec/hpccourse` y `/data-ciber/infec/hpccourse`.

Los scripts de esta práctica (`hpc_cp.sh`, `nextflow.config` y `fastp.sbatch`) los copias de la carpeta del docente a tu `ANALYSIS`, con `srun rsync` desde el nodo de acceso (usa las variables del ejercicio 4):

```bash
mkdir -p "$ANALYSIS_DIR/09-use-cases/logs"
srun --partition=test --cpus-per-task=1 --mem=1G --time=00:10:00 \
  rsync -avh \
  "$TEMPLATE_ANALYSIS_DIR/09-use-cases/" \
  "$ANALYSIS_DIR/09-use-cases/"
ls -1 "$ANALYSIS_DIR/09-use-cases/"
```

Léelo por partes:

| Parte | Qué hace |
|---|---|
| `srun` | Pide a Slurm un hueco en un nodo de cómputo y ejecuta allí lo que va detrás. Mientras dura, tu terminal espera. Así la copia no carga `login01`. |
| `--partition=test` | En qué partición (la de las prácticas). |
| `--cpus-per-task=1 --mem=1G` | Una copia no necesita más: 1 CPU y 1 GB. |
| `--time=00:10:00` | Como mucho 10 minutos. Si se pasa, Slurm la corta. |
| `\` | Solo parte la línea en dos para que se lea mejor. |
| `rsync -avh` | Copia en modo archivo (`-a`: entra en subcarpetas y conserva fechas, permisos y enlaces simbólicos), mostrando qué copia (`-v`) con tamaños legibles (`-h`). |
| `"$TEMPLATE_ANALYSIS_DIR/09-use-cases/"` | Origen: la carpeta del docente. **La barra final importa:** copia el *contenido* de la carpeta. |
| `"$ANALYSIS_DIR/09-use-cases/"` | Destino: tu carpeta de la práctica en `/data-ciber`. |

Después instala el script en tu `~/bin` (son ficheros pequeños de configuración personal) y ponlo en el `PATH`:

```bash
mkdir -p ~/bin && cp "$ANALYSIS_DIR/09-use-cases/hpc_cp.sh" ~/bin/ && chmod +x ~/bin/hpc_cp.sh
grep -q 'HOME/bin' ~/.bashrc || echo 'export PATH="$HOME/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

`[CONFIRMAR: que ~/bin está en el PATH por defecto]`

Como alternativa, si el docente no puede dejar la carpeta, puedes subir los scripts desde tu máquina local (con el cliente Zscaler activo):

```bash
ssh <usuario>@<IP acabada en .10> 'mkdir -p ~/bin'
scp *.sh <usuario>@<IP acabada en .10>:/hpcciber/home/<usuario>/bin/
```

O arrastrarlos con el panel SFTP de MobaXterm a la carpeta `bin` de tu home.

Scripts y alias propuestos (guardar en `~/bin` o añadir a `~/.bashrc`):

- Script `hpc_cp.sh`: copiar entre scratch y data con rsync (vía srun)

  Usa el script proporcionado en este enlace: <a href="./hpc_cp.sh" target="_blank">exercises/09_usecase_issues/hpc_cp.sh</a> (ya lo has instalado arriba).

  Uso:

  ```bash
  hpc_cp.sh [scratch->data|data->scratch] <ruta_relativa> [--dry-run] \
            [--data-base /data-ciber/infec/hpccourse] \
            [--scratch-base /scratch/infec/hpccourse]
  ```

  Notas:
  - Ejecuta `rsync` mediante `srun` en un nodo de cómputo (así no carga el nodo de acceso). Es el mismo `srun rsync -avh ORIGEN/ DESTINO/` que acabas de ver explicado.
  - La ruta relativa no puede estar vacía ni ser `.`.
  - Crea el directorio destino en el nodo de cómputo antes de sincronizar.
  - Siempre lanza el script desde el NODO DE ACCESO.
  - No copia a `/scratch` los entornos personales de la práctica 6 (`ANALYSIS/06-software-management/micromamba/` y `bioenv/`): se quedan en `/data-ciber`.
  - En `scratch->data` tampoco copia por defecto lo temporal: `work/`, `.nextflow*`, `apptainer_*/` (cachés de imágenes) y `TMP/`.

  Ejemplos:
  - `hpc_cp.sh "scratch->data" ${COURSE_NAME}/` copia `/scratch/infec/hpccourse/${COURSE_NAME}/` a `/data-ciber/infec/hpccourse/${COURSE_NAME}/`.
  - `hpc_cp.sh "data->scratch" ${COURSE_NAME}/ --dry-run` simula copiar `/data-ciber/infec/hpccourse/${COURSE_NAME}/` a `/scratch/infec/hpccourse/${COURSE_NAME}/`.

- Alias para colas: `sq` (squeue) y `si` (sinfo)

  Añadir al final de `~/.bashrc` y recargar con `source ~/.bashrc`:

  ```bash
  # Formatos "completos" usados en la práctica
  alias sq='squeue -o "%7i %75j %8T %10u %5a %10P %8Q %5D %11l %8M %7C %7m %R" -u $USER'
  alias si='sinfo  -o "%20P %5D %14F %8z %10m %10d %11l %16f %N"'
  ```

- Función `scratch()`: abre sesión interactiva ya colocada en `/scratch/infec/hpccourse`

  Añadir al final de `~/.bashrc` y recargar con `source ~/.bashrc`:

  ```bash
  # Elimina el alias anterior, si estaba definido, antes de crear la función.
  unalias scratch 2>/dev/null
  scratch() {
    srun --partition=test \
         --time=00:30:00 \
         --cpus-per-task=2 \
         --mem=4G \
         --chdir /scratch/infec/hpccourse \
         --pty bash -l
  }
  ```

  Ejecuta `scratch` desde el nodo de acceso. Cuando se asigne el recurso, aparecerá
  un nuevo prompt: la sesión interactiva ya está abierta y espera tus comandos.
  Comprueba el nodo y el directorio con `hostname` y `pwd`; este último debe mostrar
  `/scratch/infec/hpccourse`. Usa `exit` para volver al nodo de acceso.

  Si al pegar la función aparece un prompt `>` y no se ejecuta nada, Bash está
  esperando que cierres una comilla, una llave o un comando incompleto. Pulsa
  `Ctrl+C`, vuelve a pegar el bloque completo (sin las líneas de triple acento
  del Markdown) y recarga con `source ~/.bashrc`. Puedes comprobar la sintaxis
  antes de recargar con `bash -n ~/.bashrc` y la definición cargada con `type scratch`.

- Limpieza manual de `/scratch` (sin scripts)

  `/scratch` es para calcular, no para guardar. En el HPC-CIBER se aplicará una política de autolimpiado (aún no hay plazo definido), pero lo correcto es no esperar a ella: al terminar un análisis, guarda lo que vale en `/data-ciber` y borra el resto. La forma óptima, de menos a más destructiva:

  1. **Mira qué ocupa más**, desde un nodo de cómputo:

     ```bash
     srun --partition=test --mem=1G --time=00:10:00 du -sh "$SCRATCH_DIR"/* | sort -h
     ```

  2. **Localiza lo antiguo y lo temporal** (directorios `work/` de Nextflow, `tmp*`, ficheros sin tocar en más de 7 días):

     ```bash
     srun --partition=test --mem=1G --time=00:10:00 \
       find "$SCRATCH_DIR" -maxdepth 3 -type d \( -name 'work' -o -name 'tmp*' \) -user "$USER"
     srun --partition=test --mem=1G --time=00:10:00 \
       find "$SCRATCH_DIR" -type f -mtime +7 -user "$USER" | head
     ```

  3. **Guarda primero los resultados en `/data-ciber`**, simulando antes con `-n` (*dry-run*) para ver qué se copiaría:

     ```bash
     srun --partition=test --mem=1G --time=00:10:00 \
       rsync -avhn --exclude='work/' --exclude='.nextflow*' "$SCRATCH_DIR/ANALYSIS/" "$DATA_DIR/ANALYSIS/"
     # si la lista es la esperada, repite sin -n
     ```

  4. **Borra solo lo que ya está a salvo**, nunca con comodines a ciegas y siempre dentro de tu carpeta:

     ```bash
     srun --partition=test --mem=1G --time=00:10:00 rm -rf "$SCRATCH_DIR/ANALYSIS/09-use-cases/work"
     srun --partition=test --mem=1G --time=00:10:00 du -sh "$SCRATCH_DIR"
     ```

  Reglas: comprueba la ruta con `echo` antes de un `rm -rf`, usa siempre variables entre comillas (`"$SCRATCH_DIR/..."`) para que una variable vacía no acabe borrando en `/`, y no borres nada que no sea tuyo.

- Plantilla mínima de job SLURM (batch)

  Guardar como `job.slurm` en tu proyecto y ajustar recursos según necesidad. La carpeta de `--chdir` y la de `logs/` tienen que existir **antes** de enviar el trabajo:

  ```bash
  mkdir -p "$SCRATCH_DIR/logs"
  ```

  ```bash
  #!/usr/bin/env bash
  #SBATCH --job-name=EJEMPLO
  #SBATCH --partition=test
  #SBATCH --time=00:30:00
  #SBATCH --cpus-per-task=2
  #SBATCH --mem=4G
  # Ruta completa de tu carpeta del curso en /scratch (sustituye <AAAAMMDD> y <usuario>)
  #SBATCH --chdir=/scratch/infec/hpccourse/<AAAAMMDD>_HPC-COURSE_<usuario>
  #SBATCH --output=logs/%x.%j.log

  set -euo pipefail
  echo "Nodo: $(hostname)"; date

  # Cargar módulos si procede
  # module load apptainer

  # Trabajo principal
  srun bash -lc 'echo "Hola SLURM"; sleep 10'
  ```

Recomendaciones:

- Usar rutas consistentes entre scratch y data para facilitar sincronización.
- Mantener `logs/` en data y solo temporales/pesados en scratch.
- Automatizar con `rsync` y revisar siempre en modo `--dry-run` antes de borrar.

#### 7. Lanzar un pipeline de Nextflow en un caso real: Ejecución, revisión e interpretación

Vamos a hacer un análisis real de un workflow en bioinformática automatizado con Nextflow y listo para ser utilizado en la infraestructura HPC. Este pipeline se llama [nf-core/bacass](https://nf-co.re/bacass/2.4.0), y realiza un control de calidad, ensamblado y anotación de genomas con multitud de herramientas.

- Crear la carpeta de trabajo
- Preparar los archivos necesarios
- Ejecutar el pipeline
- Revisar los logs y resultados
- Revisar la carpeta `work`

El software se carga con módulos, como en la práctica 8: el script hace `module load Nextflow` y `module load apptainer` y llama a `nextflow` a secas. Las herramientas de cada paso las ejecuta Apptainer dentro de contenedores, con la caché de imágenes en `/scratch`, no en el home. `[CONFIRMAR: nombre y versión de los módulos Nextflow y apptainer instalados con EasyBuild]`

> **Demo del profesor:** si la partición `test` está saturada o los módulos `Nextflow`/`apptainer` no están disponibles, el docente lanza en pantalla los apartados 1 y 3 y el alumnado explora los resultados y responde a las preguntas. `[CONFIRMAR: ruta y permisos de lectura de la ejecución del docente]`

1. Quickstart con perfil de testing (sin samplesheet)

nf-core/bacass incluye un perfil de testing (`-profile test`) que trae datos de prueba y parámetros mínimos preconfigurados dentro del propio pipeline. Con este perfil NO necesitas pasar `--input` ni otros parámetros de entrada; es ideal para verificar que Nextflow está bien configurado en tu cuenta.

- Nos movemos a la carpeta de trabajo del curso (con las variables del ejercicio 4; si has abierto otra terminal, vuelve a definirlas). Ya recibiste `09-use-cases` con `nextflow.config` en el ejercicio 6:

```bash
cd "$ANALYSIS_DIR/09-use-cases"
ls
```

- Script sbatch de ejemplo (solo controlador; las tareas pesadas las lanza Nextflow a Slurm). Crea un script `bacass_test.sbatch` y copia el contenido:

```bash
#!/bin/bash
#SBATCH --job-name=nf_bacass_test
# You need to modify the --chdir below: ruta completa de tu ANALYSIS en /scratch, según tu usuario y fecha
#SBATCH --chdir=/scratch/infec/hpccourse/<AAAAMMDD>_HPC-COURSE_<usuario>/ANALYSIS/09-use-cases
#SBATCH --partition=test
#SBATCH --time=12:00:00
#SBATCH --cpus-per-task=1
#SBATCH --mem=2G
#SBATCH --output=logs/%x-%j.logs

module purge
module load Nextflow    # [CONFIRMAR: nombre y versión del módulo instalado con EasyBuild]
module load apptainer   # [CONFIRMAR: módulo o instalación de sistema]
# Apptainer ejecuta los contenedores de cada tarea; su caché va a /scratch, no al home.
export APPTAINER_CACHEDIR="$PWD/apptainer_cache"
# Limita la memoria de la JVM del controlador (el job tiene solo 2G)
export NXF_OPTS='-Xms256m -Xmx1g'

mkdir -p 01-nextflow-bacass-results-test
nextflow run nf-core/bacass \
  -r 2.7.0 \
  -profile test,apptainer \
  -c nextflow.config \
  --outdir 01-nextflow-bacass-results-test \
  -resume
```

> El perfil `test` trae un dataset diminuto embebido en el pipeline (o referenciado desde su repositorio) y valores por defecto adecuados para comprobar que todo funciona en Slurm. `[CONFIRMAR: que nf-core/bacass 2.6.1 existe y funciona con la versión de Nextflow del módulo; la práctica 8 usa -r dev para el docente]`

- El fichero <a href="./nextflow.config" target="_blank">`nextflow.config`</a> de esta práctica ya está en tu directorio de trabajo (lo recibiste en el ejercicio 6). Revísalo con `more nextflow.config`.

- Sincronizamos a `/scratch`. Es la misma forma de copiar que en el ejercicio 6 (`srun rsync -avh ORIGEN/ DESTINO/`), desde el nodo de acceso:

```bash
srun --partition=test --cpus-per-task=1 --mem=1G --time=00:10:00 \
  rsync -avh \
  --exclude='ANALYSIS/06-software-management/micromamba/' \
  --exclude='ANALYSIS/06-software-management/bioenv/' \
  "$DATA_DIR/" "$SCRATCH_DIR/"
```

Lo nuevo respecto a la copia anterior:

| Parte | Qué hace |
|---|---|
| `--exclude='ANALYSIS/06-software-management/micromamba/'` y `--exclude='ANALYSIS/06-software-management/bioenv/'` | No copian a `/scratch` los entornos personales de la práctica 6: se quedan en `/data-ciber`, donde sobra espacio. |
| `"$DATA_DIR/"` | Tu carpeta en `/data-ciber`. **La barra final importa:** copia el *contenido* de la carpeta. |
| `"$SCRATCH_DIR/"` | Su espejo en `/scratch`. |

Es equivalente a `hpc_cp.sh "data->scratch" ${COURSE_NAME}` del ejercicio anterior.

- Nos movemos a scratch y lanzamos el trabajo.

```bash
cd "$SCRATCH_DIR/ANALYSIS/09-use-cases"
sbatch ./bacass_test.sbatch
```

- Comprobamos el estado del trabajo, los logs y los output para comprobar si ha fallado o no. Si ha fallado interpretamos los logs para ver el problema. Si ni siquiera aparecen logs, todo apunta a un error de paths en chdir o en el path a los logs. O que no esté copiado correctamente a scratch.

2. Crear `samplesheet.csv` (tus propios datos)

Si quieres ejecutar el pipeline con tus datos, bacass espera un `samplesheet.csv` con esta estructura mínima (una muestra por fila). Este apartado es solo para ver el formato (con las muestras del curso): no lo lances, el apartado 3 lo genera y lo ejecuta:

```bash
cat > samplesheet.csv <<CSV
ID,R1,R2,LongFastQ,Fast5,GenomeSize
ERR2261314,${SCRATCH_DIR}/ANALYSIS/00-reads/ERR2261314_R1.fastq.gz,${SCRATCH_DIR}/ANALYSIS/00-reads/ERR2261314_R2.fastq.gz,NA,NA,NA
ERR2261315,${SCRATCH_DIR}/ANALYSIS/00-reads/ERR2261315_R1.fastq.gz,${SCRATCH_DIR}/ANALYSIS/00-reads/ERR2261315_R2.fastq.gz,NA,NA,NA
CSV
```

> Cada fila muestra la información de una muestra.

3. Generar `samplesheet.csv` a partir de `samples_id.txt` y `00-reads/`

> **Demo del profesor:** igual que en el apartado 1, si `test` está saturada o faltan los módulos, este apartado lo lanza el docente.

Durante una sesión previa hemos generado `ANALYSIS/samples_id.txt` (una ID por línea) y has dejado los FASTQ en `ANALYSIS/00-reads/` con el patrón `<ID>_R1.fastq.gz` y `<ID>_R2.fastq.gz`, puedes crear el `samplesheet.csv` automáticamente:

```bash
# Muevete a un nodo de computo a scratch (las variables del ejercicio 4 se heredan)
scratch
cd "$SCRATCH_DIR/ANALYSIS/09-use-cases"
# Crea el fichero samplesheet.csv
awk -v R="$SCRATCH_DIR/ANALYSIS/00-reads" \
  'BEGIN{print "ID,R1,R2,LongFastQ,Fast5,GenomeSize"} \
   {printf "%s,%s/%s_R1.fastq.gz,%s/%s_R2.fastq.gz,NA,NA,NA\n", $0,R,$0,R,$0}' \
  "$SCRATCH_DIR/ANALYSIS/samples_id.txt" > samplesheet.csv
# Sal del nodo de computo
exit
```

> Comprueba que todos los ficheros existen (`ls -1 /scratch/.../00-reads/<ID>_R[12].fastq.gz`). Si alguna muestra no tiene R2 (lecturas simples), ajusta la línea correspondiente dejando `R2` vacío o consulta la documentación del pipeline para el formato single-end.

- Reutiliza `nextflow.config` y lanza bacass con tu samplesheet

Crea el script sbatch master que controlará la ejecución de nextflow. Llamaremos a este script `nextflow_bacass.sbatch`. Lo escribimos en tu carpeta de `/data-ciber` (el heredoc va **sin comillas** para que `${SCRATCH_DIR}` se sustituya por tu ruta; el resto de variables llevan `\` para que se evalúen al ejecutarse el trabajo) y lo sincronizamos a `/scratch`:

```bash
cat > "$ANALYSIS_DIR/09-use-cases/nextflow_bacass.sbatch" <<SBATCH
#!/bin/bash
#SBATCH --job-name=nf_bacass
#SBATCH --chdir=${SCRATCH_DIR}/ANALYSIS/09-use-cases
#SBATCH --partition=test
#SBATCH --time=12:00:00
#SBATCH --cpus-per-task=1
#SBATCH --mem=2G
#SBATCH --output=logs/%x-%j.logs

module purge
module load Nextflow    # [CONFIRMAR: nombre y versión del módulo instalado con EasyBuild]
module load apptainer   # [CONFIRMAR: módulo o instalación de sistema]
export APPTAINER_CACHEDIR="\$PWD/apptainer_cache"
export NXF_OPTS='-Xms256m -Xmx1g'

mkdir -p 02-nextflow-bacass-results
nextflow run nf-core/bacass \\
  -r 2.7.0 \\
  -profile apptainer \\
  -c nextflow.config \\
  --input samplesheet.csv \\
  --outdir 02-nextflow-bacass-results \\
  -resume
SBATCH

srun --partition=test --cpus-per-task=1 --mem=1G --time=00:10:00 \
  rsync -avh \
  "$ANALYSIS_DIR/09-use-cases/" \
  "$SCRATCH_DIR/ANALYSIS/09-use-cases/"

cd "$SCRATCH_DIR/ANALYSIS/09-use-cases"
sbatch nextflow_bacass.sbatch
```

> **Tip**: muchos pipelines nf-core aceptan `--input` (o `--samplesheet` según release). Verifica con `-help`.

**Monitorea:**

```bash
squeue --me -o "%.18i %.10P %.40j %.2t %.10M %.6D %R"
tail -f logs/nf_bacass-<JOBID>.logs
```

**Salidas esperables:**

- `02-nextflow-bacass-results/` con ensamblados, anotación y **MultiQC**.
- `02-nextflow-bacass-results/pipeline_info/`.

**PREGUNTAS:**

- Explora `02-nextflow-bacass-results/pipeline_info/`: ¿qué **etapa** fue la más lenta?
- Vuelve a lanzar con `-resume`: ¿qué etapas **se saltan** y cuáles se re-ejecutan?

5. Ajustar recursos “por proceso” (sin tocar el pipeline)

Puedes subir/bajar recursos con **`withName:`** en `nextflow.config` sin editar el pipeline:

```groovy
process {
  withName: FASTQC {
    cpus   = 2
    memory = '3 GB'
    time   = '30m'
  }
  withName: SPADES {
    cpus   = 8
    memory = '64 GB'
    time   = '12h'
  }
}
```

Cuando termines, conserva en `/data-ciber` los resultados que quieras guardar (sin `work/`, `.nextflow/` ni las cachés de imágenes) y borra después `work/` de `/scratch`. Las dos cosas con `srun`, no en `login01`:

```bash
srun --partition=test --cpus-per-task=1 --mem=1G --time=00:10:00 \
  rsync -avh \
  --exclude='work/' --exclude='.nextflow*' \
  --exclude='apptainer_cache/' --exclude='apptainer_images/' \
  "$SCRATCH_DIR/ANALYSIS/09-use-cases/" \
  "$ANALYSIS_DIR/09-use-cases/"

srun --partition=test --cpus-per-task=1 --mem=1G --time=00:10:00 \
  rm -rf "$SCRATCH_DIR/ANALYSIS/09-use-cases/work" "$SCRATCH_DIR/ANALYSIS/09-use-cases/.nextflow"
```

#### 8. BONUS: Caso práctico: Descarga con nf-core/fetchngs y preprocesamiento con fastp

Objetivo: descargar tres runs SRA con `nf-core/fetchngs` (ERR2261314, ERR2261315, ERR2261318) dentro de `RAW/`, preparar `00-reads/` y ejecutar `fastp` usando solo Apptainer.

> **Demo del profesor.** En clase, el docente hace este ejercicio en pantalla y el alumnado sigue los pasos y revisa los logs y resultados. Después, cada alumno puede repetirlo **en diferido**, a su ritmo, con estas mismas instrucciones.

Antes de empezar, define la carpeta de este ejercicio (**las variables `export` se pierden al abrir otra terminal**; la fecha es la de hoy, cambia `$(date +%Y%m%d)` por la fecha de la carpeta si trabajas en otro día):

```bash
export FASTP_NAME="$(date +%Y%m%d)_HPC-COURSE-FASTP_${USER}"
export FASTP_DATA="/data-ciber/infec/hpccourse/${FASTP_NAME}"
export FASTP_SCRATCH="/scratch/infec/hpccourse/${FASTP_NAME}"
```

1. Preparación: nf-core/tools (entorno común de micromamba) y contenedores en `/scratch`

El pipeline y las imágenes de contenedores pesan: van a `/scratch`, no a tu home. Primero crea las carpetas y abre una sesión interactiva en `test`. No hace falta crear ningún entorno: el docente ha dejado `nf-core/tools` instalado en el **entorno común del curso** `nf-core`, en `/data-ciber/infec/hpccourse/common/envs/nf-core`, y solo tienes que activarlo, como aprendiste en la práctica 6:

```bash
# Directorios en scratch para código y contenedores
mkdir -p "$FASTP_SCRATCH/TMP/nfcore" "$FASTP_SCRATCH/TMP/apptainer_cache"

# Sesión interactiva en un nodo de cómputo
srun --partition=test --cpus-per-task=4 --mem=16G --time=02:00:00 --pty bash -l
```

Y ya dentro del nodo de cómputo (las variables se heredan):

```bash
# Activa el entorno común con nf-core/tools (solo lectura; no se instala nada)
micromamba activate /data-ciber/infec/hpccourse/common/envs/nf-core
nf-core --version

# Exporta la caché de imágenes de contenedores para Nextflow (Apptainer)
export NXF_APPTAINER_CACHEDIR="$FASTP_SCRATCH/TMP/apptainer_cache"
export APPTAINER_CACHEDIR="$FASTP_SCRATCH/TMP/apptainer_cache"
# nf-core/tools lee el nombre antiguo de la variable
export NXF_SINGULARITY_CACHEDIR="$NXF_APPTAINER_CACHEDIR"

# Descarga previa del pipeline y sus imágenes con nf-core/tools (dentro del entorno nf-core)
module load Nextflow    # [CONFIRMAR: nombre y versión del módulo]
module load apptainer   # [CONFIRMAR: módulo o instalación de sistema]
nf-core pipelines download nf-core/fetchngs \
  -r 1.13.0 \
  --container-system singularity \
  --container-cache-utilisation amend \
  --compress none \
  --force \
  --outdir "$FASTP_SCRATCH/TMP/nfcore/fetchngs"

# Comprueba el nombre de la carpeta que ha creado la descarga
ls "$FASTP_SCRATCH/TMP/nfcore/fetchngs"
exit
```

`[CONFIRMAR: que nf-core/tools funciona con Apptainer (--container-system singularity necesita el binario singularity o un alias a apptainer) y que lee NXF_SINGULARITY_CACHEDIR]`

1. Estructura de carpetas del proyecto

```bash
# Ruta base del ejercicio
cd /data-ciber/infec/hpccourse/
mkdir $FASTP_NAME
mkdir -p "$FASTP_NAME"/{RAW,ANALYSIS,TMP,RESULTS,DOC,REFERENCES}
mkdir -p "$FASTP_NAME/RAW/logs"
# Subestructura de análisis
mkdir -p "$FASTP_NAME/ANALYSIS"/{00-reads,01-fastp,logs}
mkdir -p "$FASTP_NAME/ANALYSIS/01-fastp/logs"
cd "$FASTP_NAME/RAW"
```

`[CONFIRMAR: que los alumnos pueden crear carpetas directamente en la raíz de /data-ciber/infec/hpccourse (y de /scratch/infec/hpccourse)]`

2. Preparar IDs y consultar documentación

- Documentación: lee los parámetros en <https://github.com/nf-core/fetchngs> (rama estable/dev según disponibilidad).
- Crea un fichero con los IDs SRA (uno por línea):

```bash
cat > sra_ids.csv << 'EOF'
ERR2261314
ERR2261315
ERR2261318
EOF
```

1. Copia o genera el fichero `nextflow.config` en la carpeta `DOC` (es el mismo que el de `09-use-cases`):

```bash
cat > ../DOC/nextflow.config << 'EOF'
// El gestor de contenedores que usaremos será Apptainer:
apptainer {
  enabled    = true
  autoMounts = true
}

process {
  executor      = 'slurm'      // Con este parámetro hacemos saber a Nextflow que ejecutará en Slurm
  queue         = 'test'       // Indica el nombre de la cola (partición)
  cpus          = 1            // CPUs por tarea
  memory        = '2 GB'       // Memoria por tarea
  time          = '1h'        // Límite por tarea
  errorStrategy = { task.exitStatus in [140,143,137,138,104,134,139] ? 'retry' : 'finish' }
  maxRetries    = 1
  maxErrors     = -1
  // Opcional: restringe nodos o añade flags del clúster
  // clusterOptions = '--nodelist=cn[01-10]'
}
EOF
```

4. Descargar datos con nf-core/fetchngs (a RAW/) via sbatch. El heredoc va **sin comillas** para que `$FASTP_SCRATCH` se sustituya por tu ruta completa:

```bash
cat > fetchngs.sbatch << SLURM
#!/usr/bin/env bash
#SBATCH --job-name=fetchngs
#SBATCH --chdir=${FASTP_SCRATCH}/RAW
#SBATCH --partition=test
#SBATCH --time=04:00:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=4G
#SBATCH --output=logs/logs_%x-%j.log

module purge
module load Nextflow    # [CONFIRMAR: nombre y versión del módulo]
module load apptainer   # [CONFIRMAR: módulo o instalación de sistema]
set -euo pipefail

# Usa caché de imágenes en /scratch
export NXF_APPTAINER_CACHEDIR="${FASTP_SCRATCH}/TMP/apptainer_cache"
export APPTAINER_CACHEDIR="${FASTP_SCRATCH}/TMP/apptainer_cache"
export NXF_OPTS='-Xms256m -Xmx1g'

# Ejecuta el pipeline descargado en /scratch/.../TMP/nfcore/fetchngs
# [CONFIRMAR: nombre de la subcarpeta creada por nf-core pipelines download (ls del paso 1)]
nextflow run "${FASTP_SCRATCH}/TMP/nfcore/fetchngs/1_13_0/main.nf" \\
  -profile apptainer \\
  -c ../DOC/nextflow.config \\
  --input sra_ids.csv \\
  --download_method sratools \\
  --outdir "${FASTP_SCRATCH}/RAW" \\
  -resume
SLURM
```

> El `sbatch` no necesita el entorno `nf-core`: `nextflow` viene del módulo. Si alguna vez un `sbatch` necesita un entorno de micromamba, basta con **lanzarlo desde una terminal con el entorno ya activado** (`micromamba activate …` y después `sbatch`): Slurm copia al trabajo las variables de esa terminal. Si quieres que el script no dependa de eso, añade dentro `eval "$(micromamba shell hook --shell bash)"` y `micromamba activate /data-ciber/infec/hpccourse/common/envs/<entorno>`.

4. Copiamos a scratch

```bash
hpc_cp.sh "data->scratch" "${FASTP_NAME}"
```

5. Lanzamos el pipeline (desde el nodo de acceso, con `sbatch`; no se envía desde dentro de una sesión de `srun`):

```bash
cd "$FASTP_SCRATCH/RAW"
sbatch fetchngs.sbatch
```

Realiza la monitorización del job y vigila los logs. Cuando termine, verifica que en `RAW/` tienes los FASTQ descargados y el `samplesheet.csv` generado por fetchngs (si aplica a tu versión), que te puede servir de referencia.

1. Preparar `ANALYSIS/00-reads/`

- Crea un `samples_id.txt`:

```bash
cd "$FASTP_SCRATCH/ANALYSIS"
cat > samples_id.txt << 'EOF'
ERR2261314
ERR2261315
ERR2261318
EOF

```

- Mira cómo se llaman los FASTQ descargados en `RAW/fastq` y ajusta los patrones si difieren:

```bash
ls "$FASTP_SCRATCH/RAW/fastq"
```

- Copia o enlaza los FASTQ de `RAW/` a `ANALYSIS/00-reads/`:

```bash
cd "$FASTP_SCRATCH/ANALYSIS/00-reads"
cat ../samples_id.txt | xargs -I % echo "ln -s ../../RAW/fastq/*_%_1.fastq.gz %_R1.fastq.gz" | bash
cat ../samples_id.txt | xargs -I % echo "ln -s ../../RAW/fastq/*_%_2.fastq.gz %_R2.fastq.gz" | bash
# Comprueba que los enlaces apuntan a ficheros que existen (sin "No such file")
ls -L -l
```

1. Crear un script de sbatch para ejecutar fastp en la carpeta 01-fastp. La imagen de Apptainer ya está en la carpeta común del curso, `/data-ciber/infec/hpccourse/common/images/fastp.sif` (la viste en la práctica de software management): no hace falta descargarla.

   Tienes un ejemplo en `fastp.sbatch` (lo recibiste en `09-use-cases` en el ejercicio 6). Cópialo a `01-fastp`:

   ```bash
   cd "$FASTP_SCRATCH/ANALYSIS/01-fastp"
   cp "$ANALYSIS_DIR/09-use-cases/fastp.sbatch" .
   mkdir -p logs
   ```

   Lánzalo desde el nodo de acceso (ya fuera del `srun`):

   ```bash
   sbatch --chdir="$PWD" fastp.sbatch
   ```

2. Comprobaciones y resultados

- Monitoriza los jobs: `sq -u $USER`

- Revisa logs (`01-fastp/logs/`).

Cuando termines, copia a `/data-ciber` lo que quieras conservar (sin lo temporal) y limpia `/scratch`:

```bash
srun --partition=test --cpus-per-task=1 --mem=1G --time=00:10:00 \
  rsync -avh \
  --exclude='work/' --exclude='.nextflow*' --exclude='TMP/' \
  "$FASTP_SCRATCH/" "$FASTP_DATA/"
```

`TMP/` (pipeline descargado y caché de imágenes) y `work/` no se guardan.
