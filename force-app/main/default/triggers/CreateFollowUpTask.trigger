trigger CreateFollowUpTask on Opportunity (after update) {
    
    List<Task> tasks = new List<Task>();
    
    
    for (Opportunity opp : Trigger.new) {
        
        if (opp.StageName == 'Closed Won' && Trigger.oldMap.get(opp.Id).StageName != 'Closed Won') {
            
            tasks.add(new Task(
                
                Subject = 'Follow up with client1',
                
                //WhoId = opp.AccountId,
                
                OwnerId = '005Qy00000DjDfx',
                
                Status = 'Not Started man'
                
            ));
            
        }
        
    }
    
    
    if (!tasks.isEmpty()) {
        
        insert tasks;
        
    }
    
}