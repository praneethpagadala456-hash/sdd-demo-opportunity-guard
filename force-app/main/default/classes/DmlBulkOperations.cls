public class DmlBulkOperations {
    public void bulkUpdate(){
        List<Account> ac = [Select Id,Name from Account Where Industry='Energy'];
        for(Account acrec : ac){
            acrec.Industry='Education';
        }
        update ac;
        System.debug('bulk update is'+ac);
    }
    public void conditionMethod(String accId){
        //List<Account> rec=[select Id,Name from Account where Industry='Energy'];
        Account acc=[select Id,Industry from Account where Id = :accId];
        if(acc.Industry=='Technology'){
            acc.Industry='Agriculture';
        }
        else{
            acc.Industry='Banking';
        }
        update acc;
        System.debug(acc);
    }
}