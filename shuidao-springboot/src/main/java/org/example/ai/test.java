package org.example.ai;

import java.util.*;

public class test {
    public static void main(String[] args) {
        Employee emp1 = new Employee("小明",2500.0);
        Employee emp2 = new Employee("小军",8000.0);
        Employee emp3 = new Employee("小红",100000.0);
        List<Employee> employees = new ArrayList<>();
        double[] num = new double[3];

        employees.add(emp1);
        employees.add(emp2);
        employees.add(emp3);
        for(int i=0;i<3;i++){
            if(employees.get(i).getSalary()<3500){
                num[i]=0.0;
            }
            if(i==1){
                num[i]= (employees.get(i).getSalary()-3500)*0.1-105;
            }
            if(i==2){
                num[i]= (employees.get(i).getSalary()-3500)*0.45-13505;
            }


        }

        for(int i =0;i<3;i++){
            System.out.println(employees.get(i).getName()+"应该缴纳的个人所得税是："+employees.get(i).getSalary());
        }



        //write your code here......


    }
}
class Employee{
    private String name;
    private double salary;
    public Employee(String name, double salary) {
        this.name = name;
        this.salary = salary;
    }
    public String getName() {
        return name;
    }

    public double getSalary() {
        return salary;
    }
}