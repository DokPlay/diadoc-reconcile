#Region Public

// Compare unique document keys. A repeated key is an exception even if both amounts agree.
//
// Parameters:
//  LocalRows - Array - Local structures with DocKey and Amount.
//  InboxRows - Array - Inbox structures in the same currency and format.
//
// Returns:
//  Structure - Count of matched keys and a list of issues with amounts on both sides.
Function CompareRegisters(Val LocalRows, Val InboxRows) Export
	LocalIndex = IndexRows(LocalRows);
	InboxIndex = IndexRows(InboxRows);
	Report = New Structure("Matched, Issues", 0, New Array);
	For Each Pair In LocalIndex Do
		CompareKey(Report, Pair.Key, Pair.Value, InboxIndex.Get(Pair.Key));
	EndDo;
	For Each Pair In InboxIndex Do
		If LocalIndex.Get(Pair.Key) = Undefined Then
			CompareKey(Report, Pair.Key, Undefined, Pair.Value);
		EndIf;
	EndDo;
	Return Report;
EndFunction

// Run the embedded examples. A failed assertion raises an exception.
//
// Returns:
//  Number - Number of successful assertions.
Function RunTests() Export
	LocalRows = New Array;
	InboxRows = New Array;
	Fields = "DocKey, Amount";
	LocalRows.Add(New Structure(Fields, "A", 18));
	InboxRows.Add(New Structure(Fields, "A", 18));
	Report = CompareRegisters(LocalRows, InboxRows);
	Passed = CheckThat(Report.Matched = 1 And Report.Issues.Count() = 0, "Equal registers");
	LocalRows.Add(New Structure(Fields, "B", 25));
	InboxRows.Add(New Structure(Fields, "C", 25));
	LocalRows.Add(New Structure(Fields, "D", 10));
	InboxRows.Add(New Structure(Fields, "D", 10.01));
	// The same invoice appears twice, including its amount.
	For CopyNumber = 1 To 2 Do
		InboxRows.Add(New Structure("DocKey, Amount, SourceLine", "E", 12, CopyNumber));
	EndDo;
	LocalRows.Add(New Structure(Fields, "", 23));
	Report = CompareRegisters(LocalRows, InboxRows);
	ByDoc = New Map;
	For Each Issue In Report.Issues Do
		ByDoc.Insert(Issue.DocKey, Issue);
	EndDo;
	Passed = Passed + CheckThat(Report.Matched = 1 And Report.Issues.Count() = 5, "One result per key");
	Passed = Passed + CheckThat(ByDoc.Get("B").Reason = "LocalOnly", "Local record");
	Passed = Passed + CheckThat(ByDoc.Get("C").Reason = "InboxOnly", "Inbox record");
	Passed = Passed + CheckThat(ByDoc.Get("D").Reason = "AmountMismatch", "One cent difference");
	Passed = Passed + CheckThat(ByDoc.Get("E").Reason = "Duplicate"
		And ByDoc.Get("E").InboxAmounts.Count() = 2, "Duplicate retained");
	Passed = Passed + CheckThat(ByDoc.Get("").Reason = "MissingKey", "Empty key");
	Return Passed;
EndFunction

#EndRegion

#Region Private

Function IndexRows(Val SourceRows)
	ByKey = New Map;
	For Each SourceRow In SourceRows Do
		Bucket = ByKey.Get(SourceRow.DocKey);
		If Bucket = Undefined Then
			Bucket = New Array;
			ByKey.Insert(SourceRow.DocKey, Bucket);
		EndIf;
		Bucket.Add(SourceRow.Amount);
	EndDo;
	Return ByKey;
EndFunction

Procedure CompareKey(Val Report, Val DocKey, Val LocalAmounts, Val InboxAmounts)
	If LocalAmounts = Undefined Then
		LocalAmounts = New Array;
	EndIf;
	If InboxAmounts = Undefined Then
		InboxAmounts = New Array;
	EndIf;
	If IsBlankString(DocKey) Then
		Reason = "MissingKey";
	ElsIf LocalAmounts.Count() > 1 Or InboxAmounts.Count() > 1 Then
		Reason = "Duplicate";
	ElsIf LocalAmounts.Count() = 0 Then
		Reason = "InboxOnly";
	ElsIf InboxAmounts.Count() = 0 Then
		Reason = "LocalOnly";
	ElsIf LocalAmounts[0] <> InboxAmounts[0] Then
		Reason = "AmountMismatch";
	Else
		Report.Matched = Report.Matched + 1;
		Return;
	EndIf;
	Report.Issues.Add(New Structure("DocKey, Reason, LocalAmounts, InboxAmounts",
		DocKey, Reason, LocalAmounts, InboxAmounts));
EndProcedure

Function CheckThat(Val IsCorrect, Val FailureMessage)
	If Not IsCorrect Then
		Raise FailureMessage;
	EndIf;
	Return 1;
EndFunction

#EndRegion
