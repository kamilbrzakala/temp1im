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

-------------------------------------------------------------------
-- 5. [9.2.2] What is going on with the outstanding departments
--    One row per outstanding department: when it became outstanding,
--    who still sits in it, and whether an active department with the
--    same name exists (replaced by HR with a new UID?).
-------------------------------------------------------------------
SELECT d.DepartmentName,
       d.ImportSource,
       d.XDateUpdated                                          AS DeptLastChange,
       d.XUserUpdated                                          AS DeptChangedBy,
       pd.DepartmentName                                       AS ParentDepartment,
       pd.XMarkedForDeletion                                   AS ParentState,
       COUNT(p.UID_Person)                                     AS Persons,
       SUM(CASE WHEN p.IsInActive = 0 THEN 1 ELSE 0 END)       AS ActivePersons,
       SUM(CASE WHEN p.XMarkedForDeletion = 2 THEN 1 ELSE 0 END) AS OutstandingPersons,
       MAX(p.XDateUpdated)                                     AS LastPersonChange,
       MIN(p.ImportSource)                                     AS PersonImportSource,
       (SELECT COUNT(*) FROM Department x
         WHERE x.DepartmentName = d.DepartmentName
           AND x.XMarkedForDeletion = 0)                       AS ActiveDeptSameName,
       (SELECT COUNT(*) FROM Department c
         WHERE c.UID_ParentDepartment = d.UID_Department
           AND c.XMarkedForDeletion = 0)                       AS ActiveChildDepts
FROM Department d
LEFT JOIN Department pd ON pd.UID_Department = d.UID_ParentDepartment
LEFT JOIN Person p      ON p.UID_Department = d.UID_Department AND p.XMarkedForDeletion & 1 = 0
WHERE d.XMarkedForDeletion = 2
GROUP BY d.UID_Department, d.DepartmentName, d.ImportSource, d.XDateUpdated, d.XUserUpdated,
         pd.DepartmentName, pd.XMarkedForDeletion
ORDER BY ActivePersons DESC, d.DepartmentName;

-------------------------------------------------------------------
-- 6. [9.2.2] When departments were marked outstanding (by day and user)
-------------------------------------------------------------------
SELECT CAST(XDateUpdated AS date) AS Day, XUserUpdated, ImportSource, COUNT(*) AS N
FROM Department
WHERE XMarkedForDeletion = 2
GROUP BY CAST(XDateUpdated AS date), XUserUpdated, ImportSource
ORDER BY Day DESC;

-------------------------------------------------------------------
-- 7. [9.2.2] Active identities in outstanding departments (detail)
-------------------------------------------------------------------
SELECT d.DepartmentName, p.CentralAccount, p.FirstName, p.LastName, p.PersonnelNumber,
       p.ImportSource, p.XDateUpdated AS PersonLastChange, p.XUserUpdated
FROM Person p
JOIN Department d ON d.UID_Department = p.UID_Department
WHERE d.XMarkedForDeletion = 2
  AND p.XMarkedForDeletion & 1 = 0
  AND p.IsInActive = 0
ORDER BY d.DepartmentName, p.LastName;
