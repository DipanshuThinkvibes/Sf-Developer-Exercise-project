global class TimelineTabPicklist extends VisualEditor.DynamicPickList {

    global override VisualEditor.DataRow getDefaultValue() {
        return new VisualEditor.DataRow('Achievements', 'Achievement');
    }

    global override VisualEditor.DynamicPickListRows getValues() {
        List<VisualEditor.DataRow> rows = new List<VisualEditor.DataRow>{
            new VisualEditor.DataRow('Achievements', 'Achievement'),
            new VisualEditor.DataRow('Self Review', 'SelfReview'),
            new VisualEditor.DataRow('Employer Feedback', 'EmployerFeedback')
        };

        return new VisualEditor.DynamicPickListRows(rows);
    }
}