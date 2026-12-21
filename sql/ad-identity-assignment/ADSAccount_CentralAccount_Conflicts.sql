-- Read only. Run against the One Identity Manager database.

-- 1) Unlinked AD accounts whose login name is already the CentralAccount of an identity.
--    Creating an identity for these accounts fails: CentralAccount must be unique.
SELECT d.Ident_Domain, a.SAMAccountName, a.cn AS UnlinkedAccount, a.Mail AS AccountMail,
       p.InternalName AS ExistingIdentity, p.DefaultEmailAddress AS IdentityMail, p.ImportSource,
       (SELECT COUNT(*) FROM ADSAccount x WHERE x.UID_Person = p.UID_Person) AS LinkedADAccounts
FROM ADSAccount a
JOIN ADSDomain d ON d.UID_ADSDomain = a.UID_ADSDomain
JOIN Person p ON p.CentralAccount = a.SAMAccountName
WHERE a.UID_Person IS NULL AND a.AccountDisabled = 0 AND a.NeverConnectToPerson = 0
ORDER BY a.SAMAccountName;

-- 2) Account definition, default manage level and matching rule per domain.
--    ITDataUsage = 1: AD properties are overwritten from the identity.
SELECT d.Ident_Domain, ad.Ident_TSBAccountDef AS AccountDefinition,
       b.Ident_TSBBehavior AS DefaultManageLevel, b.ITDataUsage,
       CAST(d.AccountToPersonMatchingRule AS nvarchar(max)) AS MatchingRule
FROM ADSDomain d
LEFT JOIN TSBAccountDef ad ON ad.UID_TSBAccountDef = d.UID_TSBAccountDef
LEFT JOIN TSBBehavior b ON b.UID_TSBBehavior = ad.UID_TSBBehaviorDefault;
