/*
 DIRESA LA LIBERTAD — PASO 3
 Seguridad, respaldo, restauración y rendimiento (SQL Server / SQLEXPRESS)
 Versión de entrega: 16-11-2026
 ATENCIÓN: script DOCUMENTAL dividido en secciones. NO ejecutarlo íntegramente de una vez.
 Secciones A/B/C son reproducibles; D/E realizan backups y restauración,
 y deben ejecutarse individualmente, en el orden indicado.
 Los respaldos pueden sobrescribir archivos homónimos: antes de repetir, revise la ruta.
*/

/* A. CREACIÓN DE ROLES */
USE BD_DIRESA_LA_LIBERTAD;
GO
IF DATABASE_PRINCIPAL_ID(N'rol_administrador') IS NULL CREATE ROLE rol_administrador;
IF DATABASE_PRINCIPAL_ID(N'rol_analista') IS NULL CREATE ROLE rol_analista;
IF DATABASE_PRINCIPAL_ID(N'rol_auditor') IS NULL CREATE ROLE rol_auditor;
GO
/* B. PRIVILEGIOS DIFERENCIADOS */
GRANT SELECT ON dbo.stg_IPRESS TO rol_administrador;
GRANT SELECT ON dbo.stg_DAT_CRED TO rol_administrador;
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.IPRESS_Validado TO rol_administrador;
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.DAT_CRED_Validado TO rol_administrador;
GRANT SELECT ON dbo.Log_Auditoria TO rol_administrador;
GRANT EXECUTE ON dbo.sp_ValidarCargarIPRESS TO rol_administrador;
GRANT EXECUTE ON dbo.sp_ValidarCargarDAT_CRED TO rol_administrador;
GRANT SELECT ON dbo.IPRESS_Validado TO rol_analista;
GRANT SELECT ON dbo.DAT_CRED_Validado TO rol_analista;
GRANT SELECT ON dbo.Log_Auditoria TO rol_auditor;
GRANT SELECT ON dbo.IPRESS_Validado TO rol_auditor;
GRANT SELECT ON dbo.DAT_CRED_Validado TO rol_auditor;
GO
/* C. USUARIOS ACADÉMICOS SIN LOGIN: solo para EXECUTE AS USER */
IF DATABASE_PRINCIPAL_ID(N'usuario_admin') IS NULL CREATE USER usuario_admin WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'usuario_analista') IS NULL CREATE USER usuario_analista WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'usuario_auditor') IS NULL CREATE USER usuario_auditor WITHOUT LOGIN;
IF NOT EXISTS (SELECT 1 FROM sys.database_role_members m JOIN sys.database_principals r ON m.role_principal_id=r.principal_id JOIN sys.database_principals u ON m.member_principal_id=u.principal_id WHERE r.name=N'rol_administrador' AND u.name=N'usuario_admin') ALTER ROLE rol_administrador ADD MEMBER usuario_admin;
IF NOT EXISTS (SELECT 1 FROM sys.database_role_members m JOIN sys.database_principals r ON m.role_principal_id=r.principal_id JOIN sys.database_principals u ON m.member_principal_id=u.principal_id WHERE r.name=N'rol_analista' AND u.name=N'usuario_analista') ALTER ROLE rol_analista ADD MEMBER usuario_analista;
IF NOT EXISTS (SELECT 1 FROM sys.database_role_members m JOIN sys.database_principals r ON m.role_principal_id=r.principal_id JOIN sys.database_principals u ON m.member_principal_id=u.principal_id WHERE r.name=N'rol_auditor' AND u.name=N'usuario_auditor') ALTER ROLE rol_auditor ADD MEMBER usuario_auditor;
GO
/* D. COMPROBAR PERMISOS SIN CAMBIAR LOS DATOS */
BEGIN TRY
 EXECUTE AS USER = 'usuario_analista';
 SELECT USER_NAME() AS Usuario, HAS_PERMS_BY_NAME('dbo.IPRESS_Validado','OBJECT','SELECT') AS Leer,
 HAS_PERMS_BY_NAME('dbo.IPRESS_Validado','OBJECT','UPDATE') AS Modificar,
 HAS_PERMS_BY_NAME('dbo.IPRESS_Validado','OBJECT','DELETE') AS Eliminar;
 REVERT;
 EXECUTE AS USER = 'usuario_auditor';
 SELECT USER_NAME() AS Usuario, HAS_PERMS_BY_NAME('dbo.Log_Auditoria','OBJECT','SELECT') AS Leer,
 HAS_PERMS_BY_NAME('dbo.Log_Auditoria','OBJECT','INSERT') AS Insertar,
 HAS_PERMS_BY_NAME('dbo.Log_Auditoria','OBJECT','UPDATE') AS Modificar,
 HAS_PERMS_BY_NAME('dbo.Log_Auditoria','OBJECT','DELETE') AS Eliminar;
 REVERT;
 EXECUTE AS USER = 'usuario_admin';
 SELECT USER_NAME() AS Usuario, HAS_PERMS_BY_NAME('dbo.IPRESS_Validado','OBJECT','INSERT') AS Insertar,
 HAS_PERMS_BY_NAME('dbo.sp_ValidarCargarIPRESS','OBJECT','EXECUTE') AS Ejecutar,
 HAS_PERMS_BY_NAME('dbo.Log_Auditoria','OBJECT','UPDATE') AS ModificarLog;
 REVERT;
