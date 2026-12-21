' Permanent format script of Person.DefaultEmailAddress.
If Not CBool(Connection.Variables("FULLSYNC")) _
   AndAlso Not String.Equals(Convert.ToString(Value), $DefaultEmailAddress[o]$, StringComparison.OrdinalIgnoreCase) Then
    Dim ownAdsDn As String = ""
    If $ImportSource$ = "ADS" Then ownAdsDn = $DistinguishedName$
    Dim msg As String = CCC_CheckEmailAvailability(Convert.ToString(Value), $UID_Person$, ownAdsDn)
    If msg <> "" Then Throw New ViException(msg, ExceptionRelevance.EndUser)
End If
