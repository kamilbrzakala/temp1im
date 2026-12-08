# Builds the recipe VB scripts and one installer from CCC-OIMMirror.base.vb
# Each recipe = one Synchronization Editor project template (row in DPRTemplate).
# LAYERS is the global load order shared by all recipes: a foreign key that points to a table
# loaded later is filled by the recipe that loads that table (steps named <table>_Refs).
import os
here = os.path.dirname(os.path.abspath(__file__))
base = open(os.path.join(here, 'CCC-OIMMirror.base.vb')).read()

ROLE_VIEWS = 'Org|Department|Locality|ProfitCenter|AERole|ITShopOrg|ITShopSrc'

# (key, entries) in load order
LAYERS = [
    ('BASE', ['FirmPartner', 'AccCostElement', 'FunctionalArea', 'CHSConnectorRoot',
              'OrgType', 'OrgRoot', 'OrgRootAssign', 'ESetType', 'QERResourceType', 'TSBBehavior',
              'Locality', 'ProfitCenter', 'Department']),
    ('PERSON', ['Person']),
    # service items come before system roles and account definitions (both need UID_AccProduct)
    ('ROLES', ['AERole', 'Org',
               'QERTermsOfUse', 'AccProductParamCategory', 'AccProductParameter',
               'AccProductGroup', 'AccProduct', 'AccProductInAccProduct', 'AccProductDependencies',
               'ESet', 'ESetExcludesESet']),
    ('ITSHOP', ['PWOState', 'PWODecisionRule', 'PWODecisionRuleRulerDetect', 'PWODecisionSubMethod', 'PWODecisionStep',
                'QERWorkingMethod', 'QERWorkingStep', 'PWODecisionMethod',
                'QERResource', 'QERReuse', 'QERReuseUS', 'QERAssign', 'ITShopSrc', 'ITShopOrg']),
    # account definitions point to their target system root (ObjectKeyTargetSystem, mandatory)
    # AADSubSku is a possible target of ObjectKeyTargetSystem too, so it has to be here (not in 6c)
    ('TSROOT', ['DPRNameSpace', 'ADSForest', 'ADSDomain', 'ADSContainer', 'UNSRootB', 'UNSContainerB',
                'AADOrganization', 'AADSubSku',
                'TSBAccountDef', 'TSBAccountDefHasBehavior', 'TSBITData', 'TSBITDataMapping']),
    ('ADS', ['ADSGroup', 'ADSGroupInADSGroup', 'ADSAccount', 'ADSAccountInADSGroup',
             'ADSContact', 'ADSMachine', 'ADSContactInADSGroup', 'ADSMachineInADSGroup']),
    ('UNS', ['UNSItemB', 'UNSGroupB', 'UNSGroupBInUNSGroupB', 'UNSAccountB',
             'UNSAccountBInUNSGroupB', 'UNSAccountBHasUNSItemB', 'UNSGroupBHasUnsItemB']),
    # Entra ID: main objects first, then every other AAD table (memberships, plans, roles, ...)
    # AADUserIdentity is created by v10 itself for every user account, so it is not copied
    ('AAD', ['AADServicePlan', 'AADDirectoryRole', 'AADGroup', 'AADUser',
             'AADApplication', 'AADServicePrincipal', 'AADAppRole', 'AADAppRoleAssignment',   # app roles need their service principal (mandatory)
             're:^AAD(?!UserIdentity$).+$']),
    # dynamic roles can point to any role type incl. IT Shop nodes (ObjectKeyBaseTree, mandatory)
    ('ASSIGN', ['DynamicGroup', 're:^PersonIn(Department|Locality|ProfitCenter|Org|AERole|ITShopOrg)$',
                'PersonHasESet', 'PersonHasQERResource', 'PersonHasQERReuse', 'PersonHasQERReuseUS', 'PersonHasQERAssign',
                'PersonHasTSBAccountDef',
                're:^(%s)Has.+$' % ROLE_VIEWS,
                'ESetHasEntitlement']),
]

