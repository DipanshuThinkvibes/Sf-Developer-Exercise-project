
global class TimelineDateFieldPicklist extends VisualEditor.DynamicPickList {

    global override VisualEditor.DataRow getDefaultValue() {
        return new VisualEditor.DataRow('Select Date Field', '');
    }

    global override VisualEditor.DynamicPickListRows getValues() {
        List<VisualEditor.DataRow> rows = new List<VisualEditor.DataRow>{
            new VisualEditor.DataRow('Achievement Date', 'Date__c'),
            new VisualEditor.DataRow('Feedback Date', 'Feedback_Date__c')
        };

        return new VisualEditor.DynamicPickListRows(rows);
    }
}
