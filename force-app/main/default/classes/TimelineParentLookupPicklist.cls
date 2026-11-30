
global class TimelineParentLookupPicklist extends VisualEditor.DynamicPickList {

    global override VisualEditor.DataRow getDefaultValue() {
        return new VisualEditor.DataRow('Consultant', 'Consultant__c');
    }

    global override VisualEditor.DynamicPickListRows getValues() {
        List<VisualEditor.DataRow> rows = new List<VisualEditor.DataRow>{
            new VisualEditor.DataRow('Consultant', 'Consultant__c')
        };

        return new VisualEditor.DynamicPickListRows(rows);
    }
}
