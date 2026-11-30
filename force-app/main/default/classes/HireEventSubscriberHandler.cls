public with sharing class HireEventSubscriberHandler {

    public static void saveHires(List<Hire_Event__e> events) {
        List<Hire_History__c> histories = new List<Hire_History__c>();

        for (Hire_Event__e eventRecord : events) {
            histories.add(new Hire_History__c(
                Consultant__c = eventRecord.Consultant_Id__c,
                Employer__c = eventRecord.Employer_Id__c,
                Position__c = eventRecord.Position_Id__c,
                Hire_Date__c = eventRecord.Hire_Date__c,
                Event_Id__c = eventRecord.EventUuid
            ));
        }

        if (!histories.isEmpty()) insert histories;
    }
}