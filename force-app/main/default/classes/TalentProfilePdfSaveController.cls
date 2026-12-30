
public with sharing class TalentProfilePdfSaveController {
    public Id reviewId { get; set; }
    public Boolean saveSucceeded { get; private set; }
    public String savedFileName { get; private set; }
    public String saveErrorMessage { get; private set; }

    public TalentProfilePdfSaveController() {
        reviewId = ApexPages.currentPage().getParameters().get('id');
        saveSucceeded = false;
        saveErrorMessage = '';
    }

    public PageReference savePdf() {
        if (reviewId == null) {
            ApexPages.addMessage(new ApexPages.Message(
                ApexPages.Severity.ERROR,
                'Talent Review record Id is missing.'
            ));
            saveErrorMessage = 'Talent Review record Id is missing.';
            return null;
        }

        try {
            savedFileName = savePdfFile(reviewId);
            saveSucceeded = true;
        } catch (Exception error) {
            saveErrorMessage = 'The PDF could not be saved: ' + error.getMessage();
            ApexPages.addMessage(new ApexPages.Message(
                ApexPages.Severity.ERROR,
                saveErrorMessage
            ));
            return null;
        }

        ApexPages.addMessage(new ApexPages.Message(
            ApexPages.Severity.CONFIRM,
            'Consultant Profile PDF saved successfully.'
        ));

        return null;
    }

    @AuraEnabled
    public static String savePdfFile(Id talentReviewId) {
        if (talentReviewId == null) {
            throw new AuraHandledException('Talent Review record Id is missing.');
        }

        Talent_Review__c review = [
            SELECT Id, Name, Consultant__r.Name,
                   Consultant__r.First_Name__c, Consultant__r.Last_Name__c
            FROM Talent_Review__c
            WHERE Id = :talentReviewId
            LIMIT 1
        ];

        String consultantName = 'Consultant';
        if (review.Consultant__r != null) {
            List<String> nameParts = new List<String>();
            if (String.isNotBlank(review.Consultant__r.First_Name__c)) {
                nameParts.add(review.Consultant__r.First_Name__c.trim());
            }
            if (String.isNotBlank(review.Consultant__r.Last_Name__c)) {
                nameParts.add(review.Consultant__r.Last_Name__c.trim());
            }
            consultantName = nameParts.isEmpty()
                ? review.Consultant__r.Name
                : String.join(nameParts, ' ');
        }

        String fileName = review.Name + ' - ' + consultantName;

        PageReference pdfPage = Page.TalentProfilePdf;
        pdfPage.getParameters().put('id', String.valueOf(talentReviewId));

        Blob pdfBlob = pdfPage.getContentAsPDF();

        ContentVersion file = new ContentVersion();
        file.Title = fileName;
        file.PathOnClient = fileName + '.pdf';
        file.VersionData = pdfBlob;
        file.FirstPublishLocationId = talentReviewId;
        insert file;
        return file.PathOnClient;
    }
}