# never copy the mirror's own placeholder roots
EXTRA_FILTERS = {
    # also skip customer types whose identifier is taken by a shipped type (e.g. own 'SCIM' vs 'SCIM Interface')
    'DPRNameSpace': "Ident_DPRNameSpace <> 'OIMMIRROR' AND Ident_DPRNameSpace NOT IN (SELECT s.Ident_DPRNameSpace FROM DPRNameSpace s"
                    " WHERE s.UID_DPRNameSpace LIKE '[A-Z][A-Z0-9][A-Z0-9]-%' AND s.UID_DPRNameSpace NOT LIKE 'CCC-%')",
    # outstanding departments are not copied (identities in them come without a department, see SPLITS)
    'Department': "XMarkedForDeletion = 0",
    # v10 allows max. 64 characters (9.2 has longer names of deprovisioned groups)
    'ADSGroup': "LEN(cn) <= 64",
    # app-scoped role assignments: the scope cannot be written by the synchronization, they come with the first Entra ID sync
    'AADScopedRLAsgn': "ObjectKeyAppScope IS NULL",
    # v10 checks the UID format: some connectors used the group name as UID (Nexpose, Tripwire, S2)
    'UNSGroupB': "TRY_CONVERT(uniqueidentifier, UID_UNSGroupB) IS NOT NULL OR UID_UNSGroupB LIKE '[A-Z][A-Z0-9][A-Z0-9]-%'",
    'UNSRootB': "UID_DPRNameSpace NOT IN (SELECT UID_DPRNameSpace FROM DPRNameSpace WHERE Ident_DPRNameSpace = 'OIMMIRROR')",
}

# identities whose department is outstanding in v9.2 are loaded without a department
DEPT_ACTIVE = "UID_Department IN (SELECT UID_Department FROM Department WHERE XMarkedForDeletion = 0)"
SPLITS = [
    ('Person', 'Person_DepartmentActive', '', "UID_Department IS NULL OR " + DEPT_ACTIVE),
    ('Person', 'Person_DepartmentOutstanding', 'UID_Department', "UID_Department IS NOT NULL AND UID_Department NOT IN (SELECT UID_Department FROM Department WHERE XMarkedForDeletion = 0)"),
]

RECIPES = [
    dict(uid='CCC-0D1A2B3C4D5E4F60A1B2C3D4E5F6071A', key='BASE',   name='1 Base data'),
    dict(uid='CCC-0D1A2B3C4D5E4F60A1B2C3D4E5F60718', key='PERSON', name='2 Identities'),
    dict(uid='CCC-0D1A2B3C4D5E4F60A1B2C3D4E5F6071B', key='ROLES',  name='3 Roles and service items'),
    dict(uid='CCC-0D1A2B3C4D5E4F60A1B2C3D4E5F6071C', key='ITSHOP', name='4 IT Shop'),
    dict(uid='CCC-0D1A2B3C4D5E4F60A1B2C3D4E5F60720', key='TSROOT', name='5 Target system roots and account definitions'),
    dict(uid='CCC-0D1A2B3C4D5E4F60A1B2C3D4E5F60719', key='ADS',    name='6a Active Directory'),
    dict(uid='CCC-0D1A2B3C4D5E4F60A1B2C3D4E5F6071D', key='UNS',    name='6b Custom target systems'),
    dict(uid='CCC-0D1A2B3C4D5E4F60A1B2C3D4E5F60721', key='AAD',    name='6c Entra ID'),
    dict(uid='CCC-0D1A2B3C4D5E4F60A1B2C3D4E5F6071E', key='ASSIGN', name='7 Assignments', direct=True),
]


def vbstr(x):
    return '"' + x.replace('"', '""') + '"'


layers_vb = '{' + ', '.join(vbstr(k + '|' + ';'.join(e)) for k, e in LAYERS) + '}'
splits_vb = '{' + ', '.join(vbstr('|'.join(x)) for x in SPLITS) + '}'
filters_vb = (' From {' + ', '.join('{' + vbstr(k) + ', ' + vbstr(v) + '}' for k, v in EXTRA_FILTERS.items()) + '}') if EXTRA_FILTERS else ''

for r in RECIPES:
    code = (base.replace('{{RECIPE_KEY}}', r['key']).replace('{{RECIPE_NAME}}', r['name'])
                .replace('{{{LAYERS}}}', layers_vb)
                
                .replace('{{DIRECT_ONLY}}', 'True' if r.get('direct') else 'False')
                .replace('{{FILTER_INIT}}', filters_vb)
                .replace('{{{SPLITS}}}', splits_vb))
    assert not any(p in code for p in ['{{RECIPE', '{{{LAYERS', '{{DIRECT', '{{FILTER', '{{{SPLITS'])
    r['code'] = code
    r['file'] = 'CCC-OIMMirror-%s.vb' % r['key']
    open(os.path.join(here, r['file']), 'w').write(code)

