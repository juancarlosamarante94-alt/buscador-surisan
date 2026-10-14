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
