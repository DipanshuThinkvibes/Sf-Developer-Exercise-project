
global class AchievementFieldSetPicklist extends VisualEditor.DynamicPickList {

    global override VisualEditor.DataRow getDefaultValue() {
        return new VisualEditor.DataRow('Select Field Set', '');
    }

    global override VisualEditor.DynamicPickListRows getValues() {
        List<VisualEditor.DataRow> rows = new List<VisualEditor.DataRow>();

        addFieldSets(rows, 'Achievement__c', 'Achievement');
        addFieldSets(rows, 'Review_Feedback__c', 'Feedback');
        addFieldSets(rows, 'Talent_Review__c', 'Talent Review');

        return new VisualEditor.DynamicPickListRows(rows);
    }

    private static void addFieldSets(List<VisualEditor.DataRow> rows, String objectApiName, String objectLabel) {
        Schema.SObjectType objectType = Schema.getGlobalDescribe().get(objectApiName);
        if (objectType == null) return;

        Map<String, Schema.FieldSet> fieldSets = objectType.getDescribe().fieldSets.getMap();

        for (String fieldSetName : fieldSets.keySet()) {
            Schema.FieldSet fieldSet = fieldSets.get(fieldSetName);
            rows.add(new VisualEditor.DataRow(objectLabel + ' - ' + fieldSet.getLabel(), fieldSetName));
        }
    }
}
