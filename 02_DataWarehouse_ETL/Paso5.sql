/* PASO 5 — DDL y carga dimensional (SQL Server Express)
   ORIGEN: BD_DIRESA_LA_LIBERTAD.dbo.DAT_CRED_Validado
   DESTINO: DW_DIRESA_LA_LIBERTAD
   Esquema estrella Kimball. IdCRED es clave de trazabilidad, no paciente.
   Seguro para crear objetos faltantes; NO borra datos existentes.
*/
USE master;
GO
IF DB_ID(N'DW_DIRESA_LA_LIBERTAD') IS NULL CREATE DATABASE DW_DIRESA_LA_LIBERTAD;
GO
USE DW_DIRESA_LA_LIBERTAD;
GO
IF OBJECT_ID(N'dbo.Dim_Tiempo', N'U') IS NULL
CREATE TABLE dbo.Dim_Tiempo (
 TiempoKey INT IDENTITY(1,1) PRIMARY KEY,
 Anio INT NOT NULL, NroMes INT NOT NULL,
 NombreMes NVARCHAR(20) NOT NULL, Trimestre INT NOT NULL,
 CONSTRAINT UQ_Dim_Tiempo UNIQUE(Anio,NroMes),
 CONSTRAINT CK_Dim_Tiempo_Mes CHECK(NroMes BETWEEN 1 AND 12)
);
GO
IF OBJECT_ID(N'dbo.Dim_Ubicacion', N'U') IS NULL
CREATE TABLE dbo.Dim_Ubicacion (
 UbicacionKey INT IDENTITY(1,1) PRIMARY KEY,
 UBIGEO VARCHAR(6) NOT NULL UNIQUE,
 Departamento NVARCHAR(150) NOT NULL,
 Provincia NVARCHAR(150) NOT NULL,
 Distrito NVARCHAR(150) NOT NULL
);
GO
IF OBJECT_ID(N'dbo.Dim_Edad', N'U') IS NULL
CREATE TABLE dbo.Dim_Edad (
 EdadKey INT IDENTITY(1,1) PRIMARY KEY,
 GrupoEdadCred NVARCHAR(150) NOT NULL UNIQUE
);
GO
IF OBJECT_ID(N'dbo.Dim_Sexo', N'U') IS NULL
CREATE TABLE dbo.Dim_Sexo (
 SexoKey INT IDENTITY(1,1) PRIMARY KEY,
 Sexo NVARCHAR(50) NOT NULL UNIQUE
);
GO
IF OBJECT_ID(N'dbo.Dim_Control', N'U') IS NULL
CREATE TABLE dbo.Dim_Control (
 ControlKey INT IDENTITY(1,1) PRIMARY KEY,
 NumControles INT NOT NULL UNIQUE
);
GO
IF OBJECT_ID(N'dbo.Fact_CRED', N'U') IS NULL
CREATE TABLE dbo.Fact_CRED (
 FactKey BIGINT IDENTITY(1,1) PRIMARY KEY,
 IdCREDOrigen INT NOT NULL UNIQUE,
 TiempoKey INT NOT NULL REFERENCES dbo.Dim_Tiempo(TiempoKey),
 UbicacionKey INT NOT NULL REFERENCES dbo.Dim_Ubicacion(UbicacionKey),
 EdadKey INT NOT NULL REFERENCES dbo.Dim_Edad(EdadKey),
 SexoKey INT NOT NULL REFERENCES dbo.Dim_Sexo(SexoKey),
 ControlKey INT NOT NULL REFERENCES dbo.Dim_Control(ControlKey),
 Casos BIGINT NOT NULL CHECK(Casos >= 0),
 FechaCarga DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.Fact_CRED') AND name='IX_Fact_CRED_Tiempo')
CREATE INDEX IX_Fact_CRED_Tiempo ON dbo.Fact_CRED(TiempoKey);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.Fact_CRED') AND name='IX_Fact_CRED_Ubicacion')
CREATE INDEX IX_Fact_CRED_Ubicacion ON dbo.Fact_CRED(UbicacionKey);
GO
IF OBJECT_ID(N'dbo.ETL_CRED_Stage', N'U') IS NULL
CREATE TABLE dbo.ETL_CRED_Stage (
 IdCRED INT NOT NULL PRIMARY KEY,
 Anio INT NOT NULL,NroMes INT NOT NULL,UBIGEO VARCHAR(6) NOT NULL,
 Departamento NVARCHAR(150) NOT NULL,Provincia NVARCHAR(150) NOT NULL,
 Distrito NVARCHAR(150) NOT NULL,GrupoEdadCred NVARCHAR(150) NOT NULL,
 Sexo NVARCHAR(50) NOT NULL,NumControles INT NOT NULL,Casos BIGINT NOT NULL,
 NombreMes NVARCHAR(20) NOT NULL,Trimestre INT NOT NULL
);
GO
IF OBJECT_ID(N'dbo.Log_ETL', N'U') IS NULL
CREATE TABLE dbo.Log_ETL (
 IdLog INT IDENTITY(1,1) PRIMARY KEY,
 FechaInicio DATETIME2(3) NOT NULL,
 FechaFin DATETIME2(3) NULL,
 RegistrosExtraidos INT NOT NULL DEFAULT 0,
 RegistrosCargados INT NOT NULL DEFAULT 0,
 Estado NVARCHAR(30) NOT NULL,
 Descripcion NVARCHAR(1000) NULL
);
GO
IF OBJECT_ID(N'dbo.ETL_Correcciones', N'U') IS NULL
CREATE TABLE dbo.ETL_Correcciones (
 IdCorreccion INT IDENTITY(1,1) PRIMARY KEY,
 IdCRED INT NOT NULL,UBIGEO VARCHAR(6) NOT NULL,
 ProvinciaAnterior NVARCHAR(150) NOT NULL,
 ProvinciaNueva NVARCHAR(150) NOT NULL,
 Motivo NVARCHAR(500) NOT NULL,
 FechaCorreccion DATETIME2(3) NOT NULL DEFAULT SYSDATETIME()
);
GO
/* Integración: al recargar staging, normaliza el UBIGEO 120135 antes de los JOIN.
   Inserta solo hechos IdCRED nuevos. Para cambios en IdCRED preexistentes se
   requiere una estrategia incremental de UPDATE / SCD; no se implementa aquí.
*/
CREATE OR ALTER PROCEDURE dbo.sp_CargarModeloEstrella
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 DECLARE @Inicio DATETIME2(3)=SYSDATETIME(), @Total INT=0, @Nuevos INT=0;
 BEGIN TRY
  BEGIN TRANSACTION;
  UPDATE dbo.ETL_CRED_Stage
  SET Provincia=N'HUANCAYO'
  OUTPUT inserted.IdCRED,inserted.UBIGEO,deleted.Provincia,inserted.Provincia,
    N'Normalización territorial verificada: UBIGEO 120135'
  INTO dbo.ETL_Correcciones(IdCRED,UBIGEO,ProvinciaAnterior,ProvinciaNueva,Motivo)
  WHERE UBIGEO='120135' AND Departamento=N'JUNIN'
    AND Provincia=N'CONCEPCION' AND Distrito=N'SANTO DOMINGO DE ACOBAMBA';
  SELECT @Total=COUNT(*) FROM dbo.ETL_CRED_Stage;
  IF @Total=0 THROW 50001, 'Staging vacía', 1;
  IF EXISTS(
    SELECT UBIGEO FROM dbo.ETL_CRED_Stage
    GROUP BY UBIGEO HAVING COUNT(DISTINCT CONCAT(Departamento,N'|',Provincia,N'|',Distrito))>1
  ) THROW 50002,'Conflictos de UBIGEO pendientes',1;
  INSERT INTO dbo.Dim_Tiempo(Anio,NroMes,NombreMes,Trimestre)
  SELECT DISTINCT s.Anio,s.NroMes,s.NombreMes,s.Trimestre
  FROM dbo.ETL_CRED_Stage s
  WHERE NOT EXISTS(SELECT 1 FROM dbo.Dim_Tiempo d WHERE d.Anio=s.Anio AND d.NroMes=s.NroMes);
  INSERT INTO dbo.Dim_Ubicacion(UBIGEO,Departamento,Provincia,Distrito)
  SELECT DISTINCT s.UBIGEO,s.Departamento,s.Provincia,s.Distrito
  FROM dbo.ETL_CRED_Stage s
  WHERE NOT EXISTS(SELECT 1 FROM dbo.Dim_Ubicacion d WHERE d.UBIGEO=s.UBIGEO);
  INSERT INTO dbo.Dim_Edad(GrupoEdadCred)
  SELECT DISTINCT s.GrupoEdadCred FROM dbo.ETL_CRED_Stage s
  WHERE NOT EXISTS(SELECT 1 FROM dbo.Dim_Edad d WHERE d.GrupoEdadCred=s.GrupoEdadCred);
  INSERT INTO dbo.Dim_Sexo(Sexo)
  SELECT DISTINCT s.Sexo FROM dbo.ETL_CRED_Stage s
  WHERE NOT EXISTS(SELECT 1 FROM dbo.Dim_Sexo d WHERE d.Sexo=s.Sexo);
  INSERT INTO dbo.Dim_Control(NumControles)
  SELECT DISTINCT s.NumControles FROM dbo.ETL_CRED_Stage s
  WHERE NOT EXISTS(SELECT 1 FROM dbo.Dim_Control d WHERE d.NumControles=s.NumControles);
  IF EXISTS(
   SELECT 1 FROM dbo.ETL_CRED_Stage s
   LEFT JOIN dbo.Dim_Tiempo t ON t.Anio=s.Anio AND t.NroMes=s.NroMes
   LEFT JOIN dbo.Dim_Ubicacion u ON u.UBIGEO=s.UBIGEO AND u.Departamento=s.Departamento
    AND u.Provincia=s.Provincia AND u.Distrito=s.Distrito
   LEFT JOIN dbo.Dim_Edad e ON e.GrupoEdadCred=s.GrupoEdadCred
   LEFT JOIN dbo.Dim_Sexo x ON x.Sexo=s.Sexo
   LEFT JOIN dbo.Dim_Control c ON c.NumControles=s.NumControles
   WHERE t.TiempoKey IS NULL OR u.UbicacionKey IS NULL OR e.EdadKey IS NULL
    OR x.SexoKey IS NULL OR c.ControlKey IS NULL
  ) THROW 50003,'Faltan claves dimensionales',1;
  INSERT INTO dbo.Fact_CRED(IdCREDOrigen,TiempoKey,UbicacionKey,EdadKey,SexoKey,ControlKey,Casos)
  SELECT s.IdCRED,t.TiempoKey,u.UbicacionKey,e.EdadKey,x.SexoKey,c.ControlKey,s.Casos
  FROM dbo.ETL_CRED_Stage s
  JOIN dbo.Dim_Tiempo t ON t.Anio=s.Anio AND t.NroMes=s.NroMes
  JOIN dbo.Dim_Ubicacion u ON u.UBIGEO=s.UBIGEO AND u.Departamento=s.Departamento
   AND u.Provincia=s.Provincia AND u.Distrito=s.Distrito
  JOIN dbo.Dim_Edad e ON e.GrupoEdadCred=s.GrupoEdadCred
  JOIN dbo.Dim_Sexo x ON x.Sexo=s.Sexo
  JOIN dbo.Dim_Control c ON c.NumControles=s.NumControles
  WHERE NOT EXISTS(SELECT 1 FROM dbo.Fact_CRED f WHERE f.IdCREDOrigen=s.IdCRED);
  SET @Nuevos=@@ROWCOUNT;
  IF (SELECT COUNT(*) FROM dbo.Fact_CRED) <> @Total
   THROW 50004,'Cantidad Fact vs staging no coincide',1;
  IF (SELECT SUM(Casos) FROM dbo.Fact_CRED) <> (SELECT SUM(Casos) FROM dbo.ETL_CRED_Stage)
   THROW 50005,'Suma Casos no coincide',1;
  INSERT INTO dbo.Log_ETL(FechaInicio,FechaFin,RegistrosExtraidos,RegistrosCargados,Estado,Descripcion)
  VALUES(@Inicio,SYSDATETIME(),@Total,@Nuevos,N'DW_COMPLETADA',N'Carga automatizada del modelo estrella');
  COMMIT TRANSACTION;
  SELECT @Total AS RegistrosStage,@Nuevos AS NuevosHechos,
   (SELECT COUNT(*) FROM dbo.Fact_CRED) AS TotalHechos;
 END TRY
 BEGIN CATCH
  IF @@TRANCOUNT>0 ROLLBACK TRANSACTION;
  INSERT INTO dbo.Log_ETL(FechaInicio,FechaFin,RegistrosExtraidos,RegistrosCargados,Estado,Descripcion)
  VALUES(@Inicio,SYSDATETIME(),@Total,0,N'ERROR',LEFT(ERROR_MESSAGE(),1000));
  THROW;
 END CATCH
END;
GO
/* Consultas de validación ejecutables bajo demanda */
SELECT 'Fact_CRED' AS Tabla,COUNT(*) AS Filas,SUM(Casos) AS TotalCasos FROM dbo.Fact_CRED;
SELECT TOP (10) IdLog,FechaInicio,FechaFin,Estado,RegistrosCargados,Descripcion
FROM dbo.Log_ETL ORDER BY IdLog DESC;
GO
