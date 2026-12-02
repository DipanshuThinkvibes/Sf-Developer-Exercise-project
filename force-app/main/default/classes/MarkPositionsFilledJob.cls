public with sharing class MarkPositionsFilledJob implements Queueable {
    private Set<Id> positionIds;

    public MarkPositionsFilledJob(Set<Id> positionIds) {
        this.positionIds = positionIds;
    }

    public void execute(QueueableContext context) {
        List<Position__c> positions = [SELECT Id, Openings__c, Status__c FROM Position__c WHERE Id IN :positionIds];

        for (Position__c position : positions) {
            if (position.Openings__c == 0) position.Status__c = 'Filled';
        }

        if (!positions.isEmpty())
             update positions;
    }
}