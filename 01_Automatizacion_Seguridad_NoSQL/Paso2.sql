/*
 DIRESA La Libertad | Paso 2 - Automatizacion SQL Server
 Datasets: IPRESS.csv y DAT CRED.csv (MINSA)
 IMPORTANTE: las tablas dbo.stg_IPRESS y dbo.stg_DAT_CRED ya estan cargadas
 mediante el asistente Import Data. Este script no vuelve a importar CSV.
 El script incluye DDL de tablas definitivas, una funcion, dos procedimientos,
 dos triggers, log y consultas de verificacion. Ejecutar por secciones.
 NO ejecutar pruebas INSERT/UPDATE/DELETE en produccion.
*/
USE BD_DIRESA_LA_LIBERTAD;
GO
-- 1. TABLAS DEFINITIVAS Y LOG (solo se crean si faltan).
IF OBJECT_ID(N'dbo.IPRESS_Validado', N'U') IS NULL
BEGIN
 CREATE TABLE dbo.IPRESS_Validado (
 IdIPRESS INT IDENTITY(1,1) PRIMARY KEY,
 CodigoUnico NVARCHAR(20) NOT NULL,
 NombreEstablecimiento NVARCHAR(500) NOT NULL,
 Institucion NVARCHAR(500) NULL, Clasificacion NVARCHAR(MAX) NULL,
 Tipo NVARCHAR(255) NULL, Departamento NVARCHAR(100) NOT NULL,
 Provincia NVARCHAR(100) NOT NULL, Distrito NVARCHAR(100) NOT NULL,
 UBIGEO NVARCHAR(6) NOT NULL, Direccion NVARCHAR(MAX) NULL,
 CodigoDISA NVARCHAR(50) NULL, CodigoRed NVARCHAR(50) NULL,
 CodigoMicrorred NVARCHAR(50) NULL, DISA NVARCHAR(255) NULL,
 RedSalud NVARCHAR(255) NULL, Microrred NVARCHAR(500) NULL,
 CodigoUE NVARCHAR(50) NULL, UnidadEjecutora NVARCHAR(500) NULL,
 Categoria NVARCHAR(100) NULL, Telefono NVARCHAR(100) NULL,
 Estado NVARCHAR(100) NULL, Situacion NVARCHAR(100) NULL,
 Condicion NVARCHAR(100) NULL,
 FechaRegistro DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
 CONSTRAINT UQ_IPRESS_CodigoUnico UNIQUE(CodigoUnico),
 CONSTRAINT CK_IPRESS_UBIGEO CHECK
 (LEN(UBIGEO)=6 AND UBIGEO NOT LIKE '%[^0-9]%')
 );
END;
GO
IF OBJECT_ID(N'dbo.DAT_CRED_Validado', N'U') IS NULL
BEGIN
 CREATE TABLE dbo.DAT_CRED_Validado (
 IdCRED INT IDENTITY(1,1) PRIMARY KEY,
 Anio INT NOT NULL, NroMes INT NOT NULL,
 UBIGEO NVARCHAR(6) NOT NULL,
 Departamento NVARCHAR(100) NOT NULL,
 Provincia NVARCHAR(100) NOT NULL,
 Distrito NVARCHAR(100) NOT NULL,
 GrupoEdadCred NVARCHAR(100) NOT NULL,
 Sexo NVARCHAR(1) NOT NULL, NumControles INT NOT NULL,
 Casos INT NOT NULL,
 FechaRegistro DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
 CONSTRAINT CK_CRED_Anio CHECK (Anio BETWEEN 2000 AND 2100),
 CONSTRAINT CK_CRED_Mes CHECK (NroMes BETWEEN 1 AND 12),
 CONSTRAINT CK_CRED_UBIGEO CHECK
 (LEN(UBIGEO)=6 AND UBIGEO NOT LIKE '%[^0-9]%'),
 CONSTRAINT CK_CRED_Sexo CHECK (Sexo IN ('M','F')),
 CONSTRAINT CK_CRED_Controles CHECK (NumControles >= 0),
 CONSTRAINT CK_CRED_Casos CHECK (Casos >= 0)
 );
END;
GO
IF OBJECT_ID(N'dbo.Log_Auditoria', N'U') IS NULL
BEGIN
 CREATE TABLE dbo.Log_Auditoria (
 IdAuditoria BIGINT IDENTITY(1,1) PRIMARY KEY,
 NombreTabla NVARCHAR(100) NOT NULL,
 TipoOperacion NVARCHAR(20) NOT NULL,
 IdRegistro NVARCHAR(100) NULL,
 UsuarioSQL NVARCHAR(128) NOT NULL,
 FechaOperacion DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
 Descripcion NVARCHAR(MAX) NULL,
 CONSTRAINT CK_Log_TipoOperacion CHECK
 (TipoOperacion IN ('INSERT','UPDATE','DELETE','RECHAZO'))
 );
