' Temporary format script of Person.DefaultEmailAddress during the AD import.
' Remove the ImportSource line after the import and compile again.
If Not CBool(Connection.Variables("FULLSYNC")) _
   AndAlso $ImportSource$ <> "ADS" _
   AndAlso Not String.Equals(Convert.ToString(Value), $DefaultEmailAddress[o]$, StringComparison.OrdinalIgnoreCase) Then
    Dim msg As String = CCC_CheckEmailAvailability(Convert.ToString(Value), $UID_Person$)
    If msg <> "" Then Throw New ViException(msg, ExceptionRelevance.EndUser)
End If
