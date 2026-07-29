trigger AccountPostalCodeTrigger on Account (after insert, after update) {
    Set<Id> accountsToProcess = new Set<Id>();
    
    for (Account acc : Trigger.new) {
        if (String.isBlank(acc.BillingCity)) continue;
        if (Trigger.isUpdate && acc.BillingCity == Trigger.oldMap.get(acc.Id).BillingCity) continue;
        
        accountsToProcess.add(acc.Id);
    }
    
    if (!accountsToProcess.isEmpty()) {
        try {
            PostalCodeService.updateAccountsPostalCode(accountsToProcess);
        } catch (Exception e) {
            System.debug('Trigger Error: ' + e.getMessage());
            // Consider adding a custom error to the account
        }
    }
}