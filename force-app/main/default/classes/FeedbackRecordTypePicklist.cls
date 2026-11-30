
global class FeedbackRecordTypePicklist extends VisualEditor.DynamicPickList {

    global override VisualEditor.DataRow getDefaultValue() {
        return new VisualEditor.DataRow('Select Record Type', '');
    }

    global override VisualEditor.DynamicPickListRows getValues() {
        List<VisualEditor.DataRow> rows = new List<VisualEditor.DataRow>();

        Schema.DescribeSObjectResult objectDescribe = Review_Feedback__c.SObjectType.getDescribe();
        Map<String, Schema.RecordTypeInfo> recordTypes = objectDescribe.getRecordTypeInfosByDeveloperName();

        for (String developerName : recordTypes.keySet()) {
            Schema.RecordTypeInfo recordType = recordTypes.get(developerName);
            if (recordType.isActive() && !recordType.isMaster()) {
                rows.add(new VisualEditor.DataRow(recordType.getName(), developerName));
            }
        }

        return new VisualEditor.DynamicPickListRows(rows);
    }
}
