
import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { CurrentPageReference } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { decodeDefaultFieldValues } from 'lightning/pageReferenceUtils';

export default class CustomHiringForm extends NavigationMixin(LightningElement) {
    pageReference;
    recordId;
    employerId;
    defaultValues = {};

    @wire(CurrentPageReference)
    wiredPageReference(pageReference) {
        if (pageReference) {
            this.pageReference = pageReference;
            this.recordId = pageReference.state?.c__recordId;
            this.employerId = pageReference.state?.c__employerId;

            const encodedValues = pageReference.state?.defaultFieldValues;
            this.defaultValues = encodedValues
                ? decodeDefaultFieldValues(encodedValues)
                : {};

            this.employerId = this.employerId || this.defaultValues.Employer__c;
        }
    }

    get formTitle() {
        return this.recordId ? 'Edit Hiring' : 'New Hiring';
    }

    handleSubmit(event) {
        event.preventDefault();

        const fields = { ...event.detail.fields };

        if (!this.recordId && this.employerId) {
            fields.Employer__c = this.employerId;
        }

        this.template.querySelector('lightning-record-edit-form').submit(fields);
    }

    handleSuccess(event) {
        const savedRecordId = event.detail.id;

        this.dispatchEvent(new ShowToastEvent({
            title: 'Success',
            message: 'Hiring record saved successfully!',
            variant: 'success'
        }));

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: savedRecordId,
                objectApiName: 'Hiring__c',
                actionName: 'view'
            }
        });
    }

    handleError(event) {
        this.dispatchEvent(new ShowToastEvent({
            title: 'Error',
            message: event.detail?.message || 'Please correct the errors and try again.',
            variant: 'error'
        }));
    }

    handleCancel() {
        if (this.recordId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.recordId,
                    objectApiName: 'Hiring__c',
                    actionName: 'view'
                }
            });
        } else {
            this[NavigationMixin.Navigate]({
                type: 'standard__objectPage',
                attributes: {
                    objectApiName: 'Hiring__c',
                    actionName: 'list'
                }
            });
        }
    }
}
