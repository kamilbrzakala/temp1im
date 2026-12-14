-- Find table scripts (OnLoaded/OnSaving/OnSaved/OnDiscarding/OnDiscarded) that differ
-- between a customized database and a clean reference database.
--
-- DialogTable has no "script changed" flag, and XUserUpdated/XDateUpdated change on any
-- edit to the row, so the only reliable check is a comparison against a reference DB.
--
-- Source:    OneIM            (customized)
-- Reference: OneIM_migration  (v10 built from scratch)
-- Limitation: if the same change exists in both databases it is not reported.
-- Tested 2026-12-14: returns UNSAccountB / OnSaving (password generation commented out).

SELECT a.TableName, v.Script
FROM OneIM.dbo.DialogTable a
JOIN OneIM_migration.dbo.DialogTable b ON b.TableName = a.TableName
CROSS APPLY (VALUES
 ('OnLoaded',     CAST(a.OnLoadedScript AS nvarchar(max)),     CAST(b.OnLoadedScript AS nvarchar(max))),
 ('OnSaving',     CAST(a.OnSavingScript AS nvarchar(max)),     CAST(b.OnSavingScript AS nvarchar(max))),
 ('OnSaved',      CAST(a.OnSavedScript AS nvarchar(max)),      CAST(b.OnSavedScript AS nvarchar(max))),
 ('OnDiscarding', CAST(a.OnDiscardingScript AS nvarchar(max)), CAST(b.OnDiscardingScript AS nvarchar(max))),
 ('OnDiscarded',  CAST(a.OnDiscardedScript AS nvarchar(max)),  CAST(b.OnDiscardedScript AS nvarchar(max)))
) v(Script, Src, Ref)
WHERE ISNULL(v.Src,'') <> ISNULL(v.Ref,'')
ORDER BY a.TableName, v.Script;