END TRY
BEGIN CATCH
 IF USER_NAME() IN ('usuario_admin','usuario_analista','usuario_auditor') REVERT;
 THROW;
END CATCH;
GO

/* E. RESPALDO FULL — EJECUTAR SOLO CUANDO SE NECESITE UNA NUEVA BASE FULL.
   NO repetir en medio de las pruebas DIFFERENTIAL: cambia su base de referencia.
   No usar FORMAT/INIT en producción sin gestión de versiones. */
USE master;
GO
DECLARE @p nvarchar(4000)=CONVERT(nvarchar(4000),SERVERPROPERTY('InstanceDefaultBackupPath'));
IF RIGHT(@p,1) <> N'\' SET @p+=N'\';
SET @p+=N'DIRESA_LA_LIBERTAD_FULL.bak';
-- Precaución: INIT reemplaza los juegos previos de respaldo de ese archivo.
BACKUP DATABASE BD_DIRESA_LA_LIBERTAD TO DISK=@p WITH INIT, FORMAT, CHECKSUM, STATS=10, NAME=N'Respaldo FULL DIRESA La Libertad';
RESTORE VERIFYONLY FROM DISK=@p WITH CHECKSUM;
GO

/* F. REGISTRO DE PRUEBA EN LA BASE ORIGINAL — DESPUÉS DEL FULL */
USE BD_DIRESA_LA_LIBERTAD;
GO
IF OBJECT_ID('dbo.Prueba_Respaldo','U') IS NULL
 CREATE TABLE dbo.Prueba_Respaldo (IdPrueba int IDENTITY(1,1) PRIMARY KEY, Descripcion nvarchar(200) NOT NULL, FechaRegistro datetime2 NOT NULL DEFAULT SYSDATETIME());
IF NOT EXISTS (SELECT 1 FROM dbo.Prueba_Respaldo WHERE Descripcion=N'Registro de prueba de restauracion diferencial')
 INSERT dbo.Prueba_Respaldo(Descripcion) VALUES (N'Registro de prueba de restauracion diferencial');
SELECT * FROM dbo.Prueba_Respaldo;
GO

/* G. DIFFERENTIAL — EJECUTAR DESPUÉS DE F; usar FULL de E sin reemplazarlo */
USE master;
GO
DECLARE @p nvarchar(4000)=CONVERT(nvarchar(4000),SERVERPROPERTY('InstanceDefaultBackupPath'));
IF RIGHT(@p,1)<>N'\' SET @p+=N'\';
SET @p+=N'DIRESA_LA_LIBERTAD_DIFF_PRUEBA.bak';
BACKUP DATABASE BD_DIRESA_LA_LIBERTAD TO DISK=@p WITH DIFFERENTIAL, INIT, CHECKSUM, STATS=10, NAME=N'DIRESA diferencial con prueba de recuperación';
RESTORE VERIFYONLY FROM DISK=@p WITH CHECKSUM;
GO
/* Comprobar la cadena: CheckpointLSN del FULL == DifferentialBaseLSN del diferencial */
SELECT database_name, type, backup_start_date, checkpoint_lsn, database_backup_lsn, differential_base_lsn
FROM msdb.dbo.backupset WHERE database_name=N'BD_DIRESA_LA_LIBERTAD' AND type IN ('D','I') ORDER BY backup_finish_date DESC;
GO

/* H. RESTAURAR A UNA BASE INDEPENDIENTE (SOLO UNA VEZ)
   Los nombres lógicos deben verificarse previamente con RESTORE FILELISTONLY.
   Se utilizaron: BD_DIRESA_LA_LIBERTAD y BD_DIRESA_LA_LIBERTAD_log.
   Si la base ya existe, cancelar y NO usar REPLACE. */
USE master;
GO
DECLARE @b nvarchar(4000)=CONVERT(nvarchar(4000),SERVERPROPERTY('InstanceDefaultBackupPath')),
        @d nvarchar(4000)=CONVERT(nvarchar(4000),SERVERPROPERTY('InstanceDefaultDataPath')),
        @l nvarchar(4000)=CONVERT(nvarchar(4000),SERVERPROPERTY('InstanceDefaultLogPath'));
