@RestResource(urlMapping='/ConsultantApi/*')
global with sharing class ConsultantRestApi {

    @HttpGet
    global static void getConsultant() {
        RestResponse res = RestContext.response;
        String email = RestContext.request.params.get('email');

        if (String.isBlank(email)) {
            res.statusCode = 400;
            res.responseBody = Blob.valueOf('{"error":"Email is required"}');
            return;
        }

        List<Consultant__c> consultants = [
            SELECT Id, First_Name__c, Last_Name__c, Email__c
            FROM Consultant__c
            WHERE Email__c = :email
            WITH USER_MODE
            LIMIT 1
        ];

        if (consultants.isEmpty()) {
            res.statusCode = 404;
            res.responseBody = Blob.valueOf('{"error":"Consultant not found"}');
            return;
        }

        res.statusCode = 200;
        res.addHeader('Content-Type', 'application/json');
        res.responseBody = Blob.valueOf(JSON.serialize(consultants[0]));
    }

    @HttpPost
    global static void createConsultant() {
        RestResponse res = RestContext.response;

        try {
            Consultant__c consultant = (Consultant__c)JSON.deserialize(
                RestContext.request.requestBody.toString(),
                Consultant__c.class
            );

            if (String.isBlank(consultant.Last_Name__c) || String.isBlank(consultant.Email__c)) {
                res.statusCode = 400;
                res.responseBody = Blob.valueOf('{"error":"Last Name and Email are required"}');
                return;
            }

            insert as user consultant;

            res.statusCode = 201;
            res.addHeader('Content-Type', 'application/json');
            res.responseBody = Blob.valueOf(JSON.serialize(consultant));

        } catch (Exception e) {
            res.statusCode = 400;
            res.responseBody = Blob.valueOf(JSON.serialize(
                new Map<String, String>{'error' => e.getMessage()}
            ));
        }
    }
}