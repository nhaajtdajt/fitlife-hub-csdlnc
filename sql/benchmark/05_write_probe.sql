-- Cost of maintaining an included end-date column, NOT the full transfer API.
-- Only in isolated DB. Roll back every invocation; no IDENTITY INSERT/sequence drift.
SET XACT_ABORT ON;
BEGIN TRY
 BEGIN TRANSACTION;
 UPDATE dbo.LICH_SU_CONG_TAC SET NgayKetThuc=@ReferenceDate
 WHERE MaNV=@MaNV AND NgayKetThuc IS NULL AND NgayBatDau<=@ReferenceDate;
 DECLARE @Affected INT=@@ROWCOUNT,@Bytes BIGINT;
 SELECT @Bytes=database_transaction_log_bytes_used FROM sys.dm_tran_database_transactions d
 JOIN sys.dm_tran_current_transaction t ON d.transaction_id=t.transaction_id
 WHERE d.database_id=DB_ID();
 SELECT @Affected AS AffectedRows,@Bytes AS LogBytes;
 ROLLBACK;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK;
 THROW;
END CATCH;
