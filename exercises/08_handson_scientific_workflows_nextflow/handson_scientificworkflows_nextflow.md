# Curso de iniciación al HPC-CIBER

BiPLAT-CIBERINFEC · adaptado del curso de BU-ISCIII

## Práctica 8: flujos científicos reproducibles con Nextflow y Slurm

En esta práctica ejecutarás `nf-core/demo` 1.2.0 con Nextflow. Nextflow organiza los pasos del análisis según sus datos de entrada y salida, y envía las tareas a Slurm. La opción `-resume` permite reutilizar las tareas ya completadas.

> Conéctate al nodo de acceso `login01` como en la práctica 4: consola del portal de Zscaler o `ssh <usuario>@<IP acabada en .10>` (MobaXterm o terminal con el cliente Zscaler), y ejecuta todo en el HPC.

> **Ojo:** el HPC-CIBER aplicará una política de autolimpiado de los ficheros inactivos de `/scratch`. Hoy no está activa, pero en esta práctica `work/` y la caché de imágenes viven en `/scratch`: no dejes ahí nada que no estés usando y conserva los resultados en `/data-ciber` (apartado 6). (aún no hay plazo definido)

El software de esta práctica se carga con módulos: el script hace `module load Nextflow` y `module load apptainer` y después llama a `nextflow`. Las herramientas de cada paso del pipeline las ejecuta Apptainer, dentro de contenedores.

## 1. Preparación

Reutiliza la carpeta creada en prácticas anteriores. Escribe la fecha que aparece en el nombre de tu carpeta (sustituye `<AAAAMMDD>` por esa fecha). Si ya guardaste tus variables en `~/.bashrc`, sáltate las cuatro líneas `export`. ¿No sabes qué es esto? Mira [variables del curso](../variables_del_curso.md).

```bash
export COURSE_NAME="<AAAAMMDD>_HPC-COURSE_${USER}"
export DATA_DIR="/data-ciber/infec/hpccourse/${COURSE_NAME}"
export SCRATCH_DIR="/scratch/infec/hpccourse/${COURSE_NAME}"
export ANALYSIS_DIR="${DATA_DIR}/ANALYSIS"

test -d "$DATA_DIR/RAW" || echo "Revisa la fecha de COURSE_NAME"

export TEMPLATE_ANALYSIS_DIR="/data-ciber/infec/hpccourse/<AAAAMMDD>_HPC-COURSE_profesor00/ANALYSIS"

# Crea la carpeta de la práctica 8 y recibe sus scripts del docente.
mkdir -p "$ANALYSIS_DIR/08-scientific-workflows-nextflow/logs"
srun --partition=test --cpus-per-task=1 --mem=1G --time=00:10:00 \
  rsync -avh \
  "$TEMPLATE_ANALYSIS_DIR/08-scientific-workflows-nextflow/" \
  "$ANALYSIS_DIR/08-scientific-workflows-nextflow/"
ls -1 "$ANALYSIS_DIR/08-scientific-workflows-nextflow/"
```

Como en la práctica 7, los scripts de esta práctica los copias de la carpeta del docente (las fechas de tu carpeta y de la del docente pueden no coincidir). Ahora sincroniza tu proyecto a `/scratch`, donde se realizará el análisis:

```bash
cd "$ANALYSIS_DIR/08-scientific-workflows-nextflow"

srun --partition=test --cpus-per-task=1 --mem=1G --time=00:10:00 \
  rsync -avh \
  --exclude='ANALYSIS/06-software-management/micromamba/' \
  --exclude='ANALYSIS/06-software-management/bioenv/' \
  "$DATA_DIR/" "$SCRATCH_DIR/"
```

Es la misma forma de copiar que en las prácticas anteriores (`srun rsync -avh ORIGEN/ DESTINO/`). Léelo por partes:

