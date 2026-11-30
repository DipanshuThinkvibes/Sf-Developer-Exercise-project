
@IsTest
private class CloseOldPositionsSchedulerTest {

    @TestSetup
    static void setupData() {
        Account employer = new Account(Name = 'Scheduler Test Employer');
        insert employer;

        insert new Position__c(
            Employer__c = employer.Id,
            Status__c = 'Open',
            Openings__c = 2
        );
    }

    @IsTest
    static void testSchedulerExecutesBatch() {
        Position__c position = [
            SELECT Id, Status__c
            FROM Position__c
            WHERE Status__c = 'Open'
            LIMIT 1
        ];

        Test.startTest();

        String jobId = System.schedule(
            'Test Close Old Positions Scheduler',
            '0 0 2 * * ?',
            new CloseOldPositionsScheduler()
        );

        Test.stopTest();

        System.assertNotEquals(null, jobId, 'Scheduler should return a job ID.');

        position = [
            SELECT Status__c
            FROM Position__c
            WHERE Id = :position.Id
        ];

        System.assertEquals(
            'Closed',
            position.Status__c,
            'Scheduler should execute the batch and close the eligible position.'
        );
    }

    @IsTest
    static void testSchedulerIsRegistered() {
        Test.startTest();

        String jobId = System.schedule(
            'Verify Scheduler Registration',
            '0 0 2 * * ?',
            new CloseOldPositionsScheduler()
        );

        Test.stopTest();

        CronTrigger scheduledJob = [
            SELECT Id, CronExpression, State
            FROM CronTrigger
            WHERE Id = :jobId
        ];

        System.assertEquals(jobId, scheduledJob.Id);
        System.assertEquals('0 0 2 * * ?', scheduledJob.CronExpression);
    }
}
