
public with sharing class OrderShippingToCustomerUserService {

    public static void createOrderShippingToCustomerUser(
        List<Order> newOrder,
        Map<Id, Order> oldOrderMap
    ) {

        Set<Id> shippedOrderIds = new Set<Id>();
        Set<Id> accountIds = new Set<Id>();
        Set<Id> opportunityIds = new Set<Id>();

        // 1. Identify newly shipped Orders
        for (Order ord : newOrder) {

            Order oldOrd = oldOrderMap.get(ord.Id);

            if (oldOrd != null &&
                oldOrd.Status != 'Shipped' &&
                ord.Status == 'Shipped') {

                shippedOrderIds.add(ord.Id);

                if (ord.AccountId != null) {
                    accountIds.add(ord.AccountId);
                }

                if (ord.Opportunity__c != null) {
                    opportunityIds.add(ord.Opportunity__c);
                }
            }
        }

        System.debug('Shipped Order IDs: ' + shippedOrderIds);
        System.debug('Account IDs: ' + accountIds);
        System.debug('Opportunity IDs: ' + opportunityIds);

        // 2. Stop if no eligible Orders exist
        if (shippedOrderIds.isEmpty()) {
            System.debug('No newly shipped Orders found.');
            return;
        }

        if (opportunityIds.isEmpty()) {
            System.debug('No Opportunities associated with Orders.');
            return;
        }

        if (accountIds.isEmpty()) {
            System.debug('No Accounts associated with Orders.');
            return;
        }

        // 3. Retrieve Primary Support Contacts
        List<Contact> contacts = [
            SELECT Id, Name, FirstName, LastName,
                   Email, AccountId
            FROM Contact
            WHERE Id IN (
                SELECT ContactId
                FROM OpportunityContactRole
                WHERE OpportunityId IN :opportunityIds
                AND Role = 'Primary Support'
            )
            AND AccountId IN :accountIds
            AND Email != null
        ];

        System.debug('Contacts Found: ' + contacts.size());

        // 4. Stop if no matching Contacts
        if (contacts.isEmpty()) {

            System.debug(
                'No eligible Primary Support Contacts found.'
            );

            return;
        }

        // 5. Execute Queueable only for eligible Contacts
        Id jobId = System.enqueueJob(
            new CustomerCommunityUser(contacts)
        );

        System.debug('Customer Community User Job ID: ' + jobId);
    }
}
