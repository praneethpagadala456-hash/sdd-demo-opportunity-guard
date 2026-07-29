trigger updatePhoneNumber on Account (after update) {
    //List<Id> accId = new List<Id>();
    Map<Id,String> IdAndphone = new Map<Id,String>();
    for(Account acc: trigger.new){
        if(acc.Phone!=trigger.oldMap.get(acc.Id).Phone){
            IdAndphone.put(acc.Id,acc.Phone);
        }
    }
    List<Contact> conList = [SELECT Id,AccountId FROM Contact WHERE AccountId IN :IdAndphone.keySet()];
    for(Contact con: conList){
        con.Phone=IdAndphone.get(con.AccountId);
    }
    if(!conList.isempty()){
        update conList;
    }
}