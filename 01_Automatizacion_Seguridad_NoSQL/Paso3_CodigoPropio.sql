
-- ============================================
-- PASO 3: SEGURIDAD DE BASE DE DATOS
-- CREACION DE ROLES
-- ============================================

-- ROL 1: ADMINISTRADOR
IF DATABASE_PRINCIPAL_ID('rol_administrador') IS NULL
BEGIN
    CREATE ROLE rol_administrador;
END;
GO

-- ROL 2: ANALISTA DE DATOS
IF DATABASE_PRINCIPAL_ID('rol_analista') IS NULL
BEGIN
    CREATE ROLE rol_analista;
END;
GO

-- ROL 3: AUDITOR
IF DATABASE_PRINCIPAL_ID('rol_auditor') IS NULL
BEGIN
    CREATE ROLE rol_auditor;
END;
GO

-- ============================================
-- VERIFICAR LOS ROLES CREADOS
-- ============================================

SELECT
    name AS NombreRol,
    type_desc AS Tipo,
    create_date AS FechaCreacion
FROM sys.database_principals
WHERE name IN
(
    'rol_administrador',
    'rol_analista',
    'rol_auditor'
)
ORDER BY name;
GO

-- ================================================
-- PASO 3: ASIGNACION DE PRIVILEGIOS
-- PRINCIPIO: MINIMO PRIVILEGIO
-- ================================================

-- 1. ADMINISTRADOR
-- Lectura de las tablas del proyecto

GRANT SELECT ON dbo.stg_IPRESS
TO rol_administrador;

GRANT SELECT ON dbo.stg_DAT_CRED
TO rol_administrador;

GRANT SELECT, INSERT, UPDATE, DELETE
ON dbo.IPRESS_Validado
TO rol_administrador;

GRANT SELECT, INSERT, UPDATE, DELETE
ON dbo.DAT_CRED_Validado
TO rol_administrador;

GRANT SELECT ON dbo.Log_Auditoria
TO rol_administrador;

-- Ejecucion de procedimientos almacenados
GRANT EXECUTE ON dbo.sp_ValidarCargarIPRESS
TO rol_administrador;

GRANT EXECUTE ON dbo.sp_ValidarCargarDAT_CRED
TO rol_administrador;

-- 2. ANALISTA DE DATOS
-- Solamente lectura de informacion validada

GRANT SELECT ON dbo.IPRESS_Validado
TO rol_analista;

GRANT SELECT ON dbo.DAT_CRED_Validado
TO rol_analista;

-- 3. AUDITOR
-- Consulta de evidencias de auditoria

GRANT SELECT ON dbo.Log_Auditoria
TO rol_auditor;

-- Consulta de las tablas validadas para
-- contrastar la informacion con el log

GRANT SELECT ON dbo.IPRESS_Validado
TO rol_auditor;

GRANT SELECT ON dbo.DAT_CRED_Validado
TO rol_auditor;
GO

-- ================================================
-- VERIFICAR LOS PERMISOS ASIGNADOS
-- ================================================

SELECT
    USER_NAME(dp.grantee_principal_id) AS NombreRol,
    dp.permission_name AS Permiso,
    dp.state_desc AS Estado,
    OBJECT_NAME(dp.major_id) AS Objeto
FROM sys.database_permissions dp
WHERE dp.grantee_principal_id IN
(
    DATABASE_PRINCIPAL_ID('rol_administrador'),
    DATABASE_PRINCIPAL_ID('rol_analista'),
    DATABASE_PRINCIPAL_ID('rol_auditor')
)
ORDER BY
    NombreRol,
    Objeto,
    Permiso;
GO


-- Crear usuarios de prueba sin login

IF DATABASE_PRINCIPAL_ID('usuario_admin') IS NULL
    CREATE USER usuario_admin WITHOUT LOGIN;

IF DATABASE_PRINCIPAL_ID('usuario_analista') IS NULL
    CREATE USER usuario_analista WITHOUT LOGIN;

IF DATABASE_PRINCIPAL_ID('usuario_auditor') IS NULL
    CREATE USER usuario_auditor WITHOUT LOGIN;
GO

-- Asignar cada usuario a su rol correspondiente

ALTER ROLE rol_administrador
ADD MEMBER usuario_admin;

ALTER ROLE rol_analista
ADD MEMBER usuario_analista;

ALTER ROLE rol_auditor
ADD MEMBER usuario_auditor;
GO

-- Verificar la asignacion de usuarios a roles

SELECT
    R.name AS NombreRol,
    U.name AS NombreUsuario
FROM sys.database_role_members RM
INNER JOIN sys.database_principals R
    ON RM.role_principal_id = R.principal_id
