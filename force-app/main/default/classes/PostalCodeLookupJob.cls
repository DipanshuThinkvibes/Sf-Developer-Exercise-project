public with sharing class PostalCodeLookupJob implements Queueable, Database.AllowsCallouts {
    private List<Id> accountIds;

    public PostalCodeLookupJob(Set<Id> accountIds) {
        this.accountIds = new List<Id>(accountIds);
    }

    public void execute(QueueableContext context) {
        List<Id> currentIds = new List<Id>();
        List<Id> remainingIds = new List<Id>();

        for (Integer i = 0; i < accountIds.size(); i++) {
            if (i < 100)
                currentIds.add(accountIds[i]);
            else 
                remainingIds.add(accountIds[i]);
        }

        List<Account> accounts = [SELECT Id, BillingPostalCode FROM Account WHERE Id IN :currentIds];
        List<Account> accountsToUpdate = new List<Account>();
        List<Integration_Error__c> errors = new List<Integration_Error__c>();
        Http http = new Http();

        for (Account account : accounts) {
            try {
                if (!Pattern.matches('^[0-9]{6}$', account.BillingPostalCode))
                     throw new CalloutException('Invalid Indian PIN code');

                HttpRequest request = new HttpRequest();
                request.setEndpoint('callout:India_Postal_API/pincode/' + account.BillingPostalCode);
                request.setMethod('GET');
                request.setTimeout(10000);

                HttpResponse response = http.send(request);

                if (response.getStatusCode() != 200)
                     throw new PostalApiException('API returned HTTP ' + response.getStatusCode());

                List<Object> results = (List<Object>)JSON.deserializeUntyped(response.getBody());
                Map<String, Object> result = (Map<String, Object>) results[0];

                if (String.valueOf(result.get('Status')).toLowerCase() != 'success')
                     throw new PostalApiException('PIN code not found');

                List<Object> offices = (List<Object>)result.get('PostOffice');
                Map<String, Object> office = (Map<String, Object>) offices[0];

                accountsToUpdate.add(
                    new Account(Id = account.Id, 
                    BillingCity = (String) office.get('District'), 
                    BillingState = (String) office.get('State')));
            } catch (Exception e) {
                errors.add(new Integration_Error__c(Employer__c = account.Id, Postal_Code__c = account.BillingPostalCode, Error_Message__c = e.getMessage(), Failed_At__c = System.now()));
            }
        }

        if (!accountsToUpdate.isEmpty()) 
            update accountsToUpdate;
        if (!errors.isEmpty()) 
            insert errors;
        if (!remainingIds.isEmpty())
             System.enqueueJob(new PostalCodeLookupJob(new Set<Id>(remainingIds)));
    }

    public class PostalApiException extends Exception {}
}