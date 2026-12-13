-- A statement may start while another transaction is deactivating a parent.
-- Take a fresh READ COMMITTED snapshot after acquiring the shared catalog lock.
alter function campus_private.academic_labels(uuid,uuid,uuid,boolean) volatile;
