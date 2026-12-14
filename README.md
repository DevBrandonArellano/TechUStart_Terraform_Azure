# TechUStart · Servidor de desarrollo en Azure con Terraform

Tarea individual de DevOps.

Este proyecto usa **Terraform** para crear un servidor Linux en **Azure** de forma
automática. Al encenderse, el servidor instala el servidor web **Apache** y muestra una
página con una lista de tareas (To-Do).

Las versiones están fijadas para que el proyecto siga funcionando aunque salgan
actualizaciones nuevas en internet.

---

## Contenido

1. [Dónde está cada punto de la tarea](#1-dónde-está-cada-punto-de-la-tarea)
2. [Revisar el proyecto sin cuenta de Azure](#2-revisar-el-proyecto-sin-cuenta-de-azure)
3. [Crear el servidor en Azure](#3-crear-el-servidor-en-azure)
4. [Comprobar que funciona](#4-comprobar-que-funciona)
5. [Borrar todo al terminar](#5-borrar-todo-al-terminar)
6. [Errores comunes](#6-errores-comunes)
7. [Explicación de algunas decisiones](#7-explicación-de-algunas-decisiones)

---

## 1. Dónde está cada punto de la tarea

| Punto de la tarea | Archivo y líneas |
|---|---|
| Variable `azure_region` (texto, valor `eastus`) | [`variables.tf` líneas 1-5](variables.tf#L1-L5) |
| Variable `tamano_vm` (texto, valor `Standard_B1s`) | [`variables.tf` líneas 7-11](variables.tf#L7-L11) |
| Bloque de Terraform con la versión del proveedor fijada (`~> 4.0`) | [`main.tf` líneas 10-23](main.tf#L10-L23) |
| Proveedor `azurerm` con `features {}` | [`main.tf` líneas 29-31](main.tf#L29-L31) |
| Grupo de recursos | [`main.tf` líneas 36-44](main.tf#L36-L44) |
| Red virtual | [`main.tf` líneas 49-54](main.tf#L49-L54) |
| Subred | [`main.tf` líneas 56-61](main.tf#L56-L61) |
| IP pública | [`main.tf` líneas 63-69](main.tf#L63-L69) |
| Grupo de seguridad con **solo el puerto 80** abierto | [`main.tf` líneas 74-90](main.tf#L74-L90) |
| Tarjeta de red unida a la subred y a la IP pública | [`main.tf` líneas 95-112](main.tf#L95-L112) |
| Máquina virtual Linux con Ubuntu Server de Canonical | [`main.tf` líneas 124-157](main.tf#L124-L157) |
| Tamaño de la máquina tomado de la variable | [`main.tf` línea 128](main.tf#L128) |
| Acceso SSH básico (usuario y clave) | [`main.tf` líneas 119-122](main.tf#L119-L122) y [134-137](main.tf#L134-L137) |
| Script en Base64 (`custom_data`) que instala Apache | [`main.tf` líneas 152-154](main.tf#L152-L154) y [`scripts/init.sh.tftpl`](scripts/init.sh.tftpl) |
| Salida que muestra la IP pública | [`main.tf` líneas 162-165](main.tf#L162-L165) |

### Archivos

| Archivo | Para qué sirve |
|---|---|
| `main.tf` | Todo lo que se crea en Azure, en el orden que pide la tarea. |
| `variables.tf` | Las dos variables: región y tamaño de la máquina. |
| `scripts/init.sh.tftpl` | Script que corre al encender la máquina: instala Apache y copia la página. |
| `app/index.html` | La página de lista de tareas. |
| `.terraform.lock.hcl` | Guarda la versión exacta de los proveedores. |
| `.gitignore` | Evita subir a GitHub archivos temporales o con datos privados. |
| `.gitattributes` | Mantiene el formato de los archivos para que el script funcione en Linux. |

---

## 2. Revisar el proyecto sin cuenta de Azure

Solo hace falta tener [Terraform](https://developer.hashicorp.com/terraform/install)
instalado. Estos pasos no crean nada en Azure.

```bash
git clone https://github.com/TU_USUARIO/TechUStart_Terraform_Azure.git
cd TechUStart_Terraform_Azure
terraform init
terraform validate
```

Si todo está bien, aparece el mensaje: `Success! The configuration is valid.`

**Ver la página sin crear el servidor:** abrir el archivo `app/index.html` con doble clic.
Se abre en el navegador y es la misma página que muestra el servidor.

---

## 3. Crear el servidor en Azure

### Paso 1. Instalar las herramientas

| Herramienta | Windows | macOS |
|---|---|---|
| Terraform | `winget install Hashicorp.Terraform` | `brew install hashicorp/tap/terraform` |
| Azure CLI | `winget install Microsoft.AzureCLI` | `brew install azure-cli` |

En Linux, seguir las guías de [Terraform](https://developer.hashicorp.com/terraform/install)
y de [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli-linux).

También hace falta una cuenta de Azure. Sirve la cuenta gratuita **Azure for Students**.

Después de instalar, cerrar la terminal y abrirla de nuevo.

### Paso 2. Descargar el proyecto

```bash
git clone https://github.com/DevBrandonArellano/TechUStart_Terraform_Azure.git
cd TechUStart_Terraform_Azure
```

### Paso 3. Iniciar sesión en Azure

```bash
az login
```

Se abre el navegador para entrar con la cuenta de Azure.

Después, indicar a Terraform qué suscripción usar. El comando depende de la terminal:

**En Windows (PowerShell):**

```powershell
$env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)
```

**En macOS, Linux o Git Bash:**

```bash
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
```

### Paso 4. Crear el servidor

```bash
terraform init
terraform plan
terraform apply
```

- `terraform init` descarga lo necesario.
- `terraform plan` muestra lo que se va a crear (9 recursos), sin crear nada todavía.
- `terraform apply` crea todo. Pide confirmación: escribir `yes` y pulsar Enter.
  Tarda entre 2 y 4 minutos.

### Paso 5. Ver la IP del servidor

Al terminar, la terminal muestra algo así:

```
Apply complete! Resources: 9 added, 0 changed, 0 destroyed.

Outputs:

clave_ssh_privada = <sensitive>
ip_publica_vm = "20.xx.xx.xx"
url_app = "http://20.xx.xx.xx"
```

`ip_publica_vm` es la dirección IP del servidor. Para verla otra vez más tarde:

```bash
terraform output
```

### Cambiar la región o el tamaño (opcional)

No hace falta editar archivos. Basta con agregar los valores al comando:

```bash
terraform apply -var="azure_region=eastus2" -var="tamano_vm=Standard_B2s"
```

---

## 4. Comprobar que funciona

### Ver la página

1. Esperar **1 o 2 minutos** después de `terraform apply`. El servidor ya existe, pero
   todavía está instalando Apache.
2. Abrir en el navegador la dirección de `url_app`. Debe empezar con `http://`
   (no con `https://`).
3. Aparece la **Lista de tareas**, con el número de versión al final de la página.

### Comprobar que Apache está instalado

La conexión SSH (puerto 22) está cerrada a propósito. Por eso la revisión se hace con
Azure CLI:

```bash
az vm run-command invoke -g rg-techustart-dev -n vm-techustart-dev --command-id RunShellScript --scripts "systemctl is-active apache2 && apache2 -v"
```

La respuesta debe decir `active` y mostrar la versión de Apache.

### Comprobar que solo está abierto el puerto 80

```bash
az network nsg rule list -g rg-techustart-dev --nsg-name nsg-techustart-web -o table
```

Solo aparece una regla: `Permitir-HTTP-80`.

---

## 5. Borrar todo al terminar

Para no gastar crédito de Azure:

```bash
terraform destroy
```

Escribir `yes` y pulsar Enter. Se borran los 9 recursos.

---

## 6. Errores comunes

| Mensaje de error | Qué significa | Cómo resolverlo |
|---|---|---|
| `subscription_id is a required provider property` | Terraform no sabe qué suscripción usar. | Repetir el [paso 3](#paso-3-iniciar-sesión-en-azure) en la misma terminal. |
| `SkuNotAvailable` | El tamaño `Standard_B1s` no está disponible en esa región. | Probar otra región: `terraform apply -var="azure_region=eastus2"` |
| `RequestDisallowedByPolicy` | La cuenta (por ejemplo, Azure for Students) no permite esa región. | Probar otra región, como `eastus2`, `centralus` o `westus2`. |
| La página no carga | Apache todavía se está instalando. | Esperar 1 o 2 minutos y recargar. |
| El navegador no abre la página | Se está usando `https://`. | Escribir la dirección con `http://`. |
| `terraform` o `az` no se reconoce | La terminal se abrió antes de instalar. | Cerrar la terminal y abrirla de nuevo. |

---

## 7. Explicación de algunas decisiones

- **Versiones fijadas.** `~> 4.0` permite cualquier versión 4.x del proveedor de Azure,
  pero nunca la 5.0, que podría traer cambios incompatibles. El archivo
  `.terraform.lock.hcl` guarda la versión exacta, así todos descargan la misma.
- **Solo el puerto 80.** La tarea pide abrir únicamente el puerto web. Por eso el servidor
  tiene usuario y clave SSH, pero no se puede entrar por SSH desde internet.
- **Unión entre el grupo de seguridad y la tarjeta de red.** En Azure, las reglas de
  seguridad no se aplican hasta unirlas a una subred o a una tarjeta de red. Ese es el
  recurso de las [líneas 109-112](main.tf#L109-L112).
- **Versión de Ubuntu.** Se usa Ubuntu Server 22.04 de Canonical. La versión antigua
  (`UbuntuServer` 18.04) ya no tiene soporte en Azure.
- **Clave SSH.** Terraform crea la clave automáticamente, así no hace falta tener una en el
  equipo. Se puede ver con `terraform output -raw clave_ssh_privada`. Por seguridad, los
  archivos de estado (`*.tfstate`), que guardan esa clave, no se suben a GitHub.
- **Página de tareas.** Es un solo archivo HTML, sin dependencias externas. Las tareas se
  guardan en el navegador de cada persona. La versión se cambia en `APP_VERSION`, dentro
  de `app/index.html`.