INNER JOIN sys.database_principals U
    ON RM.member_principal_id = U.principal_id
WHERE R.name IN
(
    'rol_administrador',
    'rol_analista',
    'rol_auditor'
)
ORDER BY R.name;
GO



-- ==========================================
-- PRUEBA DE SEGURIDAD: ANALISTA DE DATOS
-- ==========================================

-- Simular al usuario analista
EXECUTE AS USER = 'usuario_analista';

-- Identificar el usuario actual
SELECT USER_NAME() AS UsuarioActual;

-- Comprobar los permisos efectivos
SELECT
    'IPRESS_Validado' AS Tabla,
    HAS_PERMS_BY_NAME(
        'dbo.IPRESS_Validado',
        'OBJECT',
        'SELECT'
    ) AS PuedeConsultar,
    HAS_PERMS_BY_NAME(
        'dbo.IPRESS_Validado',
        'OBJECT',
        'UPDATE'
    ) AS PuedeModificar,
    HAS_PERMS_BY_NAME(
        'dbo.IPRESS_Validado',
        'OBJECT',
        'DELETE'
    ) AS PuedeEliminar;

-- Consultar datos validados
SELECT TOP (5)
    CodigoUnico,
    NombreEstablecimiento,
    Departamento
FROM dbo.IPRESS_Validado;

-- Restaurar la identidad original
REVERT;
GO

-- Confirmar que volvimos al usuario original
SELECT USER_NAME() AS UsuarioRestaurado;



USE BD_DIRESA_LA_LIBERTAD;
GO

-- ============================================
-- PASO 3: PRUEBA DE SEGURIDAD DEL AUDITOR
-- OBJETIVO:
-- Verificar permisos de lectura y restricciones
-- sobre la tabla Log_Auditoria.
-- ============================================

BEGIN TRY

    -- Simular el usuario auditor
    EXECUTE AS USER = 'usuario_auditor';

    -- Verificar identidad actual
    SELECT USER_NAME() AS UsuarioActual;

    -- Comprobar permisos efectivos
    SELECT
        'Log_Auditoria' AS Tabla,

        HAS_PERMS_BY_NAME(
            'dbo.Log_Auditoria',
            'OBJECT',
            'SELECT'
        ) AS PuedeConsultar,

        HAS_PERMS_BY_NAME(
            'dbo.Log_Auditoria',
            'OBJECT',
            'INSERT'
        ) AS PuedeInsertar,

        HAS_PERMS_BY_NAME(
            'dbo.Log_Auditoria',
            'OBJECT',
            'UPDATE'
        ) AS PuedeModificar,

        HAS_PERMS_BY_NAME(
            'dbo.Log_Auditoria',
            'OBJECT',
            'DELETE'
        ) AS PuedeEliminar;

    -- Consultar los ultimos registros de auditoria
    SELECT TOP (5)
        IdAuditoria,
        NombreTabla,
        TipoOperacion,
        IdRegistro,
        UsuarioSQL,
        FechaOperacion,
        Descripcion
    FROM dbo.Log_Auditoria
    ORDER BY IdAuditoria DESC;

    -- Restaurar identidad original
    REVERT;

END TRY
BEGIN CATCH

    -- Restaurar contexto si ocurre un error
    IF USER_NAME() = 'usuario_auditor'
        REVERT;

    THROW;

END CATCH;
GO

-- Comprobar identidad restaurada
SELECT USER_NAME() AS UsuarioRestaurado;
GO



USE BD_DIRESA_LA_LIBERTAD;
GO

-- ============================================
-- PASO 3: PRUEBA DE SEGURIDAD DEL ADMINISTRADOR
-- OBJETIVO:
-- Verificar permisos diferenciados sin
-- modificar registros reales.
-- ============================================

