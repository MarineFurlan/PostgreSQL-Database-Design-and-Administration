/*====================================================================
BACKUP AND RESTORE PROCEDURE
======================================================================*/

/*--------------------------------------------------------------------
01 - Backup creation
----------------------------------------------------------------------*/
.\pg_dump -h localhost -p 5432 -U postgres -d novera -F c -f "D:\DevSecOps\LABS\Databases\Local_PostgreSQL\backups\novera_2026-12-09.backup"


/*--------------------------------------------------------------------
02 - Backup file inspection
----------------------------------------------------------------------*/
Get-Item "D:\DevSecOps\LABS\Databases\Local_PostgreSQL\backups\novera_2026-12-09.backup" |
Select-Object Name, Length, LastWriteTime


/*--------------------------------------------------------------------
03 - Archive content inspection
----------------------------------------------------------------------*/
.\pg_restore --list "D:\DevSecOps\LABS\Databases\Local_PostgreSQL\backups\novera_2026-12-09.backup"


/*--------------------------------------------------------------------
04 - Restore procedure
----------------------------------------------------------------------*/
.\pg_restore -h localhost -p 5432 -U postgres -d novera_restore_test "D:\DevSecOps\LABS\Databases\Local_PostgreSQL\backups\novera_2026-12-09.backup"
