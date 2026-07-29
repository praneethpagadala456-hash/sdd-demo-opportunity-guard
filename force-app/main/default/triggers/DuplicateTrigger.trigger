trigger DuplicateTrigger on Account (before insert,after insert) {
    for(Account acc: trigger.new){
        for(Account accOld: [select Id,Name from Account]){
            if(acc.Name == accOld.Name){
                acc.addError('Duplicate is found');
            }
        }
    }
}