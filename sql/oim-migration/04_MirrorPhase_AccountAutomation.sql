/*
  Step 0d - account automation must be off in v10 during the mirror phase
*/

-------------------------------------------------------------------
-- 1. [v10] Check: every row must show NoGenerate = 1
-------------------------------------------------------------------
SELECT j.Name, t.TableName, j.NoGenerate
FROM JobChain j JOIN DialogTable t ON t.UID_DialogTable = j.UID_DialogTable
WHERE j.Name LIKE '%PersonHasTSBAccountDef_Auto%'
   OR j.Name LIKE '%PersonHasQERResource_Auto%';

-------------------------------------------------------------------
-- 2. [v10] Account definition assignments without a migrated account
-------------------------------------------------------------------
SELECT COUNT(*) AS AssignmentsWithoutAccount
FROM PersonHasTSBAccountDef h
WHERE NOT EXISTS (SELECT 1 FROM ADSAccount a  WHERE a.UID_Person = h.UID_Person AND a.UID_TSBAccountDef = h.UID_TSBAccountDef)
  AND NOT EXISTS (SELECT 1 FROM UNSAccountB a WHERE a.UID_Person = h.UID_Person AND a.UID_TSBAccountDef = h.UID_TSBAccountDef)
  AND NOT EXISTS (SELECT 1 FROM AADUser a     WHERE a.UID_Person = h.UID_Person AND a.UID_TSBAccountDef = h.UID_TSBAccountDef);

-------------------------------------------------------------------
-- 3. [v10] Accounts not created by the mirror / changed / marked for deletion
-------------------------------------------------------------------
SELECT 'ADSAccount' AS T, XUserInserted, COUNT(*) AS N, MIN(XDateInserted) AS FirstIns, MAX(XDateInserted) AS LastIns FROM ADSAccount  GROUP BY XUserInserted
UNION ALL SELECT 'ADSContact', XUserInserted, COUNT(*), MIN(XDateInserted), MAX(XDateInserted) FROM ADSContact  GROUP BY XUserInserted
UNION ALL SELECT 'UNSAccountB', XUserInserted, COUNT(*), MIN(XDateInserted), MAX(XDateInserted) FROM UNSAccountB GROUP BY XUserInserted
UNION ALL SELECT 'AADUser',    XUserInserted, COUNT(*), MIN(XDateInserted), MAX(XDateInserted) FROM AADUser     GROUP BY XUserInserted
ORDER BY T, XUserInserted;

DECLARE @since datetime = '2026-12-01';
SELECT 'ADSAccount' AS T, COUNT(*) AS ChangedNotBySync FROM ADSAccount  WHERE XUserUpdated <> 'Synchronization' AND XDateUpdated > @since
UNION ALL SELECT 'UNSAccountB', COUNT(*) FROM UNSAccountB WHERE XUserUpdated <> 'Synchronization' AND XDateUpdated > @since
UNION ALL SELECT 'AADUser',     COUNT(*) FROM AADUser     WHERE XUserUpdated <> 'Synchronization' AND XDateUpdated > @since;

SELECT 'ADSAccount' AS T, COUNT(*) AS Marked FROM ADSAccount  WHERE XMarkedForDeletion <> 0
UNION ALL SELECT 'UNSAccountB', COUNT(*) FROM UNSAccountB WHERE XMarkedForDeletion <> 0
UNION ALL SELECT 'AADUser',     COUNT(*) FROM AADUser     WHERE XMarkedForDeletion <> 0;

-------------------------------------------------------------------
-- 4. [v10] Job queue: who picks up jobs, open DBQueue, account automation jobs
-------------------------------------------------------------------
SELECT DISTINCT ServerName FROM JobQueue WHERE ServerName IS NOT NULL;
SELECT COUNT(*) AS DBQueueOpen FROM QBMDBQueueCurrent;

SELECT JobChainName, COUNT(*) AS N
FROM JobQueue
WHERE JobChainName LIKE '%PersonHasTSBAccountDef_Auto%'
   OR JobChainName LIKE 'Created by QBMDBQueueProcess: fire event % for object type PersonHasTSBAccountDef'
   OR JobChainName LIKE 'Created by QBMDBQueueProcess: fire event % for object type UNSAccountBInUNSGroupB'
GROUP BY JobChainName;

-- delete them (test database only, job service stopped)
-- DELETE FROM JobQueue
-- WHERE JobChainName LIKE '%PersonHasTSBAccountDef_Auto%'
--    OR JobChainName LIKE 'Created by QBMDBQueueProcess: fire event % for object type PersonHasTSBAccountDef'
--    OR JobChainName LIKE 'Created by QBMDBQueueProcess: fire event % for object type UNSAccountBInUNSGroupB';
