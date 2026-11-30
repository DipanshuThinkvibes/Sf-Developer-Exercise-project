public with sharing class CloseOldPositionsScheduler implements Schedulable {

    public void execute(SchedulableContext context) {
        Database.executeBatch(new CloseOldPositionsBatch(), 200);
    }
}