END;
GO
-- 2. FUNCION ESCALAR. Devuelve NULL para formato invalido.
CREATE OR ALTER FUNCTION dbo.fn_NormalizarUBIGEO (@UBIGEO NVARCHAR(MAX))
RETURNS NVARCHAR(6)
AS
BEGIN
 DECLARE @Codigo NVARCHAR(MAX) = LTRIM(RTRIM(@UBIGEO));
 IF @Codigo IS NULL OR @Codigo = N'' OR @Codigo LIKE N'%[^0-9]%'
  RETURN NULL;
 IF LEN(@Codigo) = 5 RETURN N'0' + @Codigo;
 IF LEN(@Codigo) = 6 RETURN @Codigo;
 RETURN NULL;
END;
GO
-- 3. PROCEDIMIENTO IPRESS.
-- Parametros: ninguno. Omite registros invalidos y elige una fila por codigo.
-- Manejo de excepciones: THROW; ROLLBACK / SAVEPOINT en transaccion propia.
CREATE OR ALTER PROCEDURE dbo.sp_ValidarCargarIPRESS
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @RegistrosInsertados INT = 0;
 BEGIN TRY
  BEGIN TRANSACTION;
  SAVE TRANSACTION PuntoIPRESS;
  ;WITH DatosValidos AS
  (
   SELECT LTRIM(RTRIM([Código_Único])) AS CodigoUnico,
   LTRIM(RTRIM([Nombre_del_establecimiento])) AS NombreEstablecimiento,
   LTRIM(RTRIM([Departamento])) AS Departamento,
   LTRIM(RTRIM([Provincia])) AS Provincia,
   LTRIM(RTRIM([Distrito])) AS Distrito,
   dbo.fn_NormalizarUBIGEO([UBIGEO]) AS UBIGEO
   FROM dbo.stg_IPRESS
  ), DatosSinDuplicados AS
  (
   SELECT *, ROW_NUMBER() OVER
    (PARTITION BY CodigoUnico ORDER BY NombreEstablecimiento,
      Departamento, Provincia, Distrito, UBIGEO) AS NumeroFila
   FROM DatosValidos
   WHERE NULLIF(CodigoUnico,N'') IS NOT NULL
    AND LEN(CodigoUnico) <= 20
    AND NULLIF(NombreEstablecimiento,N'') IS NOT NULL
    AND LEN(NombreEstablecimiento) <= 500
    AND NULLIF(Departamento,N'') IS NOT NULL
    AND LEN(Departamento) <= 100
    AND NULLIF(Provincia,N'') IS NOT NULL
    AND LEN(Provincia) <= 100
    AND NULLIF(Distrito,N'') IS NOT NULL
    AND LEN(Distrito) <= 100 AND UBIGEO IS NOT NULL
  )
  INSERT INTO dbo.IPRESS_Validado
   (CodigoUnico, NombreEstablecimiento, Departamento, Provincia,
    Distrito, UBIGEO)
  SELECT D.CodigoUnico,D.NombreEstablecimiento,D.Departamento,
   D.Provincia,D.Distrito,D.UBIGEO
  FROM DatosSinDuplicados D
  WHERE D.NumeroFila = 1
   AND NOT EXISTS
   (SELECT 1 FROM dbo.IPRESS_Validado V WITH (UPDLOCK,HOLDLOCK)
    WHERE V.CodigoUnico = D.CodigoUnico);
  SET @RegistrosInsertados = @@ROWCOUNT;
  COMMIT TRANSACTION;
  SELECT N'Carga completada correctamente' AS Resultado,
   @RegistrosInsertados AS RegistrosInsertados;
 END TRY
 BEGIN CATCH
  IF XACT_STATE() = 1
  BEGIN
   ROLLBACK TRANSACTION PuntoIPRESS;
   COMMIT TRANSACTION;
  END
  ELSE IF XACT_STATE() = -1 ROLLBACK TRANSACTION;
  THROW;
 END CATCH;
