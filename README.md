# Surisan Nissan con Objetivos

Base original: Turnero_Surisan_Instalable aportado por el usuario. Conserva conversión exclusiva Nissan, impresión A4 horizontal y exportación a PDF. Agrega una pestaña Objetivos de Repuestos con la misma lógica validada en Autosur, en una app independiente.

Instalar: extraer el paquete y ejecutar Turnero_Surisan/Instalar Turnero Surisan.cmd. No requiere Python ni Excel. Instala sobre la carpeta de Surisan y conserva el acceso directo.

Ventas: CA y CG con sus signos. Interno, Garantía y Cortesía se incluyen por defecto como en el reporte y pueden excluirse mediante Parámetros. Desglose informativo sin volver a sumar. Tickets únicos por tipo, letra, número, concesionario y sucursal. Notas ajustan importes, no cantidad de tickets.

Períodos del 27 al 26. Reportes acumulados reemplazan el período sin duplicación. Objetivos en pesos, distribución porcentual Taller/Mostrador, margen único, historial, filtros, comparación por días laborables, feriados nacionales y proyección. Sobreperformance sin límite al 100 %.

Los datos se guardan en LOCALAPPDATA/Turnero Surisan/datos, separados de Autosur. No se publican reportes comerciales.

## Actualizar desde la aplicación

El botón **Buscar actualizaciones** consulta la última release del repositorio propio, compara versiones, descarga el paquete, verifica su integridad si GitHub publica el digest, valida que corresponda a la app, cierra la instancia y ejecuta el instalador. Se conservan los datos y objetivos. Cada aplicación usa su propio repositorio, paquete y carpeta de datos.

Los repositorios son privados. En **Acceso GitHub** se configura una sola vez un token con permiso **Contents: Read-only** limitado al repositorio de esta app. El token se cifra con DPAPI para el usuario de Windows, fuera de la carpeta de instalación; nunca se publica. La app funciona sin token para consultas y reportes; solo las actualizaciones privadas lo requieren. Si el token vence o se revoca, se vuelve a configurar. No se guardan credenciales en código ni en releases.

El workflow de Windows valida cálculos, interfaz y almacenamiento cifrado; publica la release de la versión indicada en Actualizaciones.cs después de completar las pruebas. Las actualizaciones no modifican datos de otra app.


## Objetivo general por sucursal

La pestaña **Objetivo general** carga reportes de toda la marca y permite seleccionar varias sucursales con tildes. Los nombres se detectan desde el código de concesionario, código de sucursal y taller del reporte; se pueden editar en **Objetivos por sucursal**. Cada sucursal tiene un objetivo mensual en pesos y el cierre usa un margen objetivo único. Los objetivos se guardan por sucursal y mes.

Para usarla: elegir el cierre (mes/año), cargar el reporte de la marca, completar los objetivos y tildar las sucursales a comparar. **Generar panel de avances** permite copiar una imagen o guardarla en PNG, con el total solo de las sucursales seleccionadas. Los importes se muestran sin IVA y el margen total se calcula con utilidad total dividida por venta total, utilizando el núcleo existente. Si faltan objetivos seleccionados, el avance total queda pendiente.

Las cargas generales y sus objetivos se guardan en `datos/general`, separados de la pestaña Objetivos existente. La inclusión de Interno, Garantía y Cortesía se toma de los parámetros existentes. Se respetan los cierres del 27 al 26. Por defecto se ignoran filas de otros cierres; se pueden importar explícitamente para conservar historial. Cada carga reemplaza el cierre importado, sin sumar duplicados. El reporte debe incluir todas las sucursales que se quieran conservar para ese cierre.

Las pruebas de Windows comprueban filtros múltiples, tickets únicos, NC, margen ponderado, objetivos persistentes, sobreperformance, objetivos incompletos, aislamiento del historial original y exportación PNG con cinco sucursales e importes grandes. Las imágenes de demostración tienen datos ficticios. No se publica ningún reporte comercial.


## Agenda compartida — versión 1.3.0

Nueva pestaña **Agenda**, con las funciones de Agenda de App taller. Carpeta inicial:

```text
T:\SHAR-REN\JUAN AMARANTE\agenda nueva app\surisan
```

Todos los puestos deben usar esta misma carpeta. Se puede cambiar y probar desde **Configurar agenda**. La configuración local, los turnos y su historial están separados de Autosur. La aplicación rechaza un archivo de agenda de Autosur si se elige su carpeta por error.

- Importar varios archivos XLS/XLSX originales de **Reserva de turnos** de Autológica; las filas vacías se muestran como horarios disponibles. Reimportar los mismos archivos no duplica reservas ni restaura cancelaciones.
- Lista general por día y sucursal, horarios disponibles y ocupados, nuevo turno, edición, cancelación, reprogramación e historial.
- Cliente y vehículo se cargan manualmente o desde el reporte. Surisan no incorpora búsquedas de clientes/vehículos ni depende de bases DAT. El asesor es opcional y se registra quién carga o modifica cada turno.
- Bloqueo compartido y control de revisiones para evitar que dos puestos ocupen el mismo horario o sobrescriban cambios recientes. Respaldo verificado y recuperación de guardados interrumpidos, sin cambiar permisos de Windows.
- Vista previa con cierre mediante botón o Escape e impresión A4 con el formato de Agenda de App taller, altura ajustable y continuidad de observaciones extensas. El conversor Turnero Nissan conserva su impresión original.
- Rueda del mouse sobre tablas y barras; Shift + rueda desplaza las columnas.

Trelew se abre por defecto. Los horarios iniciales son los de Agenda de App taller; el reporte incorpora sus posiciones por fecha y sucursal. Las sucursales adicionales están disponibles en la configuración. Los objetivos y sus fórmulas no cambian.

Validación automática en Windows con datos ficticios: XLS/XLSX, reimportación, edición manual sin bases, cuatro usuarios concurrentes, conflictos de edición, separación de marcas y sucursales, permisos limitados, recuperación, impresión, rueda y actualización conservando datos anteriores. El acceso a la carpeta corporativa debe comprobarse desde cada puesto con **Probar carpeta**.

## Instalador 1.3.1

El instalador copia el ejecutable ya compilado y sus DLL verificadas mediante SHA-256; no compila C# en las computadoras de taller. Valida el paquete completo antes de cerrar la app anterior. Si faltan archivos o se mezclan versiones, informa el nombre y mantiene la instalación activa.

Descargar **Turnero_Surisan_Actualizacion.zip** de la release (no **Source code**), extraer completo en una carpeta nueva y ejecutar **Instalar Turnero Surisan.cmd**. Sirve para actualizar una instalación anterior y para instalar de cero; conserva el historial, los objetivos, la configuración de Agenda y el acceso directo. No hace falta desinstalar ni borrar carpetas anteriores. Las pruebas de Windows extraen el ZIP final e instalan desde él; ejecutan el PDF y el XLSX ficticios desde el programa instalado en procesos aislados.
