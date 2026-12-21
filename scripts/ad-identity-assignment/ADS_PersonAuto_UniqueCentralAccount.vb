' Temporary change for the initial onboarding of a second AD domain.
' Goes into an override of ADS_PersonAuto_Mapping_ADSAccount (Public Overrides Function ...).
' Replaces the single line:  myPers.PutValue("CentralAccount", strCentralAccount)

' login name already used by an identity (e.g. from the other domain): take the next free name
If Connection.Exists("Person", f.Comparison("CentralAccount", strCentralAccount, ValType.String)) Then
    Dim baseAccount As String = strCentralAccount
    strCentralAccount = QER_BuildCentralAccount(myPers, Function() baseAccount)
End If
myPers.PutValue("CentralAccount", strCentralAccount)
