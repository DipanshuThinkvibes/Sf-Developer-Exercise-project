public with sharing class ReducePositionOpeningsJob implements Queueable {
    private Set<Id> hiringIds;

    public ReducePositionOpeningsJob(Set<Id> hiringIds) {
        this.hiringIds = hiringIds;
    }

    public void execute(QueueableContext context) {
        Map<Id, Integer> hiringCount = new Map<Id, Integer>();

        for (AggregateResult result : [SELECT Position__c positionId, COUNT(Id) hireCount FROM Hiring__c WHERE Id IN :hiringIds AND Position__c != null GROUP BY Position__c]) {
            hiringCount.put((Id) result.get('positionId'), (Integer) result.get('hireCount'));
        }

        List<Position__c> positionsToUpdate = new List<Position__c>();
        Set<Id> filledPositionIds = new Set<Id>();

        for (Position__c position : [SELECT Id, Openings__c FROM Position__c WHERE Id IN :hiringCount.keySet()]) {
            position.Openings__c = Math.max(0, (position.Openings__c == null ? 0 : position.Openings__c) - hiringCount.get(position.Id));
            positionsToUpdate.add(position);
            if (position.Openings__c == 0) filledPositionIds.add(position.Id);
        }

        if (!positionsToUpdate.isEmpty()) update positionsToUpdate;
        if (!filledPositionIds.isEmpty()) System.enqueueJob(new MarkPositionsFilledJob(filledPositionIds));
    }
}