| Parte | Qué hace |
|---|---|
| `srun` | Pide a Slurm un hueco en un nodo de cómputo y ejecuta allí lo que va detrás. Mientras dura, tu terminal espera. Así la copia no carga `login01`. |
| `--partition=test` | En qué partición (la de las prácticas). |
| `--cpus-per-task=1 --mem=1G` | Una copia no necesita más: 1 CPU y 1 GB. |
| `--time=00:10:00` | Como mucho 10 minutos. Si se pasa, Slurm la corta. |
| `\` | Solo parte la línea en dos para que se lea mejor. |
| `rsync -avh` | Copia en modo archivo (`-a`: entra en subcarpetas y conserva fechas, permisos y enlaces simbólicos), mostrando qué copia (`-v`) con tamaños legibles (`-h`). |
| `--exclude='ANALYSIS/06-software-management/micromamba/'` y `--exclude='ANALYSIS/06-software-management/bioenv/'` | No copian a `/scratch` los entornos personales de la práctica 6: se quedan en `/data-ciber`, donde sobra espacio. |
| `"$DATA_DIR/"` | Tu carpeta en `/data-ciber`. **La barra final importa:** copia el *contenido* de la carpeta. |
| `"$SCRATCH_DIR/"` | Su espejo en `/scratch`. |

Nos movemos de `/data-ciber` a `/scratch`:
```bash
cd "$SCRATCH_DIR/ANALYSIS/08-scientific-workflows-nextflow"
pwd
```

## 2. Revisar y lanzar el pipeline

Explora primero la configuración y el script:

```bash
more nextflow.config
more nextflow_demo.sbatch
```

En `nextflow.config`, fíjate en tres cosas: `executor = 'slurm'` envía las tareas del pipeline a Slurm; `cpus`, `memory` y `time` son los recursos **por defecto** de esas tareas (nf-core los ajusta después por etiqueta de cada proceso y el perfil `test` los limita); `cacheDir` apunta a la carpeta común del curso, `/data-ciber/infec/hpccourse/common/images`, donde el docente ha dejado descargadas las imágenes de Apptainer del pipeline: así no las descarga cada alumno. `[CONFIRMAR: imágenes de nf-core/demo 1.2.0 descargadas en common/images]`

El SBatch es el controlador de Nextflow. Envíalo:

```bash
sbatch --chdir="$PWD" nextflow_demo.sbatch
```

Guarda el `JOBID` que devuelve `sbatch`.

> **Demo del profesor:** si la partición `test` está saturada, el docente lanza el pipeline en pantalla (apartados 2 y 3) y el alumnado explora su resultado (apartados 4 y 5). Lo mismo si `apptainer` no está disponible en los nodos de cómputo: el apartado 2 pasa a ser demo del profesor. `[CONFIRMAR: ruta y permisos de lectura de la ejecución del docente]`

## 3. Seguimiento

En otra terminal conectada a `login01` (otra pestaña de MobaXterm o, si usas la consola del portal de Zscaler, otra pestaña del portal), mientras el pipeline esté activo:

```bash
watch squeue --me
```

Verás el controlador `nf_demo` y, a medida que Nextflow las necesite, los trabajos que crea para cada proceso (con nombres que empiezan por `nf-`). Nextflow espera a que estén disponibles las entradas de un paso antes de enviar el siguiente.

El progreso de Nextflow se escribe en el log de salida del controlador. En la segunda terminal tienes que volver a definir las variables del apartado 1 y entrar en la carpeta de la práctica (`cd "$SCRATCH_DIR/ANALYSIS/08-scientific-workflows-nextflow"`) antes de usar la ruta relativa `logs/`:

```bash
tail -f "logs/nf_demo-<JOBID>.out"
```

Pulsa `Ctrl+C` para salir de `tail`; el pipeline seguirá ejecutándose. Los errores se escriben en `logs/nf_demo-<JOBID>.err`.

Cuando termine:

```bash
sacct -j <JOBID> -o JobID,JobName,State,Elapsed,MaxRSS,AllocCPUS,ExitCode
less "logs/nf_demo-<JOBID>.out"
less "logs/nf_demo-<JOBID>.err"
tail -n 50 .nextflow.log
```

`.nextflow.log` es el registro técnico de Nextflow: resulta útil si el log de Slurm no explica un problema.

## 4. Explorar los resultados

Nextflow crea tres ubicaciones importantes:

- `01-nextflow-demo-results/`: resultados finales publicados por el pipeline.
- `work/`: resultados intermedios, comandos y logs de cada tarea. No lo edites ni lo borres si vas a usar `-resume`.
- `.nextflow.log`: registro del motor Nextflow.

Explora los resultados finales:

```bash
tree 01-nextflow-demo-results
ls 01-nextflow-demo-results/multiqc
ls 01-nextflow-demo-results/pipeline_info
```

- `multiqc/multiqc_report.html` resume las métricas de calidad. Descárgalo a tu equipo desde una terminal **de tu ordenador** (con el cliente Zscaler activo), con la ruta de `/scratch`, y ábrelo en el navegador:

  ```bash
  scp <usuario>@<IP acabada en .10>:/scratch/infec/hpccourse/<AAAAMMDD>_HPC-COURSE_<usuario>/ANALYSIS/08-scientific-workflows-nextflow/01-nextflow-demo-results/multiqc/multiqc_report.html ./
  ```

  También sirve el panel SFTP de MobaXterm. La consola web del portal de Zscaler (opción 1) **no descarga ficheros**. `[CONFIRMAR: que se puede descargar directamente desde /scratch; si no, hacerlo después del apartado 6 desde /data-ciber]`
- `pipeline_info/` contiene informes de la ejecución: `execution_report_*.html`, `execution_timeline_*.html`, `pipeline_dag_*.html` y `execution_trace_*.txt`.

La traza es una tabla, con una fila por tarea:

```bash
less 01-nextflow-demo-results/pipeline_info/execution_trace_*.txt
```

Los HTML de `pipeline_info/` describen cómo se ejecutó el workflow; el informe de MultiQC describe los resultados de calidad de las lecturas.

Prueba a enviarlo una segunda vez:

```bash
sbatch --chdir="$PWD" nextflow_demo.sbatch
```

Espera a que termine el primer trabajo antes de enviar el segundo. Con los mismos datos, parámetros y directorio `work/`, Nextflow mostrará tareas `cached` y no las repetirá. Compruébalo (`<JOBID2>` es el identificador del segundo envío):

```bash
grep -ic cached "logs/nf_demo-<JOBID2>.out"
```

## 5. Preguntas

1. ¿Qué diferencia hay entre el `JOBID` del controlador `nf_demo` y los trabajos que aparecen después en `squeue`?
2. ¿Qué recursos solicitó una tarea? (Se ven en `execution_report_*.html`, en la tabla de recursos, o con `sacct` sobre el trabajo de esa tarea; el `execution_trace_*.txt` muestra lo que usó.) `[CONFIRMAR: dónde se ven los recursos solicitados en nf-core/demo 1.2.0]`
3. ¿Qué información consultarías en `work/` y cuál en `01-nextflow-demo-results/`?
4. ¿Por qué la segunda ejecución reutiliza tareas?

## 6. Conservar los resultados

Copia a `/data-ciber` los resultados que quieras conservar. No copies `work/` ni `.nextflow/` salvo que el docente lo indique:

```bash
srun --partition=test --cpus-per-task=1 --mem=1G --time=00:10:00 \
  rsync -avh \
    --exclude='work/' --exclude='.nextflow/' \
    "$SCRATCH_DIR/ANALYSIS/08-scientific-workflows-nextflow/" \
    "$DATA_DIR/ANALYSIS/08-scientific-workflows-nextflow/"
```