IF @b IS NULL OR @d IS NULL OR @l IS NULL THROW 50030,N'Faltan rutas predeterminadas.',1;
IF RIGHT(@b,1)<>N'\' SET @b+=N'\';
IF RIGHT(@d,1)<>N'\' SET @d+=N'\';
IF RIGHT(@l,1)<>N'\' SET @l+=N'\';
IF DB_ID(N'BD_DIRESA_RESTAURACION_PRUEBA2') IS NOT NULL THROW 50031,N'La base de restauracion ya existe: no sobrescribir.',1;
DECLARE @full nvarchar(4000)=@b+N'DIRESA_LA_LIBERTAD_FULL.bak',
        @diff nvarchar(4000)=@b+N'DIRESA_LA_LIBERTAD_DIFF_PRUEBA.bak',
        @mdf nvarchar(4000)=@d+N'BD_DIRESA_RESTAURACION_PRUEBA2.mdf',
        @ldf nvarchar(4000)=@l+N'BD_DIRESA_RESTAURACION_PRUEBA2_log.ldf';
RESTORE DATABASE BD_DIRESA_RESTAURACION_PRUEBA2 FROM DISK=@full
 WITH MOVE N'BD_DIRESA_LA_LIBERTAD' TO @mdf,
      MOVE N'BD_DIRESA_LA_LIBERTAD_log' TO @ldf, NORECOVERY, CHECKSUM, STATS=10;
RESTORE DATABASE BD_DIRESA_RESTAURACION_PRUEBA2 FROM DISK=@diff WITH RECOVERY, CHECKSUM, STATS=10;
GO
/* Este bloque H ya fue ejecutado durante las pruebas: NO volver a ejecutarlo allí. */

/* I. EVIDENCIAS DE RESTAURACIÓN: SOLO CONSULTAS */
SELECT name,state_desc FROM sys.databases WHERE name IN (N'BD_DIRESA_LA_LIBERTAD',N'BD_DIRESA_RESTAURACION_PRUEBA2');
SELECT * FROM BD_DIRESA_RESTAURACION_PRUEBA2.dbo.Prueba_Respaldo;
SELECT N'IPRESS' AS Dataset,(SELECT COUNT(*) FROM BD_DIRESA_LA_LIBERTAD.dbo.IPRESS_Validado) AS Origen,(SELECT COUNT(*) FROM BD_DIRESA_RESTAURACION_PRUEBA2.dbo.IPRESS_Validado) AS Restaurado
UNION ALL SELECT N'DAT CRED',(SELECT COUNT(*) FROM BD_DIRESA_LA_LIBERTAD.dbo.DAT_CRED_Validado),(SELECT COUNT(*) FROM BD_DIRESA_RESTAURACION_PRUEBA2.dbo.DAT_CRED_Validado);
GO

/* J. ÍNDICE: EJECUTAR SOLO SI NO EXISTE */
USE BD_DIRESA_LA_LIBERTAD;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.DAT_CRED_Validado') AND name=N'IX_DAT_CRED_Anio_Mes_UBIGEO')
 CREATE NONCLUSTERED INDEX IX_DAT_CRED_Anio_Mes_UBIGEO ON dbo.DAT_CRED_Validado(Anio,NroMes,UBIGEO) INCLUDE (Departamento,Provincia,Distrito,Casos);
GO

/* K. MEDICIÓN CONTROLADA, SIN NUEVO ÍNDICE NO AGRUPADO: INDEX(0) sobre tabla con PK clustered */
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT UBIGEO,Departamento,Provincia,Distrito,SUM(Casos) AS TotalCasos
FROM dbo.DAT_CRED_Validado WITH (INDEX(0))
WHERE Anio=2017 AND NroMes=1 AND UBIGEO LIKE '13%'
GROUP BY UBIGEO,Departamento,Provincia,Distrito ORDER BY TotalCasos DESC;
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO
/* L. MEDICIÓN CON ÍNDICE, misma consulta sin hint */
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT UBIGEO,Departamento,Provincia,Distrito,SUM(Casos) AS TotalCasos
FROM dbo.DAT_CRED_Validado
WHERE Anio=2017 AND NroMes=1 AND UBIGEO LIKE '13%'
GROUP BY UBIGEO,Departamento,Provincia,Distrito ORDER BY TotalCasos DESC;
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO
/* Capturas de la sesión reportadas: 5694 vs 1 lecturas lógicas; 31 vs 0 ms CPU; 56 vs 0 ms elapsed; 16 filas ambos.
   En K el acceso fue Clustered Index Scan, en L Nonclustered Index Seek.
   Esta comparación es controlada con hint INDEX(0), NO un experimento retrospectivo exacto.
   Los '0 ms' indican resolución insuficiente, NO una reducción temporal del 100%.
*/
