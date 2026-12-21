' Changes to the template of ADSAccount.SAMAccountName (two AD domains).

' 1) First line: existing accounts always keep their login name.
'    Replaces:  If Not CBool(Variables("FULLSYNC")) Then
If Not CBool(Variables("FULLSYNC")) AndAlso Not ($[IsLoaded]:Bool$ AndAlso CStr(Value) <> "") Then

' 2) Last block: check the login name within the domain for every manage level.
'    Replaces the final Select Case ... End Select
		Do While Connection.Exists("ADSAccount", f.AndRelation(f.Comparison("SAMAccountName", Acc, ValType.String, CompareOperator.Equal, FormatterOptions.Default Or FormatterOptions.AccentInsensitive), _
														f.UidComparison("UID_ADSDomain", Domain), _
														f.UidComparison("UID_ADSAccount", $UID_ADSAccount$, CompareOperator.NotEqual)))
			i = i + 1
			Acc = Left(txt.ToString(), 20 - i.ToString().Length) & i.ToString()
		Loop