BEGIN TRY

    -- Simular al usuario administrador
    EXECUTE AS USER = 'usuario_admin';

    SELECT USER_NAME() AS UsuarioActual;

    -- Permisos sobre IPRESS_Validado
    SELECT
        'IPRESS_Validado' AS Objeto,

        HAS_PERMS_BY_NAME(
            'dbo.IPRESS_Validado',
            'OBJECT',
            'SELECT'
        ) AS PuedeConsultar,

        HAS_PERMS_BY_NAME(
            'dbo.IPRESS_Validado',
            'OBJECT',
            'INSERT'
        ) AS PuedeInsertar,

        HAS_PERMS_BY_NAME(
            'dbo.IPRESS_Validado',
            'OBJECT',
            'UPDATE'
        ) AS PuedeModificar,

        HAS_PERMS_BY_NAME(
            'dbo.IPRESS_Validado',
            'OBJECT',
            'DELETE'
        ) AS PuedeEliminar;

    -- Permiso para ejecutar procedimiento
    SELECT
        'sp_ValidarCargarIPRESS' AS Objeto,

        HAS_PERMS_BY_NAME(
            'dbo.sp_ValidarCargarIPRESS',
            'OBJECT',
            'EXECUTE'
        ) AS PuedeEjecutar;

    -- Restricciones sobre auditoria
    SELECT
        'Log_Auditoria' AS Objeto,

        HAS_PERMS_BY_NAME(
            'dbo.Log_Auditoria',
            'OBJECT',
            'SELECT'
        ) AS PuedeConsultar,

        HAS_PERMS_BY_NAME(
            'dbo.Log_Auditoria',
            'OBJECT',
            'UPDATE'
        ) AS PuedeModificar,

        HAS_PERMS_BY_NAME(
            'dbo.Log_Auditoria',
            'OBJECT',
            'DELETE'
        ) AS PuedeEliminar;

    -- Restaurar usuario original
    REVERT;

END TRY
BEGIN CATCH

    -- Evitar permanecer con el usuario simulado
    IF USER_NAME() = 'usuario_admin'
        REVERT;

    THROW;

END CATCH;
GO

-- Confirmar que se restauro el usuario
SELECT USER_NAME() AS UsuarioRestaurado;
GO


USE master;
GO

-- PASO 3: Verificar configuracion para respaldos

SELECT
    name AS NombreBaseDatos,
    recovery_model_desc AS ModeloRecuperacion,
    state_desc AS Estado
FROM sys.databases
WHERE name = 'BD_DIRESA_LA_LIBERTAD';
GO

-- Consultar carpeta predeterminada de respaldos
SELECT
    SERVERPROPERTY('InstanceDefaultBackupPath')
        AS RutaPredeterminadaBackup;
GO

-- Verificar privilegios de la sesion
SELECT
    IS_SRVROLEMEMBER('sysadmin')
        AS EsAdministradorServidor,
    IS_MEMBER('db_owner')
        AS EsPropietarioBaseDatos,
    IS_MEMBER('db_backupoperator')
        AS EsOperadorBackup;
GO


-- ============================================
-- PASO 3: RESPALDO COMPLETO (FULL)
-- Base de datos: BD_DIRESA_LA_LIBERTAD
-- ============================================

DECLARE @Ruta NVARCHAR(4000);

-- Utilizar la carpeta predeterminada de SQL Server
SET @Ruta =
    CONVERT(NVARCHAR(4000),
        SERVERPROPERTY('InstanceDefaultBackupPath')
    );

-- Agregar separador si es necesario
IF RIGHT(@Ruta, 1) <> '\'
    SET @Ruta = @Ruta + '\';

-- Archivo de respaldo completo
SET @Ruta = @Ruta +
    'DIRESA_LA_LIBERTAD_FULL.bak';

-- Ejecutar respaldo FULL
BACKUP DATABASE BD_DIRESA_LA_LIBERTAD
TO DISK = @Ruta
WITH
    INIT,
    FORMAT,
    CHECKSUM,
    STATS = 10,
    NAME = 'Respaldo FULL DIRESA La Libertad';

-- Mostrar ruta del archivo generado
SELECT @Ruta AS RutaArchivoBackup;
GO


USE master;
GO

-- ============================================
-- PASO 3: VERIFICACION DEL RESPALDO FULL
-- ============================================

DECLARE @Ruta NVARCHAR(4000);

-- Obtener la carpeta predeterminada
SET @Ruta = CONVERT(
    NVARCHAR(4000),
    SERVERPROPERTY('InstanceDefaultBackupPath')
);

-- Agregar separador si hace falta
IF RIGHT(@Ruta, 1) <> '\'
    SET @Ruta = @Ruta + '\';

-- Archivo FULL generado anteriormente
SET @Ruta = @Ruta +
    'DIRESA_LA_LIBERTAD_FULL.bak';

-- Verificar el respaldo
RESTORE VERIFYONLY
FROM DISK = @Ruta
WITH CHECKSUM;
GO


USE BD_DIRESA_LA_LIBERTAD;
GO

-- ============================================
-- PASO 3: PRUEBA DE RESPALDO DIFERENCIAL
-- Crear datos posteriores al respaldo FULL
-- ============================================

