public class MyListClass {
    public void MyListMethod() {
        /*List<Integer> l1= new List<Integer>();
        l1.add(10);
        l1.add(20);
        l1.add(30);
        l1.add(10);
        List<Integer> l2 = new List<integer>(l1);
        System.debug('Number list 1 :'+' '+ l1);
        System.debug('Number list 2 :'+' '+ l2);*/
        Set<Integer> s1 = new Set<Integer>();
		s1.add(1);
		s1.add(2);
        s1.add(3);
        s1.add(1);
		List<Integer> ls = new List<Integer>(s1);
        //System.debug('Number list :'+' '+ ls);
        Boolean hasOne = ls.contains(1);
		System.debug('Does the list contain 1? ' + hasOne);
    }
}