ps = ['''<#
  Install-OIMMirrorTemplates.ps1
  Installs / updates the Synchronization Editor project templates ("recipes") that mirror
  One Identity Manager v9.2 data into v10. Run it ONCE against the v10 database (never against v9.2).

  Recipes (create one project per recipe, run them in this order):'''] + \
     ['    - OIM v9.2 to v10 mirror ({0})   [{1}]'.format(r['name'], r['uid']) for r in RECIPES] + ['''
  Layer 0 (configuration: schema extensions, templates, scripts, processes, ...) is transported separately, first.

  Wizard (Synchronization Editor logged in to v10): New project -> Generic database connector ->
  SQL Server -> connection to the v9.2 database -> untick "Fill in system description completely"
  -> pick the recipe -> read-only access -> synchronization server.

  Example:  .\\Install-OIMMirrorTemplates.ps1 -SqlServer sqlv10 -Database OneIM
            .\\Install-OIMMirrorTemplates.ps1 -SqlServer sqlv10 -Database OneIM -SqlUser sa -SqlPassword '...'
#>
param(
    [Parameter(Mandatory)] [string] $SqlServer,
    [Parameter(Mandatory)] [string] $Database,
    [string] $SqlUser,
    [string] $SqlPassword
)
$ErrorActionPreference = 'Stop'
$templates = @()
''']
for r in RECIPES:
    ps.append("$templates += [pscustomobject]@{ Uid = '%s'; Name = 'OIM v9.2 to v10 mirror (%s)'; Code = @'\n%s\n'@ }\n" % (r['uid'], r['name'], r['code']))
ps.append(r'''
if ($SqlUser) { $auth = "User ID=$SqlUser;Password=$SqlPassword" } else { $auth = 'Integrated Security=True' }
$cn = New-Object System.Data.SqlClient.SqlConnection "Server=$SqlServer;Database=$Database;$auth;TrustServerCertificate=True"
$cn.Open()
try {
    $chk = $cn.CreateCommand(); $chk.CommandText = "SELECT COUNT(*) FROM DialogDatabase WHERE IsMainDatabase = 1"; [void]$chk.ExecuteScalar()
    # obsolete template of an earlier version ("8 References" - now part of every recipe)
    $d = $cn.CreateCommand(); $d.CommandText = "DELETE FROM DPRTemplate WHERE UID_DPRTemplate = 'CCC-0D1A2B3C4D5E4F60A1B2C3D4E5F6071F'"; [void]$d.ExecuteNonQuery()
    foreach ($t in $templates) {
        $c = $cn.CreateCommand()
        $c.CommandText = @"
IF EXISTS (SELECT 1 FROM DPRTemplate WHERE UID_DPRTemplate = @uid)
  UPDATE DPRTemplate SET ScriptCode = @code, DisplayName = @name, Revision = Revision + 1,
         XDateUpdated = GETUTCDATE(), XUserUpdated = SUSER_SNAME()
   WHERE UID_DPRTemplate = @uid
ELSE
  INSERT INTO DPRTemplate (UID_DPRTemplate, DisplayName, Description, ScriptCode, ScriptLanguage, SupportedScriptLanguages,
         ConnectedSystem, ConnectedSystemSubType, ConnectedSystemVersion, TemplateType, IsGenerated, Revision, SortOrder,
         XObjectKey, XDateInserted, XDateUpdated, XUserInserted, XUserUpdated)
  VALUES (@uid, @name,
         'Mirror of One Identity Manager v9.2 data into v10 via the generic MSSQL connector (read-only, matching by UID).',
         @code, 'VisualBasicNet', 'VisualBasicNet', 'DB', 'MSSql', '7.0.2015.402', 'ShellTemplate', 0, 1, 0,
         '<Key><T>DPRTemplate</T><P>' + @uid + '</P></Key>', GETUTCDATE(), GETUTCDATE(), SUSER_SNAME(), SUSER_SNAME())
"@
        [void]$c.Parameters.AddWithValue('@uid', $t.Uid)
        [void]$c.Parameters.AddWithValue('@name', $t.Name)
        [void]$c.Parameters.AddWithValue('@code', $t.Code)
        [void]$c.ExecuteNonQuery()
        Write-Host "Installed: $($t.Name)"
    }
}
finally { $cn.Close() }
''')
open(os.path.join(here, 'Install-OIMMirrorTemplates.ps1'), 'w', encoding='utf-8-sig').write(''.join(ps))
print('built', len(RECIPES), 'recipes')
