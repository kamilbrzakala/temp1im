' Goes into the override of ADS_PersonAuto_Mapping_ADSAccount, directly after:
'   myPers.PutValue("DefaultEmailAddress", myAcc.GetValue("Mail").String)
' Stores the mail domain of the imported account; the email template uses CustomProperty03.
Dim accMail As String = myAcc.GetValue("Mail").String
If accMail.Contains("@") Then
    myPers.PutValue("CustomProperty03", accMail.Substring(accMail.IndexOf("@"c) + 1).Trim().ToLowerInvariant())
End If
