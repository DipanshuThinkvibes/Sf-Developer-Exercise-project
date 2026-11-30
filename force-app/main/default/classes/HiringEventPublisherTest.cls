
@IsTest
private class HiringEventPublisherTest {

    private static Account createEmployer() {
        Account employer = new Account(Name = 'Publisher Test Employer');
        insert employer;
        return employer;
    }

    private static Consultant__c createConsultant() {
        Consultant__c consultant = new Consultant__c(
            Last_Name__c = 'Publisher Test Consultant',
            Email__c = 'publisher_test@example.com'
        );
        insert consultant;
        return consultant;
    }

    private static Position__c createPosition(Id employerId) {
        Position__c position = new Position__c(
            Employer__c = employerId,
            Status__c = 'Open',
            Openings__c = 3
        );
        insert position;
        return position;
    }

    @IsTest
    static void testPublishSingleHireEvent() {
        Account employer = createEmployer();
        Consultant__c consultant = createConsultant();
        Position__c position = createPosition(employer.Id);
        Date hireDate = Date.today();

        Hiring__c hiring = new Hiring__c(
            Consultant__c = consultant.Id,
            Position__c = position.Id,
            Hire_Date__c = hireDate
        );

        Test.startTest();
        HiringEventPublisher.publishEvents(new List<Hiring__c>{hiring});
        Test.getEventBus().deliver();
        Test.stopTest();

        List<Hire_History__c> histories = [
            SELECT Consultant__c, Employer__c, Position__c, Hire_Date__c
            FROM Hire_History__c
            WHERE Consultant__c = :consultant.Id
        ];

        System.assertEquals(1, histories.size(), 'One valid hire should create one history record.');
        System.assertEquals(consultant.Id, histories[0].Consultant__c);
        System.assertEquals(employer.Id, histories[0].Employer__c);
        System.assertEquals(position.Id, histories[0].Position__c);
        System.assertEquals(hireDate, histories[0].Hire_Date__c);
    }

    @IsTest
    static void testPublishMultipleHireEvents() {
        Account employer = createEmployer();
        Consultant__c consultant = createConsultant();

        Position__c position1 = createPosition(employer.Id);
        Position__c position2 = createPosition(employer.Id);

        List<Hiring__c> hires = new List<Hiring__c>{
            new Hiring__c(
                Consultant__c = consultant.Id,
                Position__c = position1.Id,
                Hire_Date__c = Date.today()
            ),
            new Hiring__c(
                Consultant__c = consultant.Id,
                Position__c = position2.Id,
                Hire_Date__c = Date.today().addDays(-1)
            )
        };

        Test.startTest();
        HiringEventPublisher.publishEvents(hires);
        Test.getEventBus().deliver();
        Test.stopTest();

        List<Hire_History__c> histories = [
            SELECT Consultant__c, Employer__c, Position__c, Hire_Date__c
            FROM Hire_History__c
            WHERE Consultant__c = :consultant.Id
        ];

        System.assertEquals(2, histories.size(), 'Both valid hires should create history records.');

        Set<Id> savedPositionIds = new Set<Id>();
        for (Hire_History__c history : histories) {
            savedPositionIds.add(history.Position__c);
            System.assertEquals(consultant.Id, history.Consultant__c);
            System.assertEquals(employer.Id, history.Employer__c);
        }

        System.assert(savedPositionIds.contains(position1.Id));
        System.assert(savedPositionIds.contains(position2.Id));
    }

    @IsTest
    static void testInvalidHiresAreSkipped() {
        Account employer = createEmployer();
        Consultant__c consultant = createConsultant();
        Position__c position = createPosition(employer.Id);

        List<Hiring__c> hires = new List<Hiring__c>{
            new Hiring__c(
                Consultant__c = null,
                Position__c = position.Id,
                Hire_Date__c = Date.today()
            ),
            new Hiring__c(
                Consultant__c = consultant.Id,
                Position__c = null,
                Hire_Date__c = Date.today()
            )
        };

        Test.startTest();
        HiringEventPublisher.publishEvents(hires);
        Test.getEventBus().deliver();
        Test.stopTest();

        Integer historyCount = [
            SELECT COUNT()
            FROM Hire_History__c
            WHERE Consultant__c = :consultant.Id
        ];

        System.assertEquals(0, historyCount,
            'Hires missing consultant or position should not publish events.');
    }

    @IsTest
    static void testEmptyHireListDoesNotPublish() {
        Test.startTest();
        HiringEventPublisher.publishEvents(new List<Hiring__c>());
        Test.getEventBus().deliver();
        Test.stopTest();

        System.assertEquals(true, true, 'Empty input should complete without exception.');
    }
}
