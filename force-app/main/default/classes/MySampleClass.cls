public class MySampleClass {
    String fullName;
    String userId;
    public mySampleClass(){
        fullName = userInfo.getFirstName() + userInfo.getLastName();
        userId = userInfo.getuserId();
        System.debug('Constructor is working');
    }
    public void myConstructMethod(){
        
        system.debug('Its working kiran');
        system.debug('fullname is'+ fullName);
        system.debug('userId is'+ userId);
    }
    public void mySecondMethod(){
        Map<Integer,List<String>> studList = new Map<Integer,List<String>>();
        List<String> name= new List<String>();
        name.add('sri');
        name.add('satya');
        name.add('sai');
        name.add('lallu');
        studList.put(1,name.clone());
        system.debug('list of students :' + studList);
        name.clear();
        name.add('janu');
        name.add('lal');
        name.add('kiran');
        name.add('lallu');
        studList.put(2,name);
        system.debug('list of students :' + studList); 
        system.debug('list of numbers:' + studList.KeySet());
        system.debug('list of numbers:' + studList.values());
    }
    	public void myThirdMethod(){

Map<String,List<String>> stateCityMap = new Map<String,List<String>>();

List<String> city = new list<String>();

city.add('Vijayawada');

city.add('Vishakapatnam');

stateCityMap.put('AP',city.clone());

city.clear();

city.add('Hyderabad');

city.add('Warangal');

stateCityMap.put('TS',city);


System.debug('stateCityMap : '+stateCityMap);
            
       
}
}