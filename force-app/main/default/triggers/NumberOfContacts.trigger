trigger NumberOfContacts on Contact (after insert,after update,after delete,after undelete) {
	set<Id> accId =new set<Id>();//Stores acc Id form related contacts
    if(!trigger.isdelete){
        for(Contact con: trigger.new){
            accId.add(con.AccountId);
        }
    }
    else{
        for(Contact con: trigger.old){
            accId.add(con.AccountId);
        }
    }
    Map<Id,Integer> noOfContacts =new Map<Id,Integer>();//stores acc id and no of contacts
    Map<Id,Decimal> totalAmount =new Map<Id,Decimal>();
    //stores acc id and totalcount of contacts
    list<AggregateResult> resultList = [select AccountId,Count(Id) totalContacts, Sum(Amount__c) sumOfAmount
                                   		from contact
                                   		where AccountId =: accId
                                   		group by AccountId];
    for(AggregateResult res : resultList){
        if(!trigger.isdelete){
            Id accountId = (Id)res.get('AccountId');
            Integer countcon = (Integer)res.get('totalContacts');
            Decimal amountTotal = (Decimal)res.get('sumOfAmount');
            noOfContacts.put(accountId,countcon);
            totalAmount.put(accountId,amountTotal);
        }
        else{
            Id accountId = (Id)res.get('AccountId');
            Integer countcon = (Integer)res.get('totalContacts');
            Decimal amountTotal = (Decimal)res.get('sumOfAmount');
            noOfContacts.put(accountId,countcon);
            totalAmount.put(accountId,amountTotal);
        }
    }
    List<Account> accountsToUpdate =[select Id,TotalContact__c,Total_Amount__c from Account Where Id IN :accId ];
    
    for(Account acc: accountsToUpdate){
        acc.TotalContact__c =noOfContacts.containsKey(acc.Id)?noOfContacts.get(acc.Id):0;
        acc.Total_Amount__c =totalAmount.containsKey(acc.Id)?totalAmount.get(acc.Id):0;
    }
    if(!accountsToUpdate.isempty()){
        update accountsToUpdate;
    }

}