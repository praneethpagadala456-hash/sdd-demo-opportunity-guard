public class SObjectsSampleClass {
	Account accRec = new Account();
    Contact conRec = new Contact();
    Bill__c billRec =new Bill__c();
    Employe__c empRec=new Employe__c();
    List<Employe__c> empsRec = new List<Employe__c>();
    public void myMethod(){
        accRec.Name = 'ABCD Inc.';
        accRec.AccountNumber = 'A0001';
        accRec.BillingCity = 'Hyderabad';
        System.debug('accountRec is '+accRec); 
        empRec.Name='Ron';
        empRec.Email__c='info@gmail.com';
        empRec.Designation__c='Sales Rep';
       	empRec.DateofJoining__c=Date.newInstance(2025,2,10);
        empRec.Salary__c=15000;
        empRec.AppleStore__c='a00Qy00000gu8FfIAI';
        empRec.DateofBirth__c=Date.newInstance(2005,3,17);
        empRec.PhoneNo__c = '7832657658';
        System.debug('EmployeeRec is '+empRec);
        empsRec.add(empRec);
        empRec=new Employe__c();
        empRec.Name='Shiva';
        empRec.Email__c='info1@gmail.com';
        empRec.Designation__c='Sales Manager';
       	empRec.DateofJoining__c=Date.newInstance(2025,2,12);
        empRec.Salary__c=17000;
        empRec.AppleStore__c='a00Qy00000gu8FfIAI';
        empRec.DateofBirth__c=Date.newInstance(2005,4,13);
        empRec.PhoneNo__c = '9932657658';
        System.debug('EmployeeRec is '+empRec);
        empsRec.add(empRec);
        Insert empsRec;
    }
}