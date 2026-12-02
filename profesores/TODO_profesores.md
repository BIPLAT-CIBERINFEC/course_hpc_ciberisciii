# Tareas de los profesores

Lista de lo que hay que dejar listo antes del curso y de lo que falta por confirmar en cada práctica. Se actualiza con cada sección adaptada.

> **Rutas.** La ruta oficial del curso es `/data-ciber/infec/hpccourse` (y `/scratch/infec/hpccourse`), que creará el administrador de sistemas unas semanas antes del curso. Mientras tanto, las pruebas se hacen en `/data-ciber/infec/biplat/hpccourse` y `/scratch/infec/biplat/hpccourse`.

## 1. Con el administrador de sistemas (UTIC de CIBER)

- [ ] Crear el proyecto del curso: `/data-ciber/infec/hpccourse` y `/scratch/infec/hpccourse`, con el grupo `hpccourse`.
- [ ] Si hay prácticas con alumnos: crear las cuentas `alumno00` … `alumnoNN`, cada una con contraseña del HPC y acceso temporal a Zscaler.
- [ ] **Permiso de lectura para todos los alumnos en la carpeta del profesor**, `/data-ciber/infec/hpccourse/<AAAAMMDD>_HPC-COURSE_profesor00`: de ahí copian los scripts de cada práctica (`ANALYSIS/<práctica>/`).
- [ ] Dar a todos los alumnos y profesores lectura y escritura en `/data-ciber/infec/hpccourse` y `/scratch/infec/hpccourse`.
- [ ] Confirmar que las cuentas del curso pueden usar la partición `test` (hoy `sacctmgr show assoc` no devuelve nada).
- [ ] GPU: los nodos `gpu01`–`gpu02` no están disponibles. ¿Lo estarán para el curso? ¿Tendrán acceso los alumnos a la partición `gpu`? ¿Está `nvidia-smi` en esos nodos?
- [ ] Nodos `cn07`–`cn10` y `fn01` aparecían `down*` el 24/11. ¿Estarán disponibles?
- [ ] **Instalar Apptainer como módulo** (`module load apptainer`; hoy no está: `which apptainer` no lo encuentra y solo hay `charliecloud/0.15`) (no hay Singularity ni Apptainer, ni como módulo ni en el sistema) en los nodos de cómputo. Hace falta para la práctica 6 (contenedores) y la 8 (Nextflow). Después, volver a lanzar `profesores/crear_entorno_comun.sh` para descargar las imágenes en `common/images`.
- [ ] **Instalar con EasyBuild los módulos de las prácticas 5 a 9**, que se usan con `module load` y el comando a secas: **FastQC** (prácticas 5, 7 y 9; versión de referencia 0.12.1-Java-11), **MultiQC** (7), **SPAdes** (7), **Nextflow** en una versión actualizada (la estable más reciente), con su Java (8) y lo que pida la 9. Pasarle al administrador los nombres y versiones que se usarán en los scripts.
- [ ] Que los alumnos puedan **crear carpetas en la raíz** de `/data-ciber/infec/hpccourse` y `/scratch/infec/hpccourse` (la práctica 9 crea `<AAAAMMDD>_HPC-COURSE-FASTP_<usuario>`), y `htop` en los nodos de cómputo.
- [ ] **Instalar RAxML con EasyBuild**, en su versión híbrida MPI + hilos (`raxmlHPC-HYBRID-AVX2`, la que usa `raxml_mpi.sbatch` de la práctica 7), compilada con la toolchain de `openmpi5/5.0.3` (`gompi`/`foss` o equivalente) y sus dependencias (GCC, OpenMPI). Hasta entonces, el ejercicio MPI de la práctica 7 es demo del profesor.
- [ ] ¿Admite el HPC-CIBER autenticación por clave SSH a través de Zscaler? (práctica 4, ejercicio 4)
- [ ] ¿Limita SLURM la memoria por trabajo (cgroups)? Afecta al ejemplo de memoria agotada de la práctica 5.

## 2. Preparación técnica (profesores)

- [ ] Recordar a los alumnos, en la práctica 5, que guarden sus variables del curso en `~/.bashrc` (`exercises/variables_del_curso.md`).
- [ ] **Avisar a los alumnos del autolimpiado de `/scratch`**: hoy no se aplica, pero se aplicará (plazo por confirmar). Lo que no estén usando, a `/data-ciber`.

