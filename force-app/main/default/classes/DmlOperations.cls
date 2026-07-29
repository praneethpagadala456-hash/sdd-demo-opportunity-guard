public class DmlOperations {
    public void insertMethod(){
        Account acc1 =new Account();
        acc1.Name = 'kiran';
        acc1.Phone = '6782589297';
        Insert acc1;
        system.debug('acc inserted is '+acc1);
    }
    public void updateMethod(){
        Account acc = [select Id,Name From Account where Id='001Qy00000wTFryIAG'];
        acc.Industry = 'Agriculture';
        Update acc;
        system.debug('acc update is '+acc);
        
    }
    public void deleteMethod(){
        //Account acc2= [select Id,Name,Industry From Account where Id='001Qy00000wTFryIAG'];
        //Delete acc2;
        //System.debug('Account record deleted: ' + acc2);
        Account acc3 = [select Id,Name from Account Where Name = 'Ron'];
        Delete acc3;
        System.debug('Account record deleted: ' + acc3);
    }
    public void upsertMethod(){
        Contact con = [select Id from Contact Where Name ='Satya'];
        Contact dup = [select Id from Contact Where Name ='Sai'];
        merge con dup;
        /*con.LastName = 'Satya';
        con.Phone='73296597236';
        con.Account__c='001Qy00000wTUrWIAW';
        Upsert con;*/
        //System.debug('Contact records: ' + con);
    }
    
    
}