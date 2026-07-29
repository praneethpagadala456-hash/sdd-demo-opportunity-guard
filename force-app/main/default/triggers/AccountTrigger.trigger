trigger AccountTrigger on Account (after insert, after update) {
    Set<Id> accountIdsToCall = new Set<Id>();
    List<Account> accountsToUpdate = new List<Account>();

    if (Trigger.isInsert) {
        accountIdsToCall.addAll(Trigger.NewMap.keySet());
    }

    if (Trigger.isUpdate) {
        for (Account acc : Trigger.new) {
            Account oldAcc = Trigger.oldMap.get(acc.Id);
            if (acc.BillingCity != oldAcc.BillingCity) {
                // Add the record to the list for clearing Pincode
                Account accountToClear = new Account(Id = acc.Id, BillingPostalCode = null);
                accountsToUpdate.add(accountToClear);
                accountIdsToCall.add(acc.Id);
            }
        }
        // Perform the update outside of the loop
        if (!accountsToUpdate.isEmpty()) {
            update accountsToUpdate;
        }
    }

    if (!accountIdsToCall.isEmpty()) {
        APICallHandler.fetchPostalCodeByCity(accountIdsToCall);
    }
}
/*
trigger AccountTrigger on Account (after insert, after update) {
    Set<Id> accountIdsToCall = new Set<Id>();

    if (Trigger.isInsert) {
        accountIdsToCall.addAll(Trigger.NewMap.keySet());
    }

    if (Trigger.isUpdate) {
        for (Account acc : Trigger.new) {
            Account oldAcc = Trigger.oldMap.get(acc.Id);
            if (acc.BillingCity != oldAcc.BillingCity) {
                accountIdsToCall.add(acc.Id);
            }
        }
    }

    if (!accountIdsToCall.isEmpty()) {
        APICallHandler.fetchPostalCodeByCity(accountIdsToCall);
    }
}*/