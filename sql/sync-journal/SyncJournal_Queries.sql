/*
  Synchronization Editor "Logs" -> direct SQL
  ------------------------------------------------------------
  The Logs node in the Synchronization Editor reads the sync journal
  from these tables and renders it as a report:

    DPRJournal          one row per sync run
    DPRJournalSetup     run settings (report "Setup" section)
    DPRJournalMessage   info / warning / error messages
    DPRJournalObject    processed objects (method, direction)
    DPRJournalProperty  old / new value per property
    DPRJournalFailure   failed objects with reason

  How much lands in Object / Property depends on the logging level
  set on the start info and system connections.
*/

-------------------------------------------------------------------
-- 1. List sync runs (the Logs list)
-------------------------------------------------------------------
SELECT j.UID_DPRJournal, j.ProjectionConfigDisplay, j.ProjectionStartInfoDisplay,
       j.ProjectionState, j.CreationTime, j.CompletionTime,
       DATEDIFF(SECOND, j.CreationTime, j.CompletionTime) AS DurationSec,
       j.CausingEntityDisplay, j.JobId
FROM DPRJournal j
ORDER BY j.CreationTime DESC;

-------------------------------------------------------------------
-- Pick a run for the queries below
-------------------------------------------------------------------
DECLARE @j varchar(38) = '<UID_DPRJournal>';

-------------------------------------------------------------------
-- 2. Run settings
-------------------------------------------------------------------
SELECT s.OptionContextDisplay, s.OptionContext, s.OptionName, s.OptionValue
FROM DPRJournalSetup s
WHERE s.UID_DPRJournal = @j
ORDER BY s.OptionContext, s.OptionName;

-------------------------------------------------------------------
-- 3. Messages in report order
-------------------------------------------------------------------
SELECT m.SequenceNumber, m.MessageType, m.MessageContext, m.MessageSource,
       m.MessageString, m.MessageParameter1, m.MessageParameter2
FROM DPRJournalMessage m
WHERE m.UID_DPRJournal = @j
ORDER BY m.SequenceNumber;

-------------------------------------------------------------------
-- 4. Processed objects with changed properties
-------------------------------------------------------------------
SELECT o.SequenceNumber,
       CASE o.IsImport WHEN 1 THEN 'Import' ELSE 'Export' END AS Direction,
       o.Method, o.SchemaTypeName, o.ObjectDisplay, o.ObjectState,
       p.PropertyName,
       CASE WHEN p.IsOldValueFull = 1 THEN p.OldValueFull ELSE p.OldValueShort END AS OldValue,
       CASE WHEN p.IsNewValueFull = 1 THEN p.NewValueFull ELSE p.NewValueShort END AS NewValue
FROM DPRJournalObject o
LEFT JOIN DPRJournalProperty p ON p.UID_DPRJournalObject = o.UID_DPRJournalObject
WHERE o.UID_DPRJournal = @j
ORDER BY o.SequenceNumber, p.PropertyName;

-------------------------------------------------------------------
-- 5. Failures only
-------------------------------------------------------------------
SELECT f.ProjectionStepDisplay, f.SchemaTypeName, f.ObjectDisplay,
       f.ObjectIdentifier, f.ObjectState, f.Reason
FROM DPRJournalFailure f
WHERE f.UID_DPRJournal = @j;

-------------------------------------------------------------------
-- 6. Summary per type / method / direction
-------------------------------------------------------------------
SELECT o.SchemaTypeName, o.Method,
       CASE o.IsImport WHEN 1 THEN 'Import' ELSE 'Export' END AS Direction,
       COUNT(*) AS Cnt
FROM DPRJournalObject o
WHERE o.UID_DPRJournal = @j
GROUP BY o.SchemaTypeName, o.Method, o.IsImport
ORDER BY o.SchemaTypeName, o.Method;