IF OBJECT_ID('dbo.Prueba_Respaldo', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Prueba_Respaldo
    (
        IdPrueba INT IDENTITY(1,1) PRIMARY KEY,
        Descripcion NVARCHAR(200) NOT NULL,
        FechaRegistro DATETIME2 NOT NULL
            DEFAULT SYSDATETIME()
    );
END;
GO

-- Insertar un registro de prueba
INSERT INTO dbo.Prueba_Respaldo (Descripcion)
VALUES ('Registro creado despues del respaldo FULL');
GO

-- Verificar el registro
SELECT *
FROM dbo.Prueba_Respaldo;
GO


USE master;
GO

-- ============================================
-- PASO 3: RESPALDO DIFERENCIAL
-- Base de datos: BD_DIRESA_LA_LIBERTAD
--
-- Este respaldo depende del FULL anterior.
-- ============================================

DECLARE @Ruta NVARCHAR(4000);

-- Obtener carpeta predeterminada de respaldos
SET @Ruta = CONVERT(
    NVARCHAR(4000),
    SERVERPROPERTY('InstanceDefaultBackupPath')
);

-- Agregar separador de carpeta
IF RIGHT(@Ruta, 1) <> '\'
    SET @Ruta = @Ruta + '\';

-- Nombre del respaldo diferencial
SET @Ruta = @Ruta +
    'DIRESA_LA_LIBERTAD_DIFF.bak';

-- Ejecutar respaldo diferencial
BACKUP DATABASE BD_DIRESA_LA_LIBERTAD
TO DISK = @Ruta
WITH
    DIFFERENTIAL,
    INIT,
    CHECKSUM,
    STATS = 10,
    NAME = 'Respaldo DIFFERENTIAL DIRESA La Libertad';

-- Mostrar ruta generada
SELECT @Ruta AS RutaArchivoDiferencial;
GO


USE master;
GO

-- ============================================
-- PASO 3: VERIFICAR RESPALDO DIFERENCIAL
-- ============================================

DECLARE @Ruta NVARCHAR(4000);

-- Obtener carpeta predeterminada de SQL Server
SET @Ruta = CONVERT(
    NVARCHAR(4000),
    SERVERPROPERTY('InstanceDefaultBackupPath')
);

-- Agregar separador si es necesario
IF RIGHT(@Ruta, 1) <> '\'
    SET @Ruta = @Ruta + '\';

-- Archivo de respaldo diferencial
SET @Ruta = @Ruta +
    'DIRESA_LA_LIBERTAD_DIFF.bak';

-- Verificar integridad del respaldo
RESTORE VERIFYONLY
FROM DISK = @Ruta
WITH CHECKSUM;
GO


-- ============================================
-- PASO 3: IDENTIFICAR ARCHIVOS DEL BACKUP FULL
-- ============================================

DECLARE @Ruta NVARCHAR(4000);

-- Obtener la carpeta de respaldos
SET @Ruta = CONVERT(
    NVARCHAR(4000),
    SERVERPROPERTY('InstanceDefaultBackupPath')
);

-- Agregar separador
IF RIGHT(@Ruta, 1) <> '\'
    SET @Ruta = @Ruta + '\';

-- Archivo FULL
SET @Ruta = @Ruta +
    'DIRESA_LA_LIBERTAD_FULL.bak';

-- Mostrar los nombres logicos y fisicos
RESTORE FILELISTONLY
FROM DISK = @Ruta;
GO


-- ============================================
-- VERIFICAR RESPALDOS FULL Y DIFFERENTIAL
-- ============================================

DECLARE @Carpeta NVARCHAR(4000);
DECLARE @Full NVARCHAR(4000);
DECLARE @Diff NVARCHAR(4000);

SET @Carpeta = CONVERT(
    NVARCHAR(4000),
    SERVERPROPERTY('InstanceDefaultBackupPath')
);

IF RIGHT(@Carpeta, 1) <> '\'
    SET @Carpeta = @Carpeta + '\';

SET @Full = @Carpeta +
    'DIRESA_LA_LIBERTAD_FULL.bak';

SET @Diff = @Carpeta +
    'DIRESA_LA_LIBERTAD_DIFF.bak';

-- Información del respaldo completo
RESTORE HEADERONLY
FROM DISK = @Full;

-- Información del respaldo diferencial
RESTORE HEADERONLY
FROM DISK = @Diff;
GO



USE msdb;
GO

-- Consultar los respaldos registrados por SQL Server

SELECT TOP (10)
    database_name AS BaseDatos,
    CASE type
        WHEN 'D' THEN 'FULL'
        WHEN 'I' THEN 'DIFFERENTIAL'
        ELSE type
    END AS TipoRespaldo,
    backup_start_date AS FechaInicio,
    backup_finish_date AS FechaFinalizacion,
    checkpoint_lsn AS CheckpointLSN,
    database_backup_lsn AS DatabaseBackupLSN,
    differential_base_lsn AS DifferentialBaseLSN
FROM dbo.backupset
WHERE database_name = 'BD_DIRESA_LA_LIBERTAD'
  AND type IN ('D', 'I')
ORDER BY backup_finish_date DESC;
GO


USE master;
GO

-- Verificar las carpetas de archivos de SQL Server
SELECT
    SERVERPROPERTY('InstanceDefaultDataPath')
        AS RutaArchivosDatos,

    SERVERPROPERTY('InstanceDefaultLogPath')
        AS RutaArchivosLog;
GO

-- Comprobar si ya existe la base de prueba
SELECT
    name AS NombreBaseDatos,
    state_desc AS Estado
FROM sys.databases
WHERE name = 'BD_DIRESA_RESTAURACION_PRUEBA';
GO


-- ============================================
-- PASO 3: RESTAURACION DE PRUEBA
-- FULL + DIFFERENTIAL
-- ============================================

DECLARE @CarpetaBackup NVARCHAR(4000);
DECLARE @CarpetaDatos NVARCHAR(4000);
DECLARE @CarpetaLog NVARCHAR(4000);

DECLARE @RutaFull NVARCHAR(4000);
DECLARE @RutaDiff NVARCHAR(4000);

DECLARE @ArchivoMDF NVARCHAR(4000);
DECLARE @ArchivoLDF NVARCHAR(4000);

-- 1. Obtener rutas predeterminadas
SET @CarpetaBackup = CONVERT(NVARCHAR(4000),
    SERVERPROPERTY('InstanceDefaultBackupPath'));

SET @CarpetaDatos = CONVERT(NVARCHAR(4000),
    SERVERPROPERTY('InstanceDefaultDataPath'));

SET @CarpetaLog = CONVERT(NVARCHAR(4000),
    SERVERPROPERTY('InstanceDefaultLogPath'));

-- 2. Agregar separadores cuando sea necesario
IF RIGHT(@CarpetaBackup, 1) <> '\'
    SET @CarpetaBackup = @CarpetaBackup + '\';

IF RIGHT(@CarpetaDatos, 1) <> '\'
    SET @CarpetaDatos = @CarpetaDatos + '\';

IF RIGHT(@CarpetaLog, 1) <> '\'
    SET @CarpetaLog = @CarpetaLog + '\';

-- 3. Archivos de respaldo
SET @RutaFull = @CarpetaBackup +
    'DIRESA_LA_LIBERTAD_FULL.bak';

SET @RutaDiff = @CarpetaBackup +
    'DIRESA_LA_LIBERTAD_DIFF.bak';

-- 4. Nuevos archivos para la base de prueba
SET @ArchivoMDF = @CarpetaDatos +
    'BD_DIRESA_RESTAURACION_PRUEBA.mdf';

SET @ArchivoLDF = @CarpetaLog +
    'BD_DIRESA_RESTAURACION_PRUEBA_log.ldf';

-- 5. Evitar sobrescribir una base existente
IF DB_ID('BD_DIRESA_RESTAURACION_PRUEBA') IS NOT NULL
BEGIN
    THROW 50010,
        'La base de restauracion ya existe. Operacion cancelada.',
        1;
END;

-- 6. Restaurar respaldo FULL
RESTORE DATABASE BD_DIRESA_RESTAURACION_PRUEBA
FROM DISK = @RutaFull
WITH
    MOVE 'BD_DIRESA_LA_LIBERTAD'
        TO @ArchivoMDF,
    MOVE 'BD_DIRESA_LA_LIBERTAD_log'
        TO @ArchivoLDF,
    NORECOVERY,
    CHECKSUM,
    STATS = 10;

-- 7. Aplicar respaldo DIFFERENTIAL
RESTORE DATABASE BD_DIRESA_RESTAURACION_PRUEBA
FROM DISK = @RutaDiff
WITH
    RECOVERY,
    CHECKSUM,
    STATS = 10;

-- 8. Verificar el estado de la base restaurada
SELECT
    name AS NombreBaseDatos,
    state_desc AS Estado
FROM sys.databases
WHERE name = 'BD_DIRESA_RESTAURACION_PRUEBA';
GO
-- 1

USE master;
GO

-- Verificar ambas bases de datos
SELECT
    name AS BaseDatos,
    state_desc AS Estado
FROM sys.databases
WHERE name IN
(
    'BD_DIRESA_LA_LIBERTAD',
    'BD_DIRESA_RESTAURACION_PRUEBA'
);
GO

-- Verificar si la tabla existe en ambas bases
SELECT
    'BASE ORIGINAL' AS Ubicacion,
    OBJECT_ID(
        'BD_DIRESA_LA_LIBERTAD.dbo.Prueba_Respaldo',
        'U'
    ) AS IdTabla

UNION ALL

SELECT
    'BASE RESTAURADA',
    OBJECT_ID(
        'BD_DIRESA_RESTAURACION_PRUEBA.dbo.Prueba_Respaldo',
        'U'
    );
GO

--2
USE master;
GO

-- ============================================
-- PASO 3: VERIFICAR RESTAURACION
-- FULL + DIFFERENTIAL
-- ============================================

-- Verificar que ambas bases estan disponibles
SELECT
    name AS NombreBaseDatos,
    state_desc AS Estado
FROM sys.databases
WHERE name IN
(
    'BD_DIRESA_LA_LIBERTAD',
    'BD_DIRESA_RESTAURACION_PRUEBA'
);
GO

-- Comprobar el registro recuperado
SELECT
    IdPrueba,
    Descripcion,
    FechaRegistro
FROM BD_DIRESA_RESTAURACION_PRUEBA.dbo.Prueba_Respaldo;
GO

-- Comparar los registros de las tablas principales
SELECT
    'IPRESS' AS Dataset,
    (SELECT COUNT(*)
     FROM BD_DIRESA_LA_LIBERTAD.dbo.IPRESS_Validado)
        AS RegistrosOriginal,

    (SELECT COUNT(*)
     FROM BD_DIRESA_RESTAURACION_PRUEBA.dbo.IPRESS_Validado)
        AS RegistrosRestaurados

UNION ALL

SELECT
    'DAT CRED',
    (SELECT COUNT(*)
     FROM BD_DIRESA_LA_LIBERTAD.dbo.DAT_CRED_Validado),

    (SELECT COUNT(*)
     FROM BD_DIRESA_RESTAURACION_PRUEBA.dbo.DAT_CRED_Validado);
GO

USE BD_DIRESA_LA_LIBERTAD;
GO

-- Crear tabla para verificar los respaldos
IF OBJECT_ID('dbo.Prueba_Respaldo', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Prueba_Respaldo
    (
        IdPrueba INT IDENTITY(1,1) PRIMARY KEY,
        Descripcion NVARCHAR(200) NOT NULL,
        FechaRegistro DATETIME2
            DEFAULT SYSDATETIME()
    );
END;
GO

-- Insertar un registro de prueba solamente
-- si todavía no existe.
IF NOT EXISTS
(
    SELECT 1
    FROM dbo.Prueba_Respaldo
    WHERE Descripcion =
        'Registro de prueba de restauracion diferencial'
)
BEGIN
    INSERT INTO dbo.Prueba_Respaldo (Descripcion)
    VALUES
    (
        'Registro de prueba de restauracion diferencial'
    );
END;
GO

-- Verificar la información
SELECT *
FROM dbo.Prueba_Respaldo;
GO

-- Confirmar que la tabla existe
SELECT
    OBJECT_ID('dbo.Prueba_Respaldo', 'U')
        AS IdTabla;
GO



USE master;
GO

-- ============================================
-- NUEVO RESPALDO DIFERENCIAL
-- Incluye la tabla Prueba_Respaldo
-- ============================================

DECLARE @Ruta NVARCHAR(4000);

SET @Ruta = CONVERT(
    NVARCHAR(4000),
    SERVERPROPERTY('InstanceDefaultBackupPath')
);

IF RIGHT(@Ruta, 1) <> '\'
    SET @Ruta = @Ruta + '\';

-- Utilizar un archivo diferente para
-- conservar el respaldo diferencial anterior.
SET @Ruta = @Ruta +
    'DIRESA_LA_LIBERTAD_DIFF_PRUEBA.bak';

BACKUP DATABASE BD_DIRESA_LA_LIBERTAD
TO DISK = @Ruta
WITH
    DIFFERENTIAL,
    INIT,
    CHECKSUM,
    STATS = 10,
    NAME = 'DIRESA Diferencial con prueba de recuperacion';

SELECT @Ruta AS RutaRespaldo;
GO



USE master;
GO

-- ===============================================
-- PASO 3: RESTAURACION FULL + DIFFERENTIAL
-- BASE DE PRUEBA 2
-- ===============================================

DECLARE @CarpetaBackup NVARCHAR(4000);
DECLARE @CarpetaDatos NVARCHAR(4000);
DECLARE @CarpetaLog NVARCHAR(4000);

DECLARE @RutaFull NVARCHAR(4000);
DECLARE @RutaDiff NVARCHAR(4000);

DECLARE @ArchivoMDF NVARCHAR(4000);
DECLARE @ArchivoLDF NVARCHAR(4000);

-- 1. Obtener las rutas de SQL Server
SET @CarpetaBackup = CONVERT(
    NVARCHAR(4000),
    SERVERPROPERTY('InstanceDefaultBackupPath')
);

SET @CarpetaDatos = CONVERT(
    NVARCHAR(4000),
    SERVERPROPERTY('InstanceDefaultDataPath')
);

SET @CarpetaLog = CONVERT(
    NVARCHAR(4000),
    SERVERPROPERTY('InstanceDefaultLogPath')
);

-- 2. Agregar separadores
IF RIGHT(@CarpetaBackup, 1) <> '\'
    SET @CarpetaBackup = @CarpetaBackup + '\';

IF RIGHT(@CarpetaDatos, 1) <> '\'
    SET @CarpetaDatos = @CarpetaDatos + '\';

IF RIGHT(@CarpetaLog, 1) <> '\'
    SET @CarpetaLog = @CarpetaLog + '\';

-- 3. Archivos de respaldo
SET @RutaFull = @CarpetaBackup +
    'DIRESA_LA_LIBERTAD_FULL.bak';

SET @RutaDiff = @CarpetaBackup +
    'DIRESA_LA_LIBERTAD_DIFF_PRUEBA.bak';

-- 4. Archivos fisicos de la nueva base
SET @ArchivoMDF = @CarpetaDatos +
    'BD_DIRESA_RESTAURACION_PRUEBA2.mdf';

SET @ArchivoLDF = @CarpetaLog +
    'BD_DIRESA_RESTAURACION_PRUEBA2_log.ldf';

-- 5. Evitar sobrescribir bases existentes
IF DB_ID('BD_DIRESA_RESTAURACION_PRUEBA2') IS NOT NULL
BEGIN
    THROW 50020,
        'La base de restauracion PRUEBA2 ya existe.',
        1;
END;

-- 6. Restaurar FULL sin recuperar todavia
RESTORE DATABASE BD_DIRESA_RESTAURACION_PRUEBA2
FROM DISK = @RutaFull
WITH
    MOVE 'BD_DIRESA_LA_LIBERTAD'
        TO @ArchivoMDF,
    MOVE 'BD_DIRESA_LA_LIBERTAD_log'
        TO @ArchivoLDF,
    NORECOVERY,
    CHECKSUM,
    STATS = 10;

-- 7. Aplicar el nuevo DIFFERENTIAL
RESTORE DATABASE BD_DIRESA_RESTAURACION_PRUEBA2
FROM DISK = @RutaDiff
WITH
    RECOVERY,
    CHECKSUM,
    STATS = 10;

-- 8. Comprobar el estado final
SELECT
    name AS NombreBaseDatos,
    state_desc AS Estado
FROM sys.databases
WHERE name = 'BD_DIRESA_RESTAURACION_PRUEBA2';
GO



USE master;
GO

-- ============================================
-- PASO 3: VERIFICACION DE RESTAURACION
-- FULL + DIFFERENTIAL
-- ============================================

-- 1. Verificar que ambas bases estan ONLINE
SELECT
    name AS BaseDatos,
    state_desc AS Estado
FROM sys.databases
WHERE name IN
(
    'BD_DIRESA_LA_LIBERTAD',
    'BD_DIRESA_RESTAURACION_PRUEBA2'
);
GO

-- 2. Verificar si la tabla de prueba se recupero
SELECT
    OBJECT_ID(
        'BD_DIRESA_RESTAURACION_PRUEBA2.dbo.Prueba_Respaldo',
        'U'
    ) AS IdTablaRestaurada;
GO

-- 3. Consultar el registro recuperado
SELECT
    IdPrueba,
    Descripcion,
    FechaRegistro
FROM BD_DIRESA_RESTAURACION_PRUEBA2.dbo.Prueba_Respaldo;
GO

-- 4. Comparar las cantidades de registros
SELECT
    'IPRESS' AS Dataset,
    (SELECT COUNT(*)
     FROM BD_DIRESA_LA_LIBERTAD.dbo.IPRESS_Validado)
        AS RegistrosOriginales,
    (SELECT COUNT(*)
     FROM BD_DIRESA_RESTAURACION_PRUEBA2.dbo.IPRESS_Validado)
        AS RegistrosRestaurados

UNION ALL

SELECT
    'DAT CRED',
    (SELECT COUNT(*)
     FROM BD_DIRESA_LA_LIBERTAD.dbo.DAT_CRED_Validado),
    (SELECT COUNT(*)
     FROM BD_DIRESA_RESTAURACION_PRUEBA2.dbo.DAT_CRED_Validado);
GO



USE BD_DIRESA_LA_LIBERTAD;
GO

-- ============================================
-- PASO 3: ANALISIS DE RENDIMIENTO
-- PRUEBA ANTES DE CREAR EL INDICE
-- ============================================

-- Mostrar lecturas logicas
SET STATISTICS IO ON;

-- Mostrar tiempos de ejecucion
SET STATISTICS TIME ON;

-- Consulta critica: casos CRED por distrito
SELECT
    UBIGEO,
    Departamento,
    Provincia,
    Distrito,
    SUM(Casos) AS TotalCasos
FROM dbo.DAT_CRED_Validado
WHERE Anio = 2017
  AND NroMes = 1
  AND UBIGEO LIKE '13%'
GROUP BY
    UBIGEO,
    Departamento,
    Provincia,
    Distrito
ORDER BY TotalCasos DESC;

-- Desactivar las mediciones
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO



-- ================================================
-- PASO 3: CREACION DE INDICE
-- OBJETIVO:
-- Mejorar las consultas por año, mes y UBIGEO
-- sobre DAT_CRED_Validado.
-- ================================================

IF NOT EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_DAT_CRED_Anio_Mes_UBIGEO'
      AND object_id = OBJECT_ID('dbo.DAT_CRED_Validado')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_DAT_CRED_Anio_Mes_UBIGEO
    ON dbo.DAT_CRED_Validado
    (
        Anio,
        NroMes,
        UBIGEO
    )
    INCLUDE
    (
        Departamento,
        Provincia,
        Distrito,
        Casos
    );
END;
GO

-- Verificar que el indice se creo
SELECT
    name AS NombreIndice,
    type_desc AS TipoIndice,
    is_disabled AS EstaDeshabilitado
FROM sys.indexes
WHERE object_id = OBJECT_ID('dbo.DAT_CRED_Validado')
  AND name = 'IX_DAT_CRED_Anio_Mes_UBIGEO';
GO



USE BD_DIRESA_LA_LIBERTAD;
GO

-- ============================================
-- PASO 3: PRUEBA DESPUES DEL INDICE
-- Indice: IX_DAT_CRED_Anio_Mes_UBIGEO
-- ============================================

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-- Misma consulta utilizada ANTES del indice
SELECT
    UBIGEO,
    Departamento,
    Provincia,
    Distrito,
    SUM(Casos) AS TotalCasos
FROM dbo.DAT_CRED_Validado
WHERE Anio = 2017
  AND NroMes = 1
  AND UBIGEO LIKE '13%'
GROUP BY
    UBIGEO,
    Departamento,
    Provincia,
    Distrito
ORDER BY TotalCasos DESC;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- ============================================
-- PRUEBA COMPARATIVA SIN INDICE NO AGRUPADO
-- No elimina ni modifica el indice existente.
-- ============================================

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT
    UBIGEO,
    Departamento,
    Provincia,
    Distrito,
    SUM(Casos) AS TotalCasos
FROM dbo.DAT_CRED_Validado
    WITH (INDEX(0))
WHERE Anio = 2017
  AND NroMes = 1
  AND UBIGEO LIKE '13%'
GROUP BY
    UBIGEO,
    Departamento,
    Provincia,
    Distrito
ORDER BY TotalCasos DESC;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO



-- ============================================
-- PASO 3: VERIFICACION FINAL DE SEGURIDAD
-- Permisos efectivos del usuario auditor
-- ============================================

BEGIN TRY

    EXECUTE AS USER = 'usuario_auditor';

    SELECT
        USER_NAME() AS UsuarioEvaluado,

        HAS_PERMS_BY_NAME(
            'dbo.Log_Auditoria',
            'OBJECT',
            'SELECT'
        ) AS PuedeConsultarLog,

        HAS_PERMS_BY_NAME(
            'dbo.Log_Auditoria',
            'OBJECT',
            'INSERT'
        ) AS PuedeInsertarLog,

        HAS_PERMS_BY_NAME(
            'dbo.Log_Auditoria',
            'OBJECT',
            'UPDATE'
        ) AS PuedeModificarLog,

        HAS_PERMS_BY_NAME(
            'dbo.Log_Auditoria',
            'OBJECT',
            'DELETE'
        ) AS PuedeEliminarLog;

    REVERT;

END TRY
BEGIN CATCH

    IF USER_NAME() = 'usuario_auditor'
        REVERT;

    THROW;

END CATCH;
GO

