
@IsTest
private class HireEventSubscriberHandlerTest {

    private static Account createEmployer() {
        Account employer = new Account(Name = 'Hire Event Test Employer');
        insert employer;
        return employer;
    }

    private static Consultant__c createConsultant() {
        Consultant__c consultant = new Consultant__c(
            Last_Name__c = 'Event Test Consultant',
            Email__c = 'hireeventtest@example.com'
        );
        insert consultant;
        return consultant;
    }

    private static Position__c createPosition(Id employerId) {
        Position__c position = new Position__c(
            Employer__c = employerId,
            Status__c = 'Open',
            Openings__c = 2
        );
        insert position;
        return position;
    }

    @IsTest
    static void testSaveSingleHireEvent() {
        Account employer = createEmployer();
        Consultant__c consultant = createConsultant();
        Position__c position = createPosition(employer.Id);
        Date hireDate = Date.today();

        Hire_Event__e hireEvent = new Hire_Event__e(
            Consultant_Id__c = consultant.Id,
            Employer_Id__c = employer.Id,
            Position_Id__c = position.Id,
            Hire_Date__c = hireDate
        );

        Test.startTest();
        HireEventSubscriberHandler.saveHires(new List<Hire_Event__e>{hireEvent});
        Test.stopTest();

        Hire_History__c history = [
            SELECT Consultant__c, Employer__c, Position__c, Hire_Date__c, Event_Id__c
            FROM Hire_History__c
            WHERE Consultant__c = :consultant.Id
            LIMIT 1
        ];

        System.assertEquals(consultant.Id, history.Consultant__c);
        System.assertEquals(employer.Id, history.Employer__c);
        System.assertEquals(position.Id, history.Position__c);
        System.assertEquals(hireDate, history.Hire_Date__c);
        System.assertEquals(hireEvent.EventUuid, history.Event_Id__c);
    }

    @IsTest
    static void testSaveMultipleHireEvents() {
        Account employer = createEmployer();
        Consultant__c consultant = createConsultant();

        Position__c position1 = createPosition(employer.Id);
        Position__c position2 = createPosition(employer.Id);

        List<Hire_Event__e> events = new List<Hire_Event__e>{
            new Hire_Event__e(
                Consultant_Id__c = consultant.Id,
                Employer_Id__c = employer.Id,
                Position_Id__c = position1.Id,
                Hire_Date__c = Date.today()
            ),
            new Hire_Event__e(
                Consultant_Id__c = consultant.Id,
                Employer_Id__c = employer.Id,
                Position_Id__c = position2.Id,
                Hire_Date__c = Date.today().addDays(-1)
            )
        };

        Test.startTest();
        HireEventSubscriberHandler.saveHires(events);
        Test.stopTest();

        List<Hire_History__c> histories = [
            SELECT Consultant__c, Employer__c, Position__c, Hire_Date__c
            FROM Hire_History__c
            WHERE Consultant__c = :consultant.Id
        ];

        System.assertEquals(2, histories.size(), 'Both events should create history records.');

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
    static void testSaveEmptyEventList() {
        Integer initialCount = [SELECT COUNT() FROM Hire_History__c];

        Test.startTest();
        HireEventSubscriberHandler.saveHires(new List<Hire_Event__e>());
        Test.stopTest();

        Integer finalCount = [SELECT COUNT() FROM Hire_History__c];

        System.assertEquals(initialCount, finalCount,
            'An empty event list should not insert hire history records.');
    }
}
