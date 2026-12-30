public with sharing class PostalCodeLookupJob
    implements Queueable, Database.AllowsCallouts {

    private List<Id> accountIds;

    public PostalCodeLookupJob(Set<Id> accountIds) {
        this.accountIds = new List<Id>(accountIds);
    }

    public void execute(QueueableContext context) {

        List<Id> currentIds = new List<Id>();
        Set<Id> remainingIds = new Set<Id>();

        // Process 10 records per transaction.
        for (Integer i = 0; i < accountIds.size(); i++) {
            if (i < 10) {
                currentIds.add(accountIds[i]);
            } else {
                remainingIds.add(accountIds[i]);
            }
        }

        List<Account> accounts = [
            SELECT Id, BillingPostalCode
            FROM Account
            WHERE Id IN :currentIds
            WITH USER_MODE
        ];

        List<Account> accountsToUpdate = new List<Account>();

        List<Integration_Error__c> errors =
            new List<Integration_Error__c>();

        Map<Id, Account> originalAccounts =
            new Map<Id, Account>(accounts);

        Http http = new Http();

        for (Account employer : accounts) {

            try {

                String postalCode = employer.BillingPostalCode;

                if (String.isBlank(postalCode) ||
                    !Pattern.matches(
                        '^[0-9]{6}$', postalCode.trim()
                    )) {

                    throw new PostalApiException(
                        'Invalid Indian PIN code'
                    );
                }

                HttpRequest request = new HttpRequest();

                request.setEndpoint(
                    'callout:India_Postal_API/pincode/' +
                    postalCode.trim()
                );

                request.setMethod('GET');
                request.setTimeout(10000);

                HttpResponse response = http.send(request);

                System.debug(
                    'STATUS CODE: ' +
                    response.getStatusCode()
                );

                System.debug(
                    'RESPONSE BODY: ' +
                    response.getBody()
                );

                if (response.getStatusCode() != 200) {

                    throw new PostalApiException(
                        'API returned HTTP ' +
                        response.getStatusCode()
                    );
                }

                List<Object> results =
                    (List<Object>) JSON.deserializeUntyped(
                        response.getBody()
                    );

                if (results == null || results.isEmpty()) {
                    throw new PostalApiException(
                        'Empty API response'
                    );
                }

                Map<String, Object> result =
                    (Map<String, Object>) results[0];

                if (!'Success'.equalsIgnoreCase(
                    String.valueOf(result.get('Status'))
                )) {

                    throw new PostalApiException(
                        'PIN code not found: ' +
                        String.valueOf(result.get('Message'))
                    );
                }

                List<Object> offices =
                    (List<Object>) result.get('PostOffice');

                if (offices == null || offices.isEmpty()) {
                    throw new PostalApiException(
                        'No post offices found'
                    );
                }

                Map<String, Object> office =
                    (Map<String, Object>) offices[0];

                String city = (String) office.get('District');
                String state = (String) office.get('State');

                if (String.isBlank(city) ||
                    String.isBlank(state)) {

                    throw new PostalApiException(
                        'City or State missing in API response'
                    );
                }

                System.debug('CITY: ' + city);
                System.debug('STATE: ' + state);

                accountsToUpdate.add(
                    new Account(
                        Id = employer.Id,
                        BillingCity = city,
                        BillingState = state
                    )
                );

            } catch (Exception e) {

                System.debug(
                    LoggingLevel.ERROR,
                    'POSTAL API ERROR: ' + e.getMessage()
                );

                errors.add(
                    createError(employer, e.getMessage())
                );
            }
        }

        // Verify that the postal code has not changed
        // while the callouts were running.

        Map<Id, Account> currentAccounts =
            new Map<Id, Account>([
                SELECT Id, BillingPostalCode
                FROM Account
                WHERE Id IN :currentIds
                WITH USER_MODE
                FOR UPDATE
            ]);

        List<Account> validUpdates = new List<Account>();

        for (Account employer : accountsToUpdate) {

            Account current = currentAccounts.get(employer.Id);
            Account original = originalAccounts.get(employer.Id);

            if (current != null &&
                current.BillingPostalCode ==
                original.BillingPostalCode) {

                validUpdates.add(employer);
            }
        }

        // Update records independently.

        if (!validUpdates.isEmpty()) {

            try {

                Database.SaveResult[] updateResults =
                    Database.update(
                        validUpdates,
                        false,
                        AccessLevel.USER_MODE
                    );

                for (Integer i = 0;
                     i < updateResults.size(); i++) {

                    if (updateResults[i].isSuccess()) {

                        System.debug(
                            'ACCOUNT UPDATED: ' +
                            validUpdates[i].Id
                        );

                    } else {

                        for (Database.Error err :
                            updateResults[i].getErrors()) {

                            System.debug(
                                LoggingLevel.ERROR,
                                'ACCOUNT UPDATE ERROR: ' +
                                err.getMessage()
                            );

                            System.debug(
                                'FAILED FIELDS: ' +
                                err.getFields()
                            );

                            errors.add(
                                createError(
                                    originalAccounts.get(
                                        validUpdates[i].Id
                                    ),
                                    err.getMessage()
                                )
                            );
                        }
                    }
                }

            } catch (Exception e) {

                System.debug(
                    LoggingLevel.ERROR,
                    'ACCOUNT DML ERROR: ' + e.getMessage()
                );

                for (Account employer : validUpdates) {

                    errors.add(
                        createError(
                            originalAccounts.get(employer.Id),
                            e.getMessage()
                        )
                    );
                }
            }
        }

        // Save integration errors independently.

        if (!errors.isEmpty()) {

            try {

                Database.SaveResult[] logResults =
                    Database.insert(
                        errors,
                        false,
                        AccessLevel.USER_MODE
                    );

                for (Database.SaveResult result : logResults) {

                    if (!result.isSuccess()) {

                        for (Database.Error err :
                            result.getErrors()) {

                            System.debug(
                                LoggingLevel.ERROR,
                                'ERROR LOG INSERT FAILED: ' +
                                err.getMessage()
                            );

                            System.debug(
                                'FAILED LOG FIELDS: ' +
                                err.getFields()
                            );
                        }
                    }
                }

            } catch (Exception e) {

                System.debug(
                    LoggingLevel.ERROR,
                    'ERROR LOGGING FAILED: ' + e.getMessage()
                );
            }
        }

        // Process remaining records.

        if (!remainingIds.isEmpty()) {

            System.enqueueJob(
                new PostalCodeLookupJob(remainingIds)
            );
        }
    }

    private static Integration_Error__c createError(
        Account employer,
        String message
    ) {

        Integer maxLength =
            Integration_Error__c.Error_Message__c
            .getDescribe().getLength();

        if (message != null &&
            message.length() > maxLength) {

            message = message.substring(0, maxLength);
        }

        return new Integration_Error__c(

            Employer__c = employer.Id,

            Postal_Code__c = employer.BillingPostalCode,

            Error_Message__c = message,

            Failed_At__c = System.now()
        );
    }

    public class PostalApiException extends Exception {}
}