- [ ] **Datos de prueba** en `<base>/datos_prueba`: los 10 FASTQ de [Zenodo 17207071](https://zenodo.org/records/17207071), de solo lectura. Desde un nodo de cómputo (sí tienen internet):
  ```bash
  srun --partition=test --mem=1G --time=00:30:00 bash -c '
    mkdir -p /data-ciber/infec/hpccourse/datos_prueba && cd /data-ciber/infec/hpccourse/datos_prueba
    for f in ERR2261314_1 ERR2261314_2 ERR2261315_1 ERR2261315_2 ERR2261318_1 ERR2261318_2 virus1_R1 virus1_R2 virus2_R1 virus2_R2; do
      wget -c -O "$f.fastq.gz" "https://zenodo.org/api/records/17207071/files/$f.fastq.gz/content"
    done
    md5sum *.fastq.gz > md5sum.md5'
  chmod -R a-w /data-ciber/infec/hpccourse/datos_prueba
  ```
- [ ] Copiar también a `datos_prueba` el fichero de la práctica de Linux `microarray_adenoma_hk69.csv` (por si el nodo de acceso no tiene internet).
- [ ] **micromamba y entorno común del curso.** Una vez, en un nodo de cómputo:
  ```bash
  # pruebas: CURSO_BASE=/data-ciber/infec/biplat/hpccourse
  srun --partition=test --cpus-per-task=4 --mem=8G --time=01:00:00 \
    bash profesores/crear_entorno_comun.sh
  ```
  Crea la carpeta común del curso, `<base>/common`, que los alumnos solo leen: micromamba en `common/bin/micromamba`, el entorno en `common/envs/curso_hpc` y las imágenes de Apptainer en `common/images` (por ahora `fastp.sif`). Todo queda protegido contra escritura. El entorno común es para la **práctica 6** (aprender a usar entornos de micromamba); en las prácticas de análisis (5, 7, 8 y 9) el software se carga con módulos de EasyBuild. Paquetes ([curso_hpc.yml](curso_hpc.yml)):


  En la práctica 6 cada alumno crea además su propio entorno pequeño (en su home), para aprender a hacerlo.
- [ ] Comprobar como `alumno00` que se lee `common/` (`bin/micromamba`, `envs/curso_hpc`, `images/`) con `micromamba run -p`, `micromamba activate <ruta>` y `apptainer exec`.
- [ ] Ensayar con varios alumnos a la vez el `micromamba create` y el `pip install` de la práctica 6 (descargan de internet). Si va lento, pasar esa parte a demo.
- [ ] Comprobar el entorno común `nf-core` (práctica 9): `micromamba activate <base>/common/envs/nf-core && nf-core --version` (nf-core/tools 4.2.2).
- [ ] Práctica 9: bacass 2.7.0 y fetchngs 1.13.0 se hacen como **demo del profesor** (los alumnos pueden repetirlo en diferido). Probarlas antes en el HPC-CIBER y dejar `fastp.sif` en `common/images`.
- [ ] Probar el entorno: `micromamba run -p <base>/common/envs/curso_hpc fastqc --version` (y el resto) desde un nodo de cómputo.
- [ ] Carpeta de referencia del profesor (`<AAAAMMDD>_HPC-COURSE_profesor00`) con la estructura esperada al terminar las prácticas:
  ```
  <AAAAMMDD>_HPC-COURSE_profesor00
  ├── ANALYSIS
  │   ├── 00-reads                          enlaces a ../../RAW con nombres <muestra>_R1/_R2.fastq.gz
  │   ├── 01-fastqc                         informes FastQC + logs/
  │   ├── 06-software-management
  │   ├── 07-scripting-and-parallelization  scripts .sbatch + data/raxml_demo.phy
  │   ├── 08-scientific-workflows-nextflow
  │   └── samples_id.txt
  ├── DOC
  ├── RAW                                   FASTQ originales + md5sum.md5
  ├── REFERENCES
  ├── RESULTS
  └── TMP
  ```
- [ ] En la carpeta del profesor (`<AAAAMMDD>_HPC-COURSE_profesor00/ANALYSIS`), una subcarpeta por práctica con sus scripts, legible por los alumnos: `07-scripting-and-parallelization` (los 7 `.sbatch`, `samples_id.txt` y `data/raxml_demo.phy`) y `08-scientific-workflows-nextflow`. Cada práctica copia solo la suya.
- [ ] Práctica 7: comprobar que SPAdes del entorno común arranca con `--threads 16` y `--mem` en GB, y ensayar `raxml_mpi.sbatch` (2 nodos × 4 procesos × 2 hilos, reparto 4+4 en `NodeList`) cuando esté RAxML. Si `test` no tiene 2 nodos libres a la vez, queda como demo.
- [ ] Descargar las imágenes de Apptainer de `nf-core/demo` 1.2.0 (y de `nf-core/bacass` para la demo del profesor) en `<base>/common/images`, cuando haya Apptainer: `nextflow.config` y `bacass_ciberhpc.config` usan esa carpeta como `cacheDir` y los alumnos no tienen permiso de escritura.
- [ ] Regenerar en el HPC-CIBER los `.html` de ejemplo de `08_handson_scientific_workflows_nextflow/nf_out_examples/` (hoy son del clúster de BU-ISCIII). Lo hace Daniel.
- [ ] Antes de la práctica 8, hacer `nextflow pull nf-core/demo -r 1.2.0` para no chocar con el límite de la API de GitHub al lanzarlo muchos alumnos a la vez.

## 3. Pendientes de confirmar en las prácticas

Cada uno aparece en la práctica como `[CONFIRMAR: …]`. Se resuelven al final, antes del curso.

| Práctica | Qué confirmar |
|---|---|
| 1 · Linux (`handson_linux2_FileProcessing.md`) | Salida a internet desde el nodo de acceso (`wget`) |
| 4 · Acceso (`handson_access.md`) | Formato real de `id` · permisos reales de las carpetas del proyecto · claves SSH a través de Zscaler · que el límite del PRA es 50 MB por fichero |
| 9 · Casos prácticos (`handson_usecase_issues1.md`) | Mensajes exactos de `srun` con 129 CPUs y con `--mem=5150000M` en `test` · límite de memoria por cgroups y mensaje de OOM con `--mem=300M` · política de salud (`drain`) con load average sostenido > 128 · `df -h` real en `login01` · salida de `groups` y `ls -ld` de las carpetas del curso y de `common` |
| 7 · Scripting (`handson_scripting_and_parallelization.md`) | FastQC 0.12.1 con un fichero que no existe termina `COMPLETED` (ExitCode 0) y `micromamba run` propaga los códigos de salida · mensaje exacto de `sbatch` con `--mem=2T` en `test` (el fat tiene 2.058.200 MB; 2T = 2.097.152 MB) y que lo rechaza al enviar · nombre del módulo de RAxML híbrido y si hace falta `gnu13` · que `mpirun` de `openmpi5/5.0.3` reparte procesos entre nodos dentro de un `sbatch` |
| 6 · Software (`handson_software_management.md`) | mensaje de `pip install` sin entorno (hay `/usr/bin/pip` en los nodos) y salida real de `pip list` · versión de micromamba en `common/bin` · que los alumnos pueden activar `common/envs/curso_hpc` y versiones de seqkit y FastQC · `R` fuera del PATH y salida de `module load R/4.2.1` · salidas de `module avail/spider openmpi` · mayúsculas en `module spider` · cómo se carga Apptainer · que las imágenes de `common/images` funcionan en los nodos |
| 5 · srun (`handson_srun.md`) | Mensaje de memoria agotada (cgroups) · salida real de `lscpu` en un nodo de cómputo · `nvidia-smi` y acceso a `gpu` · `sacct` activo y visible para el alumno · FastQC instalado en el entorno común |

## 4. Ya comprobado (25/11/2026)

- Memoria máxima de un nodo (fat, `fn01`): 2.058.200 MB (~2 TB). Particiones y CPUs como en las prácticas; `gpu` tiene `gpu:1` por nodo.
- No hay módulos de FastQC, MultiQC, SPAdes, RAxML, Nextflow, Java ni Singularity/Apptainer; sí `openmpi5/5.0.3`. Se usará Apptainer (decisión del 26/11).
- Disponibles: `seff`, `sstat`, `tree`, `watch`, `nano`, `less`, `man`, `rsync`, `md5sum`, `python3`, `curl`.
- Los nodos de cómputo tienen salida a internet (micromamba, conda, quay.io, depot de Galaxy, GitHub).
- No hay comando `quota`; `df` muestra el volumen compartido, no la cuota.
- En la ruta de pruebas (`/data-ciber/infec/biplat/hpccourse` y su espejo en `/scratch`) se pueden crear carpetas.
- Ficheros de más de 50 MB: por `scp` o `rsync`.
