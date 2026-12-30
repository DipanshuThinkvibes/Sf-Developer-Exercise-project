
public with sharing class TalentProfilePdfController {
    public Talent_Review__c review { get; private set; }
    public Consultant__c consultant { get; private set; }
    public String consultantDisplayName { get; private set; }
    public String placementDetails { get; private set; }
    public String reviewYear { get; private set; }
    public String generatedDate { get; private set; }
    public String pdfFileName { get; private set; }
    public String pdfContentType { get; private set; }

    public Integer yearsExperience { get; private set; }
    public Integer certificationCount { get; private set; }
    public Integer placementCount { get; private set; }
    public Decimal averageRating { get; private set; }

    public List<YearlyRating> yearlyRatings { get; private set; }
    public List<AchievementRow> achievements { get; private set; }

    public TalentProfilePdfController() {
        yearsExperience = 0;
        certificationCount = 0;
        placementCount = 0;
        averageRating = 0;
        placementDetails = '';
        consultantDisplayName = 'Consultant';
        reviewYear = '';
        generatedDate = Date.today().format();
        pdfFileName = 'TalentBridge Consultant Profile.pdf';
        pdfContentType = 'application/pdf#' + pdfFileName;
        yearlyRatings = new List<YearlyRating>();
        achievements = new List<AchievementRow>();

        Id reviewId = ApexPages.currentPage().getParameters().get('id');
        if (reviewId == null) return;

        review = [
            SELECT Id, Name, Consultant__c, Employer__c, Review_Year__c
            FROM Talent_Review__c
            WHERE Id = :reviewId
            LIMIT 1
        ];

        reviewYear = review.Review_Year__c == null
            ? String.valueOf(Date.today().year())
            : String.valueOf(review.Review_Year__c);

        if (review.Consultant__c == null) return;

        consultant = [
            SELECT Id,Name, First_Name__c, Last_Name__c,
                   Years_of_Experience__c, Certifications__c, Placements__c
            FROM Consultant__c
            WHERE Id = :review.Consultant__c
            LIMIT 1
        ];

        consultantDisplayName = buildConsultantName(
            consultant.First_Name__c,
            consultant.Last_Name__c,
            consultant.Name
        );
        pdfFileName = review.Name + ' - ' + consultantDisplayName + '.pdf';
        pdfContentType = 'application/pdf#' + pdfFileName;

        yearsExperience = consultant.Years_of_Experience__c == null
            ? 0 : consultant.Years_of_Experience__c.intValue();

        certificationCount = consultant.Certifications__c == null
            ? 0 : consultant.Certifications__c.intValue();

        placementCount = consultant.Placements__c == null
            ? 0 : consultant.Placements__c.intValue();

        loadPlacementDetails();
        loadRatings();
        loadAchievements();
    }

    private String buildConsultantName(String firstName, String lastName, String fallbackName) {
        List<String> nameParts = new List<String>();
        if (String.isNotBlank(firstName)) nameParts.add(firstName.trim());
        if (String.isNotBlank(lastName)) nameParts.add(lastName.trim());
        return nameParts.isEmpty() ? fallbackName : String.join(nameParts, ' ');
    }

    private void loadPlacementDetails() {
        if (review.Employer__c == null) return;

        Account employer = [
            SELECT Name, BillingCity, BillingState, BillingCountry
            FROM Account
            WHERE Id = :review.Employer__c
            LIMIT 1
        ];

        List<String> locationParts = new List<String>();
        if (employer.BillingCity != null) locationParts.add(employer.BillingCity);
        if (employer.BillingState != null) locationParts.add(employer.BillingState);
        if (employer.BillingCountry != null) locationParts.add(employer.BillingCountry);

        placementDetails = 'Placed at ' + employer.Name;
        if (!locationParts.isEmpty()) placementDetails += ' · ' + String.join(locationParts, ', ');
    }

    private void loadRatings() {
        Map<Integer, RatingAccumulator> ratingsByYear = new Map<Integer, RatingAccumulator>();
        Decimal overallSum = 0;
        Integer overallCount = 0;

        for (Review_Feedback__c feedback : [
            SELECT Feedback_Date__c, Technical_Skill_Rating__c,
                   Communication_Rating__c, Teamwork_Rating__c,
                   Client_Impact_Rating__c, Overall_Rating__c
            FROM Review_Feedback__c
            WHERE Consultant__c = :consultant.Id
            ORDER BY Feedback_Date__c DESC
        ]) {
            if (feedback.Feedback_Date__c == null) continue;

            Integer yearValue = feedback.Feedback_Date__c.year();
            if (!ratingsByYear.containsKey(yearValue)) {
                ratingsByYear.put(yearValue, new RatingAccumulator());
            }

            RatingAccumulator accumulator = ratingsByYear.get(yearValue);

            if (feedback.Technical_Skill_Rating__c != null) {
                accumulator.technicalSum += feedback.Technical_Skill_Rating__c;
                accumulator.technicalCount++;
            }

            if (feedback.Communication_Rating__c != null) {
                accumulator.communicationSum += feedback.Communication_Rating__c;
                accumulator.communicationCount++;
            }

            if (feedback.Teamwork_Rating__c != null) {
                accumulator.teamworkSum += feedback.Teamwork_Rating__c;
                accumulator.teamworkCount++;
            }

            if (feedback.Client_Impact_Rating__c != null) {
                accumulator.clientImpactSum += feedback.Client_Impact_Rating__c;
                accumulator.clientImpactCount++;
            }

            if (feedback.Overall_Rating__c != null) {
                accumulator.overallSum += feedback.Overall_Rating__c;
                accumulator.overallCount++;
                overallSum += feedback.Overall_Rating__c;
                overallCount++;
            }
        }

        if (overallCount > 0) averageRating = (overallSum / overallCount).setScale(2);

        List<Integer> years = new List<Integer>(ratingsByYear.keySet());
        years.sort();

        for (Integer i = years.size() - 1; i >= 0; i--) {
            Integer yearValue = years[i];
            RatingAccumulator accumulator = ratingsByYear.get(yearValue);
            YearlyRating row = new YearlyRating();
            row.year = yearValue;
            row.technical = average(accumulator.technicalSum, accumulator.technicalCount);
            row.communication = average(accumulator.communicationSum, accumulator.communicationCount);
            row.teamwork = average(accumulator.teamworkSum, accumulator.teamworkCount);
            row.clientImpact = average(accumulator.clientImpactSum, accumulator.clientImpactCount);
            row.overall = average(accumulator.overallSum, accumulator.overallCount);
            yearlyRatings.add(row);
        }
    }

    private Decimal average(Decimal total, Integer countValue) {
        return countValue == 0 ? null : (total / countValue).setScale(2);
    }

    private void loadAchievements() {
        for (Achievement__c achievement : [
            SELECT Name, Date__c, Details__c
            FROM Achievement__c
            WHERE Consultant__c = :consultant.Id
            ORDER BY Date__c DESC
        ]) {
            AchievementRow row = new AchievementRow();
            row.name = achievement.Name;
            row.year = achievement.Date__c == null ? null : achievement.Date__c.year();
            row.description = achievement.Details__c;
            achievements.add(row);
        }
    }

    private class RatingAccumulator {
        Decimal technicalSum = 0;
        Integer technicalCount = 0;
        Decimal communicationSum = 0;
        Integer communicationCount = 0;
        Decimal teamworkSum = 0;
        Integer teamworkCount = 0;
        Decimal clientImpactSum = 0;
        Integer clientImpactCount = 0;
        Decimal overallSum = 0;
        Integer overallCount = 0;
    }

    public class YearlyRating {
        public Integer year { get; set; }
        public Decimal technical { get; set; }
        public Decimal communication { get; set; }
        public Decimal teamwork { get; set; }
        public Decimal clientImpact { get; set; }
        public Decimal overall { get; set; }
    }

    public class AchievementRow {
        public Integer year { get; set; }
        public String name { get; set; }
        public String description { get; set; }
    }
}
