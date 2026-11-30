@IsTest
private class PostalCodeLookupJobTest {
    private static Account createAccount() {
        Account account = new Account(Name = 'Postal Test Employer', BillingPostalCode = '302001');
        insert account;
        return account;
    }

    @IsTest
    static void testSuccess() {
        Account account = createAccount();
        Test.setMock(HttpCalloutMock.class, new PostalCodeLookupMock(200, false));

        Test.startTest();
        System.enqueueJob(new PostalCodeLookupJob(new Set<Id>{account.Id}));
        Test.stopTest();

        account = [SELECT BillingCity, BillingState FROM Account WHERE Id = :account.Id];
        System.assertEquals('Jaipur', account.BillingCity);
        System.assertEquals('Rajasthan', account.BillingState);
    }

    @IsTest
    static void testServerError() {
        Account account = createAccount();
        Test.setMock(HttpCalloutMock.class, new PostalCodeLookupMock(500, false));

        Test.startTest();
        System.enqueueJob(new PostalCodeLookupJob(new Set<Id>{account.Id}));
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Integration_Error__c WHERE Employer__c = :account.Id]);
        System.assertEquals('302001', [SELECT BillingPostalCode FROM Account WHERE Id = :account.Id].BillingPostalCode);
    }

    @IsTest
    static void testTimeout() {
        Account account = createAccount();
        Test.setMock(HttpCalloutMock.class, new PostalCodeLookupMock(200, true));

        Test.startTest();
        System.enqueueJob(new PostalCodeLookupJob(new Set<Id>{account.Id}));
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Integration_Error__c WHERE Employer__c = :account.Id]);
    }
}