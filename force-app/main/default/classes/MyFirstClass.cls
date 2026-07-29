public class MyFirstClass {
    
    public void myFirstMethod(){
        
        //Integer a = ((Decimal)i).intValue(); // Convert Decimal to Integer
        Object i = '10';
        //Integer a = ((String)i).intValue();// Convert String to Integer
        Integer a = Integer.valueOf((String)i);
        //String a = String.valueOf((Integer)i);//Cast and Convert to String
        System.debug('My first debug process'+' '+a);
    } 
}