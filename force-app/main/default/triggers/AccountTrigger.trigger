trigger AccountTrigger on Account (after update) {
    Set<Id> accountIds = new Set<Id>();

    for (Account account : Trigger.new) {
        if (account.BillingPostalCode != Trigger.oldMap.get(account.Id).BillingPostalCode && String.isNotBlank(account.BillingPostalCode))
             accountIds.add(account.Id);
    }

    if (!accountIds.isEmpty()) 
        System.enqueueJob(new PostalCodeLookupJob(accountIds));
}