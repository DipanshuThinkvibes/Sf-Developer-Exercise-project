public with sharing class CloseOldPositionsBatch implements Database.Batchable<sObject> {

    public Database.QueryLocator start(Database.BatchableContext context) {
        return Database.getQueryLocator([
            SELECT Id, Status__c
            FROM Position__c
            WHERE Status__c = 'Open'
        ]);
    }

    public void execute(Database.BatchableContext context, List<Position__c> scope) {
        Date cutoffDate = Date.today().addDays(-90);
        Set<Id> positionIds = new Map<Id, Position__c>(scope).keySet();
        Set<Id> recentlyHiredPositions = new Set<Id>();

        for (Hiring__c hiring : [
            SELECT Position__c
            FROM Hiring__c
            WHERE Position__c IN :positionIds
            AND Hire_Date__c >= :cutoffDate
        ]) {
            recentlyHiredPositions.add(hiring.Position__c);
        }

        List<Position__c> positionsToClose = new List<Position__c>();

        for (Position__c position : scope) {
            if (!recentlyHiredPositions.contains(position.Id)) {
                position.Status__c = 'Closed';
                positionsToClose.add(position);
            }
        }

        if (!positionsToClose.isEmpty()) {
            update positionsToClose;
        }
    }

    public void finish(Database.BatchableContext context) {}
}