/* Manager recertification: policy conditions and read-only pre-checks (OIM v10) */

-- 1. Policy condition, procedure "System role membership attestation" (PersonHasESet)
--    Paste only the condition into the attestation policy.
/*
XOrigin > 0
AND EXISTS (SELECT 1 FROM Person p
            WHERE p.UID_Person = PersonHasESet.UID_Person
              AND p.IsInActive = 0)
*/

-- 2. Policy condition, procedure "System entitlement membership attestation" (UNSAccountInUNSGroup)
--    XOrigin bit 1 = direct assignment
/*
XOrigin & 1 = 1
AND EXISTS (SELECT 1 FROM UNSAccount a
            JOIN Person p ON p.UID_Person = a.UID_Person
            WHERE a.UID_UNSAccount = UNSAccountInUNSGroup.UID_UNSAccount
              AND p.IsInActive = 0)
*/

-- 3. Expected number of cases per manager (Manager NULL = nobody can approve)
SELECT 'System roles' AS Scope, m.InternalName AS Manager, COUNT(*) AS Cases
FROM PersonHasESet x
JOIN Person p ON p.UID_Person = x.UID_Person AND p.IsInActive = 0
LEFT JOIN HelperHeadPerson h ON h.UID_Person = p.UID_Person AND h.XOrigin > 0
LEFT JOIN Person m ON m.UID_Person = h.UID_PersonHead
WHERE x.XOrigin > 0
GROUP BY m.InternalName
UNION ALL
SELECT 'Direct entitlements', m.InternalName, COUNT(*)
FROM UNSAccountInUNSGroup x
JOIN UNSAccount a ON a.UID_UNSAccount = x.UID_UNSAccount
JOIN Person p ON p.UID_Person = a.UID_Person AND p.IsInActive = 0
LEFT JOIN HelperHeadPerson h ON h.UID_Person = p.UID_Person AND h.XOrigin > 0
LEFT JOIN Person m ON m.UID_Person = h.UID_PersonHead
WHERE x.XOrigin & 1 = 1
GROUP BY m.InternalName
ORDER BY 1, 3 DESC;

-- 4. Active identities in scope without a manager
SELECT p.InternalName, p.CentralAccount
FROM Person p
WHERE p.IsInActive = 0
  AND NOT EXISTS (SELECT 1 FROM HelperHeadPerson h
                  WHERE h.UID_Person = p.UID_Person AND h.XOrigin > 0)
  AND (EXISTS (SELECT 1 FROM PersonHasESet x
               WHERE x.UID_Person = p.UID_Person AND x.XOrigin > 0)
    OR EXISTS (SELECT 1 FROM UNSAccount a
               JOIN UNSAccountInUNSGroup x ON x.UID_UNSAccount = a.UID_UNSAccount
                                          AND x.XOrigin & 1 = 1
               WHERE a.UID_Person = p.UID_Person));

-- 5. Direct entitlements on accounts not linked to an identity (never reach a manager)
SELECT COUNT(*) AS DirectOnUnlinkedAccounts
FROM UNSAccountInUNSGroup x
JOIN UNSAccount a ON a.UID_UNSAccount = x.UID_UNSAccount
WHERE x.XOrigin & 1 = 1 AND a.UID_Person IS NULL;
