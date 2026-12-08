/*
  [9.2.2] Target system data that v10 rejects or the mirror skips
*/

-- target system kinds the account definitions point to
SELECT SUBSTRING(ObjectKeyTargetSystem, CHARINDEX('<T>', ObjectKeyTargetSystem) + 3,
       CHARINDEX('</T>', ObjectKeyTargetSystem) - CHARINDEX('<T>', ObjectKeyTargetSystem) - 3) AS RootTable,
       COUNT(*) AS AccountDefs
FROM TSBAccountDef
WHERE XMarkedForDeletion = 0
GROUP BY SUBSTRING(ObjectKeyTargetSystem, CHARINDEX('<T>', ObjectKeyTargetSystem) + 3,
       CHARINDEX('</T>', ObjectKeyTargetSystem) - CHARINDEX('<T>', ObjectKeyTargetSystem) - 3);

-- target system types with the identifier of a shipped type (SCIM)
SELECT n.UID_DPRNameSpace, n.Ident_DPRNameSpace, n.DisplayName, COUNT(r.UID_UNSRootB) AS UNSRoots
FROM DPRNameSpace n
LEFT JOIN UNSRootB r ON r.UID_DPRNameSpace = n.UID_DPRNameSpace
WHERE n.Ident_DPRNameSpace = 'SCIM'
GROUP BY n.UID_DPRNameSpace, n.Ident_DPRNameSpace, n.DisplayName;

-- Entra ID volume
SELECT 'AADOrganization' AS T, COUNT(*) AS N FROM AADOrganization WHERE XMarkedForDeletion = 0
UNION ALL SELECT 'AADUser',  COUNT(*) FROM AADUser  WHERE XMarkedForDeletion = 0
UNION ALL SELECT 'AADGroup', COUNT(*) FROM AADGroup WHERE XMarkedForDeletion = 0;

-- AD groups with cn over 64 characters (v10 limit, skipped)
SELECT UID_ADSGroup, cn, LEN(cn) AS Len
FROM ADSGroup
WHERE XMarkedForDeletion = 0 AND LEN(cn) > 64;

-- computer memberships: computer missing or deleted
SELECT CASE WHEN m.UID_ADSMachine IS NULL THEN 'no machine'
            WHEN m.XMarkedForDeletion = 1 THEN 'machine deleted' ELSE 'ok' END AS State, COUNT(*) AS N
FROM ADSMachineInADSGroup g
LEFT JOIN ADSMachine m ON m.UID_ADSMachine = g.UID_ADSMachine
WHERE g.XMarkedForDeletion = 0 AND g.XOrigin & 1 = 1
GROUP BY CASE WHEN m.UID_ADSMachine IS NULL THEN 'no machine'
              WHEN m.XMarkedForDeletion = 1 THEN 'machine deleted' ELSE 'ok' END;

-- custom target system groups without a valid UID (name used as UID)
SELECT g.UID_UNSGroupB, g.cn, r.Ident_UNSRoot
FROM UNSGroupB g JOIN UNSRootB r ON r.UID_UNSRootB = g.UID_UNSRootB
WHERE g.XMarkedForDeletion = 0
  AND TRY_CONVERT(uniqueidentifier, g.UID_UNSGroupB) IS NULL
  AND g.UID_UNSGroupB NOT LIKE '[A-Z][A-Z0-9][A-Z0-9]-%';

-- custom target system accounts with a duplicate DN
SELECT DistinguishedName, COUNT(*) AS N, STRING_AGG(cn, ' | ') AS Accounts
FROM UNSAccountB
WHERE XMarkedForDeletion = 0
GROUP BY DistinguishedName
HAVING COUNT(*) > 1;

SELECT a.UID_UNSAccountB, a.cn, a.AccountName, a.XDateInserted, a.XDateUpdated,
       p.CentralAccount, p.FirstName + ' ' + p.LastName AS Identity, p.IsInActive
FROM UNSAccountB a
LEFT JOIN Person p ON p.UID_Person = a.UID_Person
WHERE a.DistinguishedName LIKE 'CN=CShi,CN=Users,CN=PolyPaths_ALM,%';

-- [v10] Entra ID user identities: created by v10 itself
SELECT COUNT(*) AS Identities, COUNT(DISTINCT UID_AADUser) AS Users FROM AADUserIdentity;

-- [v10] behavior rows left without their account definition
SELECT b.UID_TSBAccountDef, b.UID_TSBBehavior, d.Ident_TSBAccountDef
FROM TSBAccountDefHasBehavior b
LEFT JOIN TSBAccountDef d ON d.UID_TSBAccountDef = b.UID_TSBAccountDef
WHERE d.UID_TSBAccountDef IS NULL;
