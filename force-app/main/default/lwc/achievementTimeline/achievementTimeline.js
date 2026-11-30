
import { LightningElement, api, wire } from 'lwc';
import getTimeline from '@salesforce/apex/AchievementTimelineController.getTimeline';
import { refreshApex } from '@salesforce/apex';

export default class AchievementTimeline extends LightningElement {
    @api recordId;
    @api title = 'Achievement Timeline';
    @api tabName;

    @api timelineObjectApiName;
    @api parentLookupField;
    @api recordTypeDeveloperName;
    @api dateField;
    @api sortOrder = 'DESC';

    @api headerFieldSet;
    @api scoreFieldSet;
    @api detailFieldSet;
    @api selfReviewFieldSet;

    @api employerGivenByFieldSet;
    @api employerRatingFieldSet;
    @api employerCommentsFieldSet;

    timelineData = [];
    activeSections = [];
    wiredTimelineResult;
    error;
    isLoading = true;

    get timelineTitle() {
        return this.title || 'Achievement Timeline';
    }

    get normalizedTabName() {
        return (this.tabName || '').replace(/\s+/g, '').toLowerCase();
    }

    get isEmployerFeedback() {
        return this.normalizedTabName === 'employerfeedback';
    }

    get isSelfReview() {
        return this.normalizedTabName === 'selfreview';
    }

    get isAchievement() {
        return !this.isEmployerFeedback && !this.isSelfReview;
    }

    get hasTimelineData() {
        return this.timelineData.length > 0;
    }

    get errorMessage() {
        return this.error || '';
    }

    get fieldSetNames() {
        if (this.isEmployerFeedback) {
            return [
                this.employerGivenByFieldSet,
                this.employerRatingFieldSet,
                this.employerCommentsFieldSet
            ];
        }

        if (this.isSelfReview) {
            return [this.selfReviewFieldSet, '', ''];
        }

        return [this.headerFieldSet, this.scoreFieldSet, this.detailFieldSet];
    }

    @wire(getTimeline, {
        recordId: '$recordId',
        tabName: '$tabName',
        timelineObjectApiName: '$timelineObjectApiName',
        parentLookupField: '$parentLookupField',
        recordTypeDeveloperName: '$recordTypeDeveloperName',
        dateField: '$dateField',
        fieldSetNames: '$fieldSetNames',
        sortOrder: '$sortOrder'
    })
    wiredTimeline(result) {
        this.wiredTimelineResult = result;

        if (result.data) {
            this.error = undefined;
            this.formatTimelineData(result.data);
        } else if (result.error) {
            this.timelineData = [];
            this.activeSections = [];
            this.error = this.getErrorMessage(result.error);
        }

        this.isLoading = false;
    }

    formatTimelineData(data) {
        const yearGroups = data?.yearGroups || [];

        this.timelineData = yearGroups.map((yearGroup, index) => {
            const items = yearGroup.items || [];
            const year = yearGroup.year ?? yearGroup.sectionName ?? '';

            return {
                ...yearGroup,
                year: year,
                displayYear: String(year),
                sectionName: yearGroup.sectionName || String(year || index),
                count: yearGroup.count ?? items.length,
                items: items.map(item => ({
                    ...item,
                    fieldGroups: (item.fieldGroups || []).map(group => {
                        const groupKey = (group.key || '').toLowerCase();

                        return {
                            ...group,
                            key: group.key || group.label,
                            isHeader: groupKey === 'header',
                            isScore: groupKey === 'score',
                            isDetail: groupKey === 'detail' || groupKey === 'details',
                            isGivenBy: groupKey === 'givenby',
                            isRatings: groupKey === 'ratings',
                            isComments: groupKey === 'comments',
                            isSelfReview: groupKey === 'selfreview'
                        };
                    })
                }))
            };
        });

        this.activeSections = this.timelineData.length
            ? [this.timelineData[0].sectionName]
            : [];
    }

    async handleRefresh() {
        if (!this.wiredTimelineResult) return;

        this.isLoading = true;

        try {
            await refreshApex(this.wiredTimelineResult);
        } catch (error) {
            this.error = this.getErrorMessage(error);
        } finally {
            this.isLoading = false;
        }
    }

    getErrorMessage(error) {
        if (Array.isArray(error?.body)) {
            return error.body.map(item => item.message).join(', ');
        }

        return error?.body?.message || error?.message || 'An unexpected error occurred.';
    }
}
