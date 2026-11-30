trigger HiringTrigger on Hiring__c (after insert) {
    if (Trigger.isAfter && Trigger.isInsert) {
        Set<Id> hiringIds = new Map<Id, Hiring__c>(Trigger.new).keySet();
        System.enqueueJob(new ReducePositionOpeningsJob(hiringIds));
        HiringEventPublisher.publishEvents(Trigger.new);

    }
}