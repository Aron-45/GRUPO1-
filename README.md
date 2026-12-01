# DataSalud Perú: Sistema Integrado de Base de Datos Segura, Automatizada e Inteligente — DIRESA La Libertad

Proyecto integrador del curso **Base de Datos Avanzadas y Big Data (CIIN1021P)** orientado a la automatización, seguridad, modelado dimensional, análisis BI/OLAP y procesamiento Big Data de atenciones de salud (DIRESA La Libertad) a partir de datos abiertos del MINSA.

## Integrantes
* Aron Marlon Andres Paucar Ramos
* Cristian Huayta Giraldo
* Donnath Blacido Siccha
* Erick Banda Vasquez
* Paulo Trigoso Montes

## Estructura del Repositorio
* `01_Automatizacion_Seguridad_NoSQL/`: Scripts SQL de automatización (procedimientos almacenados, triggers, funciones), seguridad (roles, respaldos, índices) y operaciones NoSQL.
* `02_DataWarehouse_ETL/`: Modelo dimensional (estrella), DDL y scripts ETL/consultas del Data Warehouse.
* `03_Dashboard_BI/`: Archivo del dashboard (`.pbix`), consultas OLAP (`paso6.sql`) e informe del Paso 6.
* `04_BigData_Spark/`: Notebook PySpark (`.ipynb`), benchmark SQL vs. Spark e informe del Paso 7.
* `05_Etica_Y_Cierre/`: Informe del Paso 8 (reflexión ética bajo el Código de Ética del CIP, articulación curricular y matriz de trazabilidad).

## Herramientas Requeridas
* **SQL Server / SSMS** (base de datos relacional y Data Warehouse).
* **MongoDB** (exploración NoSQL).
* **Power BI Desktop** (dashboard y análisis OLAP).
* **Google Colab / Apache Spark (PySpark) y Parquet** (procesamiento Big Data).

## Instrucciones de Ejecución
1. Ejecutar en SSMS los scripts de `01_Automatizacion_Seguridad_NoSQL/`.
2. Ejecutar en SSMS el DDL y los scripts ETL/consultas de `02_DataWarehouse_ETL/`.
3. Abrir el archivo `.pbix` en Power BI Desktop y revisar las consultas de `03_Dashboard_BI/paso6.sql`.
4. Abrir el notebook `.ipynb` de `04_BigData_Spark/` en Google Colab y ejecutar las celdas.
