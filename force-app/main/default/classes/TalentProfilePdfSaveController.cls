
public with sharing class TalentProfilePdfSaveController {
    public Id reviewId { get; set; }

    public TalentProfilePdfSaveController() {
        reviewId = ApexPages.currentPage().getParameters().get('id');
    }

    public PageReference savePdf() {
        if (reviewId == null) {
            ApexPages.addMessage(new ApexPages.Message(
                ApexPages.Severity.ERROR,
                'Talent Review record Id is missing.'
            ));
            return null;
        }

        Talent_Review__c review = [
            SELECT Id, Name, Consultant__r.First_Name__c,
                   Consultant__r.Last_Name__c
            FROM Talent_Review__c
            WHERE Id = :reviewId
            LIMIT 1
        ];

        String consultantName = review.Consultant__r.First_Name__c + ' ' +
            review.Consultant__r.Last_Name__c;

        String fileName = review.Name + ' - ' + consultantName;

        PageReference pdfPage = Page.TalentProfilePdf;
        pdfPage.getParameters().put('id', String.valueOf(reviewId));

        Blob pdfBlob = pdfPage.getContentAsPDF();

        ContentVersion file = new ContentVersion();
        file.Title = fileName;
        file.PathOnClient = fileName + '.pdf';
        file.VersionData = pdfBlob;
        file.FirstPublishLocationId = reviewId;
        insert file;

        ApexPages.addMessage(new ApexPages.Message(
            ApexPages.Severity.CONFIRM,
            'Consultant Profile PDF saved successfully.'
        ));

        return null;
    }
}
