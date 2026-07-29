trigger OppPhoneUpdateClass on Account (after update) {
    List<Id> acc = new List<Id>();
    List<Opportunity> phoneUpdate = new List<Opportunity>();
    for(Account acc1: trigger.new){
        if(acc1.Phone!=trigger.oldmap.get(acc1.id).Phone){
            acc.add(acc1.Id);
        }      
    }
    if(!acc.isEmpty()){
        List<Opportunity> phoneList = [select Id,AccountId from Opportunity Where OwnerId = :acc];
        for(Opportunity opp : phoneList){
            opp.Phone__c=Trigger.newMap.get(opp.AccountId).Phone;
            phoneUpdate.add(opp);
        }
        if(!phoneUpdate.isEmpty()){
            update phoneUpdate;
        }
    }
    
}