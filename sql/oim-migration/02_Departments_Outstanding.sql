/*
  Departments: outstanding (XMarkedForDeletion = 2) vs. marked for deletion (1)
  and how the mirror recipe sees them.
*/

-------------------------------------------------------------------
-- 1. [9.2.2] Distribution of XMarkedForDeletion
-------------------------------------------------------------------
SELECT XMarkedForDeletion, COUNT(*) AS N FROM Department GROUP BY XMarkedForDeletion;

-------------------------------------------------------------------
-- 2. [9.2.2] Departments by category (as the mirror filter sees them)
-------------------------------------------------------------------
SELECT CASE WHEN XMarkedForDeletion & 1 <> 0 THEN 'marked for deletion (skipped)'
            WHEN XMarkedForDeletion = 2 THEN 'outstanding (copied)'
            WHEN UID_Department LIKE '[A-Z][A-Z0-9][A-Z0-9]-%' AND UID_Department NOT LIKE 'CCC-%' THEN 'prefixed UID (skipped as shipped)'
            ELSE 'copied' END AS Category,
       ImportSource, COUNT(*) AS N
FROM Department
GROUP BY CASE WHEN XMarkedForDeletion & 1 <> 0 THEN 'marked for deletion (skipped)'
              WHEN XMarkedForDeletion = 2 THEN 'outstanding (copied)'
              WHEN UID_Department LIKE '[A-Z][A-Z0-9][A-Z0-9]-%' AND UID_Department NOT LIKE 'CCC-%' THEN 'prefixed UID (skipped as shipped)'
              ELSE 'copied' END, ImportSource
ORDER BY Category, N DESC;

-------------------------------------------------------------------
-- 3. [9.2.2] Identities per outstanding department (primary department)
-------------------------------------------------------------------
SELECT d.DepartmentName, d.FullPath, d.ImportSource, COUNT(p.UID_Person) AS Persons,
       SUM(CASE WHEN p.IsInActive = 0 THEN 1 ELSE 0 END) AS ActivePersons
FROM Department d
LEFT JOIN Person p ON p.UID_Department = d.UID_Department AND p.XMarkedForDeletion = 0
WHERE d.XMarkedForDeletion = 2
GROUP BY d.DepartmentName, d.FullPath, d.ImportSource
ORDER BY Persons DESC, d.DepartmentName;

-------------------------------------------------------------------
-- 4. [9.2.2] Secondary memberships in outstanding departments
-------------------------------------------------------------------
SELECT d.DepartmentName, COUNT(DISTINCT pid.UID_Person) AS Members
FROM Department d
JOIN PersonInDepartment pid ON pid.UID_Department = d.UID_Department AND pid.XMarkedForDeletion = 0
WHERE d.XMarkedForDeletion = 2
GROUP BY d.DepartmentName
ORDER BY Members DESC;
