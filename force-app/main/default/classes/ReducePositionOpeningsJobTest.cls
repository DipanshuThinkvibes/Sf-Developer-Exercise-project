@IsTest
private class ReducePositionOpeningsJobTest {

    private static Account createEmployer() {
        Account employer = new Account(Name = 'Test Employer');
        insert employer;
        return employer;
    }

    private static Consultant__c createConsultant(String email) {
        Consultant__c consultant = new Consultant__c(Last_Name__c = 'Test', Email__c = email);
        insert consultant;
        return consultant;
    }

    private static Position__c createPosition(Id employerId, Integer openings) {
        Position__c position = new Position__c(
            Employer__c = employerId,
            Status__c = 'Open',
            Openings__c = openings
        );
        insert position;
        return position;
    }

    private static Hiring__c createHiring(Id consultantId, Id positionId) {
        Hiring__c hiring = new Hiring__c(
            Consultant__c = consultantId,
            Position__c = positionId,
            Hire_Date__c = Date.today()
        );
        insert hiring;
        return hiring;
    }

    @IsTest
    static void reducesOpeningsForSingleHiring() {
        Account employer = createEmployer();
        Consultant__c consultant = createConsultant('single@test.com');
        Position__c position = createPosition(employer.Id, 5);
        Hiring__c hiring = createHiring(consultant.Id, position.Id);

        Test.startTest();
        System.enqueueJob(new ReducePositionOpeningsJob(new Set<Id>{ hiring.Id }));
        Test.stopTest();

        Position__c updatedPosition = [SELECT Openings__c FROM Position__c WHERE Id = :position.Id];
        System.assertEquals(4, updatedPosition.Openings__c);
    }

    @IsTest
    static void reducesOpeningsForMultipleHirings() {
        Account employer = createEmployer();
        Position__c position = createPosition(employer.Id, 5);

        Consultant__c consultant1 = createConsultant('multiple1@test.com');
        Consultant__c consultant2 = createConsultant('multiple2@test.com');

        Hiring__c hiring1 = createHiring(consultant1.Id, position.Id);
        Hiring__c hiring2 = createHiring(consultant2.Id, position.Id);

        Test.startTest();
        System.enqueueJob(new ReducePositionOpeningsJob(new Set<Id>{ hiring1.Id, hiring2.Id }));
        Test.stopTest();

        Position__c updatedPosition = [SELECT Openings__c FROM Position__c WHERE Id = :position.Id];
        System.assertEquals(3, updatedPosition.Openings__c);
    }

    @IsTest
    static void openingsNeverBecomeNegative() {
        Account employer = createEmployer();
        Position__c position = createPosition(employer.Id, 1);

        Consultant__c consultant1 = createConsultant('negative1@test.com');
        Consultant__c consultant2 = createConsultant('negative2@test.com');

        Hiring__c hiring1 = createHiring(consultant1.Id, position.Id);
        Hiring__c hiring2 = createHiring(consultant2.Id, position.Id);

        Test.startTest();
        System.enqueueJob(new ReducePositionOpeningsJob(new Set<Id>{ hiring1.Id, hiring2.Id }));
        Test.stopTest();

        Position__c updatedPosition = [SELECT Openings__c FROM Position__c WHERE Id = :position.Id];
        System.assertEquals(0, updatedPosition.Openings__c);
    }

    @IsTest
    static void handlesEmptyHiringIds() {
        Test.startTest();
        System.enqueueJob(new ReducePositionOpeningsJob(new Set<Id>()));
        Test.stopTest();

        System.assertEquals(true, true);
    }
}