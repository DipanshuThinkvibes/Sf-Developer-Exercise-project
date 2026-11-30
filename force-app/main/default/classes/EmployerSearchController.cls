
public with sharing class EmployerSearchController {

    public class SearchResult {
        @AuraEnabled public List<Account> records;
        @AuraEnabled public Integer totalRecords;
        @AuraEnabled public String firstCursorValue;
        @AuraEnabled public String firstCursorId;
        @AuraEnabled public String lastCursorValue;
        @AuraEnabled public String lastCursorId;

        public SearchResult(List<Account> records, Integer totalRecords) {
            this.records = records;
            this.totalRecords = totalRecords;

            if (!records.isEmpty()) {
                Account firstRecord = records[0];
                Account lastRecord = records[records.size() - 1];

                firstCursorValue = String.valueOf(firstRecord.get('Name'));
                firstCursorId = firstRecord.Id;
                lastCursorValue = String.valueOf(lastRecord.get('Name'));
                lastCursorId = lastRecord.Id;
            }
        }
    }

    @AuraEnabled
    public static SearchResult searchEmployers(
        String employerName,
        String domain,
        String industry,
        String billingCity,
        Integer pageSize,
        String sortField,
        String sortDirection,
        String cursorValue,
        String cursorId,
        String navigation
    ) {
        pageSize = pageSize == null || pageSize < 1 ? 10 : Math.min(pageSize, 100);

        Set<String> allowedFields = new Set<String>{
            'Name', 'Domain__c', 'Industry', 'BillingCity'
        };

        if (!allowedFields.contains(sortField)) sortField = 'Name';

        sortDirection = sortDirection == 'desc' ? 'DESC' : 'ASC';
        navigation = String.isBlank(navigation) ? 'FIRST' : navigation.toUpperCase();

        Map<String, Object> binds = new Map<String, Object>();
        String whereClause = ' WHERE Id != null';

        if (String.isNotBlank(employerName)) {
            binds.put('employerName', '%' + employerName + '%');
            whereClause += ' AND Name LIKE :employerName';
        }

        if (String.isNotBlank(domain)) {
            binds.put('domain', domain);
            whereClause += ' AND Domain__c = :domain';
        }

        if (String.isNotBlank(industry)) {
            binds.put('industry', industry);
            whereClause += ' AND Industry = :industry';
        }

        if (String.isNotBlank(billingCity)) {
            binds.put('billingCity', '%' + billingCity + '%');
            whereClause += ' AND BillingCity LIKE :billingCity';
        }

        Integer totalRecords = (Integer) Database.countQueryWithBinds(
            'SELECT COUNT() FROM Account' + whereClause,
            binds,
            AccessLevel.USER_MODE
        );

        String orderDirection = sortDirection;
        String cursorCondition = '';

        if (navigation == 'NEXT' || navigation == 'PREVIOUS') {
            if (String.isNotBlank(cursorValue) && String.isNotBlank(cursorId)) {
                binds.put('cursorValue', cursorValue);
                binds.put('cursorId', cursorId);

                Boolean forward = navigation == 'NEXT';
                Boolean ascending = sortDirection == 'ASC';
                Boolean greaterThan = forward == ascending;

                String operator = greaterThan ? '>' : '<';

                cursorCondition = ' AND (' + sortField + ' ' + operator +
                    ' :cursorValue OR (' + sortField + ' = :cursorValue AND Id ' +
                    operator + ' :cursorId))';
            }
        }

        if (navigation == 'PREVIOUS' || navigation == 'LAST') {
            orderDirection = sortDirection == 'ASC' ? 'DESC' : 'ASC';
        }

        String query = 'SELECT Id, Name, Domain__c, Industry, BillingCity ' +
            'FROM Account' + whereClause + cursorCondition +
            ' ORDER BY ' + sortField + ' ' + orderDirection +
            ', Id ' + orderDirection +
            ' LIMIT ' + pageSize;

        List<Account> records = Database.queryWithBinds(
            query,
            binds,
            AccessLevel.USER_MODE
        );

        if (navigation == 'PREVIOUS' || navigation == 'LAST') {
            List<Account> reversedRecords = new List<Account>();
            
            for (Integer i = records.size() - 1; i >= 0; i--) {
                reversedRecords.add(records[i]);
            }

    records = reversedRecords;
}
        return new SearchResult(records, totalRecords);
    }
}
