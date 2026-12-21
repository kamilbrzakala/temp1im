' Returns "" when the address is free, otherwise an end-user message.
' excludeUidPerson: the identity itself and its linked accounts
' ownAdsDn:         AD account the identity is being created from (not linked yet)
Public Function CCC_CheckEmailAvailability(ByVal email As String, Optional ByVal excludeUidPerson As String = "", Optional ByVal ownAdsDn As String = "") As String

    If String.IsNullOrWhiteSpace(email) Then Return String.Empty
    email = email.Trim()

    ' 0) format
    If email.Contains(" ") OrElse email.IndexOf("@"c) < 1 OrElse email.EndsWith("@") Then
        Return #LD("The email address '{0}' is not valid.", email)#
    End If

    Dim f As ISqlFormatter = Session.SqlFormatter
    Dim hit As IEntity = Nothing

    Dim notSelfPerson As String = ""
    Dim notSelfAccount As String = ""
    If Not String.IsNullOrEmpty(excludeUidPerson) Then
        notSelfPerson = f.UidComparison("UID_Person", excludeUidPerson, CompareOperator.NotEqual)
        notSelfAccount = "(UID_Person is null or " & notSelfPerson & ")"
    End If

    Dim notOwnAds As String = ""
    Dim notOwnAad As String = ""
    If Not String.IsNullOrEmpty(ownAdsDn) Then
        notOwnAds = "(DistinguishedName is null or " & f.Comparison("DistinguishedName", ownAdsDn, ValType.String, CompareOperator.NotEqual) & ")"

        ' the synchronized Entra ID user of the same AD account
        Dim guid As String = Connection.GetSingleProperty("ADSAccount", "MSDsConsistencyGuid", f.Comparison("DistinguishedName", ownAdsDn, ValType.String))
        If Not String.IsNullOrEmpty(guid) Then
            notOwnAad = "(OnPremImmutableId is null or " & f.Comparison("OnPremImmutableId", guid, ValType.String, CompareOperator.NotEqual) & ")"
        End If
    End If

    ' 1) identity
    Dim wPerson As String = f.Comparison("DefaultEmailAddress", email, ValType.String)
    If notSelfPerson <> "" Then wPerson = f.AndRelation(wPerson, notSelfPerson)
    If Session.Source().TryGet(Query.From("Person").Where(wPerson).Select("PersonnelNumber"), hit) Then
        Return #LD("The email address '{0}' is already used by another person (MetrilioID: {1}). Please type a different email address.", email, hit.GetValue("PersonnelNumber").String)#
    End If

    ' 2) Active Directory, all domains: UPN or mail
    Dim wAds As String = f.OrRelation( _
            f.Comparison("UserPrincipalName", email, ValType.String), _
            f.Comparison("Mail", email, ValType.String))
    If notSelfAccount <> "" Then wAds = f.AndRelation(wAds, notSelfAccount)
    If notOwnAds <> "" Then wAds = f.AndRelation(wAds, notOwnAds)
    If Session.Source().TryGet(Query.From("ADSAccount").Where(wAds).Select("SAMAccountName"), hit) Then
        Return #LD("The email address '{0}' is already used by the Active Directory account '{1}'. Please type a different email address.", email, hit.GetValue("SAMAccountName").String)#
    End If

    ' 3) Entra ID: UPN or mail
    Dim wAad As String = f.OrRelation( _
            f.Comparison("UserPrincipalName", email, ValType.String), _
            f.Comparison("Mail", email, ValType.String))
    If notSelfAccount <> "" Then wAad = f.AndRelation(wAad, notSelfAccount)
    If notOwnAad <> "" Then wAad = f.AndRelation(wAad, notOwnAad)
    If Session.Source().TryGet(Query.From("AADUser").Where(wAad).Select("UserPrincipalName"), hit) Then
        Return #LD("The email address '{0}' is already used by the Entra ID account '{1}'. Please type a different email address.", email, hit.GetValue("UserPrincipalName").String)#
    End If

    ' 4) Entra ID alias (proxy address) - slowest, keep last
    Dim wAlias As String = f.Comparison("ProxyAddresses", "%smtp:" & email & "%", ValType.String, CompareOperator.Like)
    If notSelfAccount <> "" Then wAlias = f.AndRelation(wAlias, notSelfAccount)
    If notOwnAad <> "" Then wAlias = f.AndRelation(wAlias, notOwnAad)
    If Session.Source().TryGet(Query.From("AADUser").Where(wAlias).Select("UserPrincipalName"), hit) Then
        Return #LD("The email address '{0}' is already used as an alias of the Entra ID account '{1}'. Please type a different email address.", email, hit.GetValue("UserPrincipalName").String)#
    End If

    Return String.Empty
End Function