END;
GO
-- 4. PROCEDIMIENTO DAT CRED.
-- Parametros: ninguno. Convierte ordinales 1º..11º, valida y aparta
-- TODAS las filas pertenecientes a claves analiticas repetidas.
CREATE OR ALTER PROCEDURE dbo.sp_ValidarCargarDAT_CRED
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @Insertados INT=0, @Validos INT=0, @Duplicados INT=0;
 IF @@TRANCOUNT > 0
  THROW 50001,N'Ejecute el procedimiento sin una transaccion externa.',1;
 BEGIN TRY
  SELECT
   TRY_CONVERT(INT,LTRIM(RTRIM(Anio))) AS Anio,
   TRY_CONVERT(INT,LTRIM(RTRIM(NroMes))) AS NroMes,
   dbo.fn_NormalizarUBIGEO(ubigeo) AS UBIGEO,
   LTRIM(RTRIM(Departamento)) AS Departamento,
   LTRIM(RTRIM(Provincia)) AS Provincia,
   LTRIM(RTRIM(Distrito)) AS Distrito,
   LTRIM(RTRIM(GrupoEdadCred)) AS GrupoEdadCred,
   UPPER(LTRIM(RTRIM(Sexo))) AS Sexo,
   TRY_CONVERT(INT,REPLACE(REPLACE(LTRIM(RTRIM(NumControles)),N'º',N''),N'°',N'')) AS NumControles,
   TRY_CONVERT(INT,LTRIM(RTRIM(Casos))) AS Casos
  INTO #DatosConvertidos FROM dbo.stg_DAT_CRED;

  SELECT * INTO #DatosValidos FROM #DatosConvertidos
  WHERE Anio BETWEEN 2000 AND 2100 AND NroMes BETWEEN 1 AND 12
   AND UBIGEO IS NOT NULL
   AND NULLIF(Departamento,N'') IS NOT NULL AND LEN(Departamento)<=100
   AND NULLIF(Provincia,N'') IS NOT NULL AND LEN(Provincia)<=100
   AND NULLIF(Distrito,N'') IS NOT NULL AND LEN(Distrito)<=100
   AND NULLIF(GrupoEdadCred,N'') IS NOT NULL AND LEN(GrupoEdadCred)<=100
   AND Sexo IN (N'M',N'F') AND NumControles BETWEEN 1 AND 11
   AND Casos >= 0;
  SET @Validos=@@ROWCOUNT;

  ;WITH Grupos AS
  (SELECT COUNT(*) AS Cantidad FROM #DatosValidos
   GROUP BY Anio,NroMes,UBIGEO,GrupoEdadCred,Sexo,NumControles
   HAVING COUNT(*)>1)
  SELECT @Duplicados=COALESCE(SUM(Cantidad),0) FROM Grupos;

  BEGIN TRANSACTION;
  SAVE TRANSACTION PuntoDATCRED;
  ;WITH DatosUnicos AS
  (SELECT *,COUNT(*) OVER(PARTITION BY Anio,NroMes,UBIGEO,
    GrupoEdadCred,Sexo,NumControles) AS CantidadClave FROM #DatosValidos)
  INSERT INTO dbo.DAT_CRED_Validado
  (Anio,NroMes,UBIGEO,Departamento,Provincia,Distrito,GrupoEdadCred,
   Sexo,NumControles,Casos)
  SELECT D.Anio,D.NroMes,D.UBIGEO,D.Departamento,D.Provincia,
   D.Distrito,D.GrupoEdadCred,D.Sexo,D.NumControles,D.Casos
  FROM DatosUnicos D
  WHERE D.CantidadClave=1 AND NOT EXISTS
  (SELECT 1 FROM dbo.DAT_CRED_Validado V
   WHERE V.Anio=D.Anio AND V.NroMes=D.NroMes AND V.UBIGEO=D.UBIGEO
    AND V.GrupoEdadCred=D.GrupoEdadCred AND V.Sexo=D.Sexo
    AND V.NumControles=D.NumControles);
  SET @Insertados=@@ROWCOUNT;
  COMMIT TRANSACTION;
  SELECT N'Carga DAT CRED completada' AS Resultado,
   @Validos AS RegistrosValidosPorFormato,
   @Duplicados AS FilasConClaveRepetida,
   @Insertados AS RegistrosInsertados;
 END TRY
 BEGIN CATCH
  IF @@TRANCOUNT > 0
  BEGIN
   IF XACT_STATE()=1 ROLLBACK TRANSACTION PuntoDATCRED;
   ROLLBACK TRANSACTION;
  END;
  THROW;
 END CATCH;
END;
GO
-- 5. TRIGGER DML DE AUDITORIA: registra operaciones confirmadas
-- en la misma transaccion que la operacion original.
CREATE OR ALTER TRIGGER dbo.tr_Auditoria_IPRESS
ON dbo.IPRESS_Validado
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
 SET NOCOUNT ON;
 INSERT dbo.Log_Auditoria(NombreTabla,TipoOperacion,IdRegistro,UsuarioSQL,Descripcion)
 SELECT N'IPRESS_Validado',N'INSERT',CONVERT(NVARCHAR(100),I.IdIPRESS),
  ORIGINAL_LOGIN(),N'Nuevo establecimiento registrado'
 FROM inserted I LEFT JOIN deleted D ON I.IdIPRESS=D.IdIPRESS
 WHERE D.IdIPRESS IS NULL;
 INSERT dbo.Log_Auditoria(NombreTabla,TipoOperacion,IdRegistro,UsuarioSQL,Descripcion)
 SELECT N'IPRESS_Validado',N'UPDATE',CONVERT(NVARCHAR(100),I.IdIPRESS),
  ORIGINAL_LOGIN(),N'Datos del establecimiento modificados'
 FROM inserted I INNER JOIN deleted D ON I.IdIPRESS=D.IdIPRESS;
 INSERT dbo.Log_Auditoria(NombreTabla,TipoOperacion,IdRegistro,UsuarioSQL,Descripcion)
 SELECT N'IPRESS_Validado',N'DELETE',CONVERT(NVARCHAR(100),D.IdIPRESS),
  ORIGINAL_LOGIN(),N'Establecimiento eliminado'
 FROM deleted D LEFT JOIN inserted I ON D.IdIPRESS=I.IdIPRESS
 WHERE I.IdIPRESS IS NULL;
END;
GO
-- 6. TRIGGER DE INTEGRIDAD: no duplica claves; controla controles 1..11.
-- El ROLLBACK revierte tambien cualquier log de la misma transaccion.
CREATE OR ALTER TRIGGER dbo.tr_Integridad_DAT_CRED
ON dbo.DAT_CRED_Validado
AFTER INSERT, UPDATE
AS
BEGIN
 SET NOCOUNT ON;
 IF EXISTS(SELECT 1 FROM inserted WHERE NumControles NOT BETWEEN 1 AND 11)
 BEGIN
  ROLLBACK TRANSACTION;
  THROW 50002,N'Integridad: NumControles debe estar entre 1 y 11.',1;
 END;
 IF EXISTS
 (SELECT 1 FROM dbo.DAT_CRED_Validado
  GROUP BY Anio,NroMes,UBIGEO,GrupoEdadCred,Sexo,NumControles
  HAVING COUNT(*)>1)
 BEGIN
  ROLLBACK TRANSACTION;
  THROW 50003,N'Integridad: existe una clave analitica duplicada.',1;
 END;
END;
GO
-- 7. CONSULTAS DE EVIDENCIA (NO MODIFICAN DATOS).
SELECT 'IPRESS' AS Dataset,
 (SELECT COUNT(*) FROM dbo.stg_IPRESS) AS RegistrosOriginales,
 (SELECT COUNT(*) FROM dbo.IPRESS_Validado) AS RegistrosValidados
UNION ALL
SELECT 'DAT CRED',
 (SELECT COUNT(*) FROM dbo.stg_DAT_CRED),
 (SELECT COUNT(*) FROM dbo.DAT_CRED_Validado);
GO
SELECT NombreTabla,TipoOperacion,COUNT(*) AS CantidadOperaciones
FROM dbo.Log_Auditoria GROUP BY NombreTabla,TipoOperacion
ORDER BY NombreTabla,TipoOperacion;
GO
SELECT TOP (25) * FROM dbo.Log_Auditoria ORDER BY IdAuditoria DESC;
GO
SELECT name AS NombreObjeto,type_desc AS TipoObjeto FROM sys.objects
WHERE name IN (N'fn_NormalizarUBIGEO',N'sp_ValidarCargarIPRESS',
 N'sp_ValidarCargarDAT_CRED',N'tr_Auditoria_IPRESS',N'tr_Integridad_DAT_CRED')
ORDER BY type_desc,name;
GO
/*
 PRUEBAS YA REALIZADAS EN SSMS POR EL ESTUDIANTE (NO REEJECUTAR SIN NECESIDAD):
 - Prueba de funcion: '20101'->'020101', '150101'->'150101', 'ABC123'->NULL.
 - Procedimiento IPRESS: 20,819 origen; 20,793 destino; 26 filas extra por codigo repetido.
 - Procedimiento DAT CRED: 333,076 origen; 332,990 destino;
   333,076 validas por formato y 86 filas en grupos de clave repetida.
   Una reejecucion registro 0 nuevas inserciones (esperado).
 - Trigger auditoria: INSERT/UPDATE/DELETE de CodigoUnico='TEST_AUD_001'.
 - Trigger integridad: pruebas de NumControles=15 y clave duplicada rechazadas.

 LIMITACIONES DOCUMENTADAS:
 - Los intentos rechazados tras ROLLBACK no persisten en Log_Auditoria.
 - No se registran valores anteriores/nuevos de cada columna auditada.
 - La regla de desempate IPRESS selecciona una fila por codigo sin version oficial.
 - El procedimiento DAT CRED deja grupos repetidos sin resolver; no los agrega.
 - El trigger de integridad no sustituye un indice UNIQUE frente a concurrencia.
 - El SAVEPOINT existe, pero no proporciona una recuperacion parcial util del lote.
 - Se debe validar semantica y existencia real de UBIGEO con catalogo oficial.
 - Conviene registrar rechazos en una tabla separada, y restringir permisos de log.
*/
