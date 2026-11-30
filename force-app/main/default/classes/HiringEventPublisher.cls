public with sharing class HiringEventPublisher {

    public static void publishEvents(List<Hiring__c> hires) {
        Set<Id> positionIds = new Set<Id>();

        for (Hiring__c hire : hires) {
            if (hire.Position__c != null) positionIds.add(hire.Position__c);
        }

        Map<Id, Position__c> positions = new Map<Id, Position__c>([
            SELECT Id, Employer__c FROM Position__c WHERE Id IN :positionIds
        ]);

        List<Hire_Event__e> events = new List<Hire_Event__e>();

        for (Hiring__c hire : hires) {
            if (hire.Consultant__c == null || hire.Position__c == null) continue;

            Position__c position = positions.get(hire.Position__c);

            events.add(new Hire_Event__e(
                Consultant_Id__c = String.valueOf(hire.Consultant__c),
                Employer_Id__c = position == null ? null : String.valueOf(position.Employer__c),
                Position_Id__c = String.valueOf(hire.Position__c),
                Hire_Date__c = hire.Hire_Date__c
            ));
        }

        if (!events.isEmpty()) EventBus.publish(events);
    }
}