# Variables del curso: tus rutas en cuatro palabras

En las prácticas verás comandos como `cd "$ANALYSIS_DIR"` o `rsync -avh "$DATA_DIR/" "$SCRATCH_DIR/"`. `$DATA_DIR` y compañía son **variables**: nombres cortos que guardan las rutas largas de tu proyecto. Las defines una vez y así puedes copiar y pegar los comandos de las prácticas sin tocarlos.

## 1. Qué es una variable

Una variable es un nombre que guarda un texto. Ya hay algunas definidas, por ejemplo tu usuario:

```bash
echo $USER          # imprime tu usuario, por ejemplo alumno00
echo "Hola, ${USER}"
```

- `NOMBRE=valor` crea una variable (**sin espacios** alrededor del `=`).
- `export NOMBRE=valor` la crea y además la pasa a los programas que lances desde esa terminal (por ejemplo, a `srun`).
- `$NOMBRE` o `${NOMBRE}` usa su valor. Las llaves sirven cuando va pegada a otro texto: `${USER}_datos`.

## 2. Las cuatro variables del curso

Primero mira cómo se llama tu carpeta del proyecto (la creaste en la práctica 4):

```bash
ls /data-ciber/infec/hpccourse/ | grep "$USER"
# 20270201_HPC-COURSE_alumno00   ← la fecha es la parte <AAAAMMDD>
```

Después define las variables, cambiando `<AAAAMMDD>` por esa fecha (solo los 8 números, sin `<` ni `>`):

```bash
export COURSE_NAME="<AAAAMMDD>_HPC-COURSE_${USER}"
export DATA_DIR="/data-ciber/infec/hpccourse/${COURSE_NAME}"
export SCRATCH_DIR="/scratch/infec/hpccourse/${COURSE_NAME}"
export ANALYSIS_DIR="${DATA_DIR}/ANALYSIS"
```

| Variable | Qué guarda |
|---|---|
| `COURSE_NAME` | El nombre de tu carpeta: fecha, `HPC-COURSE` y tu usuario |
| `DATA_DIR` | Tu proyecto en `/data-ciber` (persistente) |
| `SCRATCH_DIR` | Su espejo en `/scratch`, donde se calcula |
| `ANALYSIS_DIR` | La carpeta `ANALYSIS` de tu proyecto, donde van los scripts de cada práctica |

## 3. Comprueba que están bien

```bash
echo "$DATA_DIR"
ls "$DATA_DIR"            # deberías ver ANALYSIS  DOC  RAW  REFERENCES  RESULTS  TMP
test -d "$DATA_DIR/RAW" && echo "OK" || echo "Revisa la fecha de COURSE_NAME"
```

## 4. Guárdalas para no repetirlas (recomendado)

Las variables definidas con `export` **se pierden al cerrar la terminal** o al abrir otra. Para tenerlas siempre, guárdalas en tu `~/.bashrc`, el fichero de configuración que se lee al abrir cada sesión, también en las sesiones interactivas de los nodos de cómputo (`srun --pty bash -l`). Es configuración personal, así que su sitio es el home.

Cambia `<AAAAMMDD>` por tu fecha **antes** de pegar:

```bash
cat >> ~/.bashrc <<'EOF'

# Variables del curso HPC-CIBER
export COURSE_NAME="<AAAAMMDD>_HPC-COURSE_${USER}"
export DATA_DIR="/data-ciber/infec/hpccourse/${COURSE_NAME}"
export SCRATCH_DIR="/scratch/infec/hpccourse/${COURSE_NAME}"
export ANALYSIS_DIR="${DATA_DIR}/ANALYSIS"
EOF

source ~/.bashrc          # aplica los cambios en esta terminal
echo "$DATA_DIR"          # comprueba
```

A partir de ahora, cada terminal nueva (y cada sesión con `srun --pty bash -l`) ya tiene las variables. Si te equivocas, abre `~/.bashrc` con `nano ~/.bashrc`, corrige la línea y vuelve a hacer `source ~/.bashrc`.

> Dentro de un script `sbatch` no se lee tu `~/.bashrc` como en una terminal. Por eso los scripts de las prácticas usan rutas relativas y se envían con `--chdir`.

## 5. Errores típicos

| Síntoma | Causa | Arreglo |
|---|---|---|
| `No such file or directory` en todos los comandos | Fecha mal escrita, o has dejado `<` y `>` | `echo "$COURSE_NAME"` y compáralo con `ls /data-ciber/infec/hpccourse/` |
| `echo "$DATA_DIR"` no imprime nada | Terminal nueva sin variables | Vuelve a definirlas o guárdalas en `~/.bashrc` (apartado 4) |
| `bash: export: '=': not a valid identifier` | Espacios alrededor del `=` | `export DATA_DIR="..."`, sin espacios |
| La ruta sale con `${USER}` literal | Comillas simples `'...'` al definirla | Usa comillas dobles `"..."` |
