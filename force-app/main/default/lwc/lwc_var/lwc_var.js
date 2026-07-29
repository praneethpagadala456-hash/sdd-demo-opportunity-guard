import { LightningElement } from 'lwc';

export default class Lwc_var extends LightningElement {
    name = "prani";
    age = 21;
    sal = 400000;

    subme(event) {
        this.name = "sai";
        this.age = 20;
        this.sal = 500000;
    }
}