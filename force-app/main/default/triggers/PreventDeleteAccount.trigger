trigger PreventDeleteAccount on Account (before delete) {
    for(Account acc: Trigger.old){
        if(acc.AnnualRevenue > 1000000){
            acc.addError('Dont delete record as annualrevenue greaterthan 1000000');
        }
    }
}