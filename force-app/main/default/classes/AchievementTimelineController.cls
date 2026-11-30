
public with sharing class AchievementTimelineController {

    // Wrapper Classes

    public class TimelineField {
        @AuraEnabled public String apiName;
        @AuraEnabled public String label;
        @AuraEnabled public String value;

        public TimelineField(String apiName, String label, String value) {
            this.apiName = apiName;
            this.label = label;
            this.value = value;
        }
    }

    public class FieldGroup {
        @AuraEnabled public String key;
        @AuraEnabled public String label;
        @AuraEnabled public List<TimelineField> fields = new List<TimelineField>();

        public FieldGroup(String key, String label) {
            this.key = key;
            this.label = label;
        }
    }

    public class TimelineItem {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String recordUrl;
        @AuraEnabled public List<FieldGroup> fieldGroups = new List<FieldGroup>();
    }

    public class YearGroup {
        @AuraEnabled public String sectionName;
        @AuraEnabled public Integer count = 0;
        @AuraEnabled public List<TimelineItem> items = new List<TimelineItem>();

        public YearGroup(String sectionName) {
            this.sectionName = sectionName;
        }
    }

    public class TimelineResponse {
        @AuraEnabled public String timelineObjectApiName ;
        @AuraEnabled public String tabName;
        @AuraEnabled public List<YearGroup> yearGroups = new List<YearGroup>();
    }

    // Main Wire Method

    @AuraEnabled(cacheable=true)
    public static TimelineResponse getTimeline(
        Id recordId,
        String tabName,
        String timelineObjectApiName ,
        String parentLookupField,
        String recordTypeDeveloperName,
        String dateField,
        List<String> fieldSetNames,
        String sortOrder
    ) {
        if (recordId == null || String.isBlank(timelineObjectApiName ) ||
            String.isBlank(dateField) || String.isBlank(parentLookupField)) {
            throw new AuraHandledException('Required timeline configuration is missing.');
        }

        Schema.SObjectType objectType = Schema.getGlobalDescribe().get(timelineObjectApiName );

        if (objectType == null) {
            throw new AuraHandledException('Invalid object API name: ' + timelineObjectApiName );
        }

        Schema.DescribeSObjectResult objectDescribe = objectType.getDescribe();
        Map<String, Schema.SObjectField> objectFields = objectDescribe.fields.getMap();

        // Validate Date Field

        Schema.SObjectField dateToken = objectFields.get(dateField);

        if (dateToken == null) {
            throw new AuraHandledException('Date field "' + dateField + '" does not exist on ' + timelineObjectApiName  + '.');
        }

        Schema.DisplayType dateType = dateToken.getDescribe().getType();

        if (dateType != Schema.DisplayType.DATE && dateType != Schema.DisplayType.DATETIME) {
            throw new AuraHandledException('Field "' + dateField + '" must be a Date or DateTime field.');
        }

        // Validate Parent Lookup Field

        Schema.SObjectField parentToken = objectFields.get(parentLookupField);

        if (parentToken == null) {
            throw new AuraHandledException('Parent lookup field "' + parentLookupField + '" does not exist on ' + timelineObjectApiName  + '.');
        }

        if (parentToken.getDescribe().getType() != Schema.DisplayType.REFERENCE) {
            throw new AuraHandledException('Field "' + parentLookupField + '" must be a Lookup or Master-Detail field.');
        }

        Boolean referencesConsultant = false;

        for (Schema.SObjectType referenceType : parentToken.getDescribe().getReferenceTo()) {
            if (referenceType.getDescribe().getName() == 'Consultant__c') {
                referencesConsultant = true;
                break;
            }
        }

        if (!referencesConsultant) {
            throw new AuraHandledException('Parent lookup field must reference Consultant__c.');
        }

        // Resolve Consultant Id

        Id consultantId = resolveConsultantId(recordId);

        // Resolve Record Type Developer Name

        Id recordTypeId;
system.debug('Input Record Type Developer Name: ' + recordTypeDeveloperName);
    if (tabName == 'SelfReview' || tabName == 'EmployerFeedback') {
        if (String.isNotBlank(recordTypeDeveloperName)) {
            Schema.RecordTypeInfo recordTypeInfo = objectDescribe
                .getRecordTypeInfosByDeveloperName()
                .get(recordTypeDeveloperName);

            if (recordTypeInfo == null || recordTypeInfo.isMaster()) {
                throw new AuraHandledException('Invalid Record Type Developer Name: ' + recordTypeDeveloperName);
            }
            system.debug('Resolved Record Type Info: ' + recordTypeInfo);
            
            recordTypeId = recordTypeInfo.getRecordTypeId();
          
        }
    }
  System.debug('Resolved Record Type ID: ' + recordTypeId);
        // Prepare Response

        TimelineResponse response = new TimelineResponse();
        response.timelineObjectApiName  = timelineObjectApiName ;
        response.tabName = tabName;

        // Read Configured Field Sets

        List<Schema.FieldSet> fieldSets = new List<Schema.FieldSet>();
       List<String> groupKeys;
        List<String> groupLabels;

        if (tabName == 'EmployerFeedback') {
            groupKeys = new List<String>{'givenBy', 'ratings', 'comments'};
            groupLabels = new List<String>{'Given By', 'Ratings', 'Comments'};
        } else if (tabName == 'SelfReview') {
            groupKeys = new List<String>{'selfReview'};
            groupLabels = new List<String>{'Self Review'};
        } else {
            groupKeys = new List<String>{'header', 'score', 'detail'};
            groupLabels = new List<String>{'Header', 'Score', 'Details'};
        }
        Set<String> selectedFields = new Set<String>{
            'Id', 'Name', dateField, parentLookupField
        };

        if (recordTypeId != null) selectedFields.add('RecordTypeId');

        if (fieldSetNames != null) {
            for (Integer i = 0; i < fieldSetNames.size() && i < 3; i++) {
                String fieldSetName = fieldSetNames[i];

                if (String.isBlank(fieldSetName)) {
                    fieldSets.add(null);
                    continue;
                }

                Schema.FieldSet fieldSet = objectDescribe.fieldSets.getMap().get(fieldSetName);

                if (fieldSet == null) {
                    throw new AuraHandledException('Invalid Field Set: ' + fieldSetName);
                }

                fieldSets.add(fieldSet);

                for (Schema.FieldSetMember member : fieldSet.getFields()) {
                    selectedFields.add(member.getFieldPath());
                }
            }
        }

        // Build Dynamic Query

        String query = 'SELECT ' + String.join(new List<String>(selectedFields), ', ') +
            ' FROM ' + timelineObjectApiName  +
            ' WHERE ' + parentLookupField + ' = :consultantId';

        Map<String, Object> binds = new Map<String, Object>{
            'consultantId' => consultantId
        };

        if (recordTypeId != null) {
            query += ' AND RecordTypeId = :recordTypeId';
            binds.put('recordTypeId', recordTypeId);
        }

        query += ' ORDER BY ' + dateField + (sortOrder == 'Oldest' ? ' ASC' : ' DESC');
        System.debug('Timeline SOQL: ' + query);
System.debug('Timeline Binds: ' + binds);
        List<SObject> records = Database.queryWithBinds(query, binds, AccessLevel.USER_MODE);

        // Group Records by Year

        Map<String, YearGroup> yearMap = new Map<String, YearGroup>();

        for (SObject record : records) {
            Object dateValue = record.get(dateField);
            String year = dateValue == null ? 'Undated' : String.valueOf(dateValue).substring(0, 4);

            if (!yearMap.containsKey(year)) {
                yearMap.put(year, new YearGroup(year));
            }

            TimelineItem item = new TimelineItem();
            item.id = (Id) record.get('Id');
            item.name = String.valueOf(record.get('Name'));
            item.recordUrl = '/' + item.id;

            // Create Field Groups

            for (Integer i = 0; i < fieldSets.size() && i < 3; i++) {
                if (fieldSets[i] == null) continue;

                FieldGroup groupyear = new FieldGroup(groupKeys[i], groupLabels[i]);

                for (Schema.FieldSetMember member : fieldSets[i].getFields()) {
                    String fieldPath = member.getFieldPath();
                    Object fieldValue = getFieldValue(record, fieldPath);

                    groupyear.fields.add(new TimelineField(
                        fieldPath,
                        member.getLabel(),
                        fieldValue == null ? '' : String.valueOf(fieldValue)
                    ));
                }

                item.fieldGroups.add(groupyear);
            }

            YearGroup currentYear = yearMap.get(year);
            currentYear.items.add(item);
            currentYear.count++;
        }

        // Keep Year Groups in the Selected Sort Order

        List<String> years = new List<String>(yearMap.keySet());

            years.sort();

        if (sortOrder != 'Oldest') {
            List<String> reversedYears = new List<String>();

            for (Integer i = years.size() - 1; i >= 0; i--) {
                reversedYears.add(years[i]);
            }

            years = reversedYears;
        }

        for (String year : years) {
            response.yearGroups.add(yearMap.get(year));
        }

        return response;
    }

    // Resolve Consultant Id

    private static Id resolveConsultantId(Id recordId) {
        String sourceObject = recordId.getSObjectType().getDescribe().getName();

        if (sourceObject == 'Consultant__c') {
            return recordId;
        }

        Schema.SObjectType sourceType = recordId.getSObjectType();
        Map<String, Schema.SObjectField> sourceFields = sourceType.getDescribe().fields.getMap();

        if (!sourceFields.containsKey('Consultant__c')) {
            throw new AuraHandledException('The current record is not related to a Consultant.');
        }

        SObject sourceRecord = Database.queryWithBinds(
            'SELECT Consultant__c FROM ' + sourceObject + ' WHERE Id = :recordId',
            new Map<String, Object>{'recordId' => recordId},
            AccessLevel.USER_MODE
        );

        Id consultantId = (Id) sourceRecord.get('Consultant__c');

        if (consultantId == null) {
            throw new AuraHandledException('No Consultant is associated with the current record.');
        }

        return consultantId;
    }

    // Read Field Set Values

    private static Object getFieldValue(SObject record, String fieldPath) {
        if (!fieldPath.contains('.')) {
            return record.get(fieldPath);
        }

        List<String> relationships = fieldPath.split('\\.');
        SObject currentRecord = record;

        for (Integer i = 0; i < relationships.size() - 1; i++) {
            currentRecord = currentRecord.getSObject(relationships[i]);

            if (currentRecord == null) {
                return null;
            }
        }

        return currentRecord.get(relationships[relationships.size() - 1]);
    }
}
