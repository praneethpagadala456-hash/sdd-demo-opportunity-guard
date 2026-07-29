public class MyDateClass {
    public void myDateMethod(){
        //Date todayDate = Date.Today();
        //Date todayDate = Date.newInstance(2025,3,17);//We can give values
        Date todayDate = Date.valueOf('2025-3-17');//Parsing a Date from a String
		System.debug('Today\'s Date: ' + todayDate);

    }
}