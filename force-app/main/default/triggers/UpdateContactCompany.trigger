trigger UpdateContactCompany on Account (before update) {    
    List<Contact> contactsToUpdate = new List<Contact>();
    for(Account acc : trigger.new){
        if(acc.Name != trigger.oldMap.get(acc.Id).Name){
            for(Contact con: [select Id,AccountId from Contact where AccountId = :acc.Id]){
          
                con.Company__c =acc.Name;
                contactsToUpdate.add(con);
            }
        }
    }
    if (!contactsToUpdate.isEmpty()) {        
        update contactsToUpdate;       
    }
}