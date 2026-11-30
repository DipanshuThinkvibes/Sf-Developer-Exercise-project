@IsTest
private class ConsultantRestApiTest {

    @TestSetup
    static void setupData() {
        insert new Consultant__c(
            First_Name__c = 'Rahul',
            Last_Name__c = 'Sharma',
            Email__c = 'rahul@example.com'
        );
    }

    @IsTest
    static void testGetConsultant() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ConsultantApi/';
        req.httpMethod = 'GET';
        req.addParameter('email', 'rahul@example.com');

        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        ConsultantRestApi.getConsultant();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        System.assert(RestContext.response.responseBody.toString().contains('rahul@example.com'));
    }

    @IsTest
    static void testGetNotFound() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ConsultantApi/';
        req.httpMethod = 'GET';
        req.addParameter('email', 'missing@example.com');

        RestContext.request = req;
        RestContext.response = new RestResponse();

        ConsultantRestApi.getConsultant();

        System.assertEquals(404, RestContext.response.statusCode);
    }

    @IsTest
    static void testCreateConsultant() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ConsultantApi/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(
            '{"First_Name__c":"Amit","Last_Name__c":"Verma","Email__c":"amit@example.com"}'
        );

        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        ConsultantRestApi.createConsultant();
        Test.stopTest();

        System.assertEquals(201, RestContext.response.statusCode);
        System.assertEquals(1, [SELECT COUNT() FROM Consultant__c WHERE Email__c = 'amit@example.com']);
    }
}