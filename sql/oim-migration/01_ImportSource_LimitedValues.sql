/*
  Step 0e - customer import sources (ImportSource limited values)
  v10 accepts in ImportSource only values listed in QBMColumnLimitedValue.
*/

-------------------------------------------------------------------
-- 1. [9.2.2] Import sources in use (Person, Department)
-------------------------------------------------------------------
SELECT 'Person' AS T, ImportSource, COUNT(*) AS N FROM Person WHERE XMarkedForDeletion = 0 GROUP BY ImportSource
UNION ALL
SELECT 'Department', ImportSource, COUNT(*) FROM Department WHERE XMarkedForDeletion = 0 GROUP BY ImportSource;

-------------------------------------------------------------------
-- 2. [source: 9.2.2 or upgraded copy] Generate INSERTs for customer values
--    Copy the Stmt column of the result and run it on v10.
--    Shipped values (module prefix) are skipped. Idempotent.
-------------------------------------------------------------------
SELECT 'IF NOT EXISTS (SELECT 1 FROM QBMColumnLimitedValue WHERE UID_QBMColumnLimitedValue = ''' + v.UID_QBMColumnLimitedValue + ''') '
     + 'INSERT INTO QBMColumnLimitedValue (UID_QBMColumnLimitedValue, UID_DialogColumn, KeyValue, KeyDisplay, OrderNumber, IsInActive, XObjectKey, XMarkedForDeletion, XDateInserted, XDateUpdated, XUserInserted, XUserUpdated) VALUES ('''
     + v.UID_QBMColumnLimitedValue + ''', ''' + v.UID_DialogColumn + ''', N''' + REPLACE(v.KeyValue, '''', '''''') + ''', N'''
     + REPLACE(ISNULL(v.KeyDisplay, ''), '''', '''''') + ''', ' + CAST(ISNULL(v.OrderNumber, 0) AS varchar(10)) + ', '
     + CAST(ISNULL(v.IsInActive, 0) AS varchar(1)) + ', ''' + v.XObjectKey + ''', 0, GETUTCDATE(), GETUTCDATE(), ''viadmin'', ''viadmin'');'
     AS Stmt, t.TableName, v.KeyValue
FROM QBMColumnLimitedValue v
JOIN DialogColumn d ON d.UID_DialogColumn = v.UID_DialogColumn
JOIN DialogTable t  ON t.UID_DialogTable  = d.UID_DialogTable
WHERE d.ColumnName = 'ImportSource'
  AND (v.UID_QBMColumnLimitedValue NOT LIKE '[A-Z][A-Z0-9][A-Z0-9]-%' OR v.UID_QBMColumnLimitedValue LIKE 'CCC-%')
ORDER BY t.TableName, v.KeyValue;

-------------------------------------------------------------------
-- 3. [v10] Check: customer values next to the shipped ones
-------------------------------------------------------------------
SELECT t.TableName, v.KeyValue, v.KeyDisplay, v.UID_QBMColumnLimitedValue
FROM QBMColumnLimitedValue v
JOIN DialogColumn d ON d.UID_DialogColumn = v.UID_DialogColumn
JOIN DialogTable t ON t.UID_DialogTable = d.UID_DialogTable
WHERE d.ColumnName = 'ImportSource'
ORDER BY t.TableName, v.KeyValue;
