/*
  [v10] Review a mirror run without opening the report
  (the report renders every logged change and can run out of memory).
*/

-------------------------------------------------------------------
-- 1. Last runs
-------------------------------------------------------------------
SELECT TOP 20 UID_DPRJournal, ProjectionConfigDisplay, ProjectionStartInfoDisplay, ProjectionState,
       CreationTime, CompletionTime
FROM DPRJournal
ORDER BY CreationTime DESC;

-------------------------------------------------------------------
-- 2. Errors grouped by cause (set the run)
-------------------------------------------------------------------
DECLARE @j varchar(38) = '<UID_DPRJournal>';

SELECT ProjectionStepDisplay, LEFT(Reason, 300) AS Reason, COUNT(*) AS N
FROM DPRJournalFailure
WHERE UID_DPRJournal = @j
GROUP BY ProjectionStepDisplay, LEFT(Reason, 300)
ORDER BY N DESC;

-- all failed objects
SELECT ProjectionStepDisplay, ObjectState, ObjectDisplay, Reason
FROM DPRJournalFailure
WHERE UID_DPRJournal = @j
ORDER BY ProjectionStepDisplay, ObjectDisplay;

-- objects per step and run messages
SELECT SchemaTypeName, Method, ObjectState, COUNT(*) AS N
FROM DPRJournalObject
WHERE UID_DPRJournal = @j
GROUP BY SchemaTypeName, Method, ObjectState;

SELECT SequenceNumber, MessageType, MessageContext, MessageString
FROM DPRJournalMessage
WHERE UID_DPRJournal = @j
ORDER BY SequenceNumber;

-------------------------------------------------------------------
-- 3. Errors of the last run of one recipe (here: 1 Base data)
-------------------------------------------------------------------
SELECT f.ProjectionStepDisplay, LEFT(f.Reason, 300) AS Reason, COUNT(*) AS N
FROM DPRJournalFailure f
WHERE f.UID_DPRJournal = (SELECT TOP 1 UID_DPRJournal FROM DPRJournal
                          WHERE ProjectionConfigDisplay LIKE '%1 Base data%' ORDER BY CreationTime DESC)
GROUP BY f.ProjectionStepDisplay, LEFT(f.Reason, 300)
ORDER BY N DESC;
