
@IsTest
private class CloseOldPositionsBatchTest {

    private static Account createEmployer() {
        Account employer = new Account(Name = 'Batch Test Employer');
        insert employer;
        return employer;
    }

    private static Consultant__c createConsultant() {
        Consultant__c consultant = new Consultant__c(
            Last_Name__c = 'Batch Test Consultant',
            Email__c = 'batchtest@example.com'
        );
        insert consultant;
        return consultant;
    }

    private static Position__c createPosition(Id employerId, String status) {
        Position__c position = new Position__c(
            Employer__c = employerId,
            Status__c = status,
            Openings__c = 2
        );
        insert position;
        return position;
    }

    private static Hiring__c createHiring(Id consultantId, Id positionId, Date hireDate) {
        Hiring__c hiring = new Hiring__c(
            Consultant__c = consultantId,
            Position__c = positionId,
            Hire_Date__c = hireDate
        );
        insert hiring;
        return hiring;
    }

    @IsTest
    static void testPositionsWithNoRecentHireAreClosed() {
        Account employer = createEmployer();
        Consultant__c consultant = createConsultant();

        Position__c noHiringPosition = createPosition(employer.Id, 'Open');
        Position__c oldHiringPosition = createPosition(employer.Id, 'Open');

        createHiring(consultant.Id, oldHiringPosition.Id, Date.today().addDays(-91));

        Test.startTest();
        Database.executeBatch(new CloseOldPositionsBatch(), 200);
        Test.stopTest();

        Map<Id, Position__c> results = new Map<Id, Position__c>([
            SELECT Id, Status__c
            FROM Position__c
            WHERE Id IN :new Set<Id>{noHiringPosition.Id, oldHiringPosition.Id}
        ]);

        System.assertEquals('Closed', results.get(noHiringPosition.Id).Status__c,
            'Position without any hiring should be closed.');

        System.assertEquals('Closed', results.get(oldHiringPosition.Id).Status__c,
            'Position with hiring older than 90 days should be closed.');
    }

    @IsTest
    static void testPositionWithRecentHireRemainsOpen() {
        Account employer = createEmployer();
        Consultant__c consultant = createConsultant();

        Position__c recentHirePosition = createPosition(employer.Id, 'Open');
        Position__c boundaryHirePosition = createPosition(employer.Id, 'Open');

        createHiring(consultant.Id, recentHirePosition.Id, Date.today().addDays(-30));
        createHiring(consultant.Id, boundaryHirePosition.Id, Date.today().addDays(-90));

        Test.startTest();
        Database.executeBatch(new CloseOldPositionsBatch(), 200);
        Test.stopTest();

        Map<Id, Position__c> results = new Map<Id, Position__c>([
            SELECT Id, Status__c
            FROM Position__c
            WHERE Id IN :new Set<Id>{recentHirePosition.Id, boundaryHirePosition.Id}
        ]);

        System.assertEquals('Open', results.get(recentHirePosition.Id).Status__c,
            'Position with a recent hire must remain open.');

        System.assertEquals('Open', results.get(boundaryHirePosition.Id).Status__c,
            'Hire exactly 90 days ago is included by the >= cutoff condition.');
    }

    @IsTest
    static void testAlreadyClosedPositionRemainsClosed() {
        Account employer = createEmployer();

        Position__c closedPosition = createPosition(employer.Id, 'Closed');

        Test.startTest();
        Database.executeBatch(new CloseOldPositionsBatch(), 200);
        Test.stopTest();

        closedPosition = [
            SELECT Status__c
            FROM Position__c
            WHERE Id = :closedPosition.Id
        ];

        System.assertEquals('Closed', closedPosition.Status__c,
            'Already closed positions should remain closed.');
    }

    @IsTest
    static void testBatchHandlesMultiplePositions() {
        Account employer = createEmployer();
        Consultant__c consultant = createConsultant();

        List<Position__c> positions = new List<Position__c>();

        for (Integer i = 0; i < 5; i++) {
            positions.add(new Position__c(
                Employer__c = employer.Id,
                Status__c = 'Open',
                Openings__c = 2
            ));
        }
        insert positions;

        createHiring(consultant.Id, positions[0].Id, Date.today());
        createHiring(consultant.Id, positions[1].Id, Date.today().addDays(-91));

        Test.startTest();
        Database.executeBatch(new CloseOldPositionsBatch(), 200);
        Test.stopTest();

        Map<Id, Position__c> results = new Map<Id, Position__c>([
            SELECT Id, Status__c
            FROM Position__c
            WHERE Id IN :positions
        ]);

        System.assertEquals('Open', results.get(positions[0].Id).Status__c);
        System.assertEquals('Closed', results.get(positions[1].Id).Status__c);

        for (Integer i = 2; i < positions.size(); i++) {
            System.assertEquals('Closed', results.get(positions[i].Id).Status__c,
                'Positions without recent hires should be closed.');
        }
    }
}
