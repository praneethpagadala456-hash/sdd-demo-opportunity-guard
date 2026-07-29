trigger UserAccountTransfer on User (after update) {
    //List<Id> managerId=new List<Id>();
    List<Account>  userAccounts = new List<Account>();
    for(User u: trigger.new){
        if(!u.IsActive)
        {	
            //managerId.add(u.ManagerId);
            for(Account acc:[Select Id from Account where OwnerId = :u.Id]){
                userAccounts.add(acc);
                acc.OwnerId=u.ManagerId;
            }            
        }
        update userAccounts;
    }
}