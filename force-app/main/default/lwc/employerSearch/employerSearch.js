
import { LightningElement } from 'lwc';
import searchEmployers from '@salesforce/apex/EmployerSearchController.searchEmployers';

export default class EmployerSearch extends LightningElement {
    employerName = '';
    domain = '';
    industry = '';
    billingCity = '';

    employers = [];
    totalRecords = 0;
    isLoading = false;

    currentPage = 1;
    pageSize = 10;

    sortField = 'Name';
    sortDirection = 'asc';

    cursorHistory = [];

    domainOptions = [
        { label: 'IT', value: 'IT' },
        { label: 'Healthcare', value: 'Healthcare' },
        { label: 'Education', value: 'Education' },
        { label: 'Finance', value: 'Finance' }
    ];

    columns = [
        { label: 'Employer Name', fieldName: 'Name', type: 'text', sortable: true },
        { label: 'Domain', fieldName: 'Domain__c', type: 'text', sortable: true },
        { label: 'Industry', fieldName: 'Industry', type: 'text', sortable: true },
        { label: 'Billing City', fieldName: 'BillingCity', type: 'text', sortable: true }
    ];

    connectedCallback() {
        this.fetchEmployers('FIRST');
    }

    fetchEmployers(navigation = 'FIRST', cursor = null) {
        this.isLoading = true;

        searchEmployers({
            employerName: this.employerName,
            domain: this.domain,
            industry: this.industry,
            billingCity: this.billingCity,
            pageSize: this.pageSize,
            sortField: this.sortField,
            sortDirection: this.sortDirection,
            cursorValue: cursor?.value || null,
            cursorId: cursor?.id || null,
            navigation
        })
            .then(result => {
                this.employers = result.records || [];
                this.totalRecords = result.totalRecords || 0;

                if (navigation === 'FIRST') {
                    this.currentPage = 1;
                    this.cursorHistory = [];
                } else if (navigation === 'NEXT') {
                    this.currentPage++;
                    this.cursorHistory.push(cursor);
                } else if (navigation === 'PREVIOUS') {
                    this.currentPage--;
                    this.cursorHistory.pop();
                } else if (navigation === 'LAST') {
                    this.currentPage = this.totalPages;
                }
            })
            .catch(error => {
                console.error('Employer Search Error:', error);
                this.employers = [];
                this.totalRecords = 0;
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleNameChange(event) {
        this.employerName = event.target.value;
    }

    handleDomainChange(event) {
        this.domain = event.detail.value;
    }

    handleIndustryChange(event) {
        this.industry = event.target.value;
    }

    handleCityChange(event) {
        this.billingCity = event.target.value;
    }

    handleSearch() {
        this.fetchEmployers('FIRST');
    }

    handleReset() {
        this.employerName = '';
        this.domain = '';
        this.industry = '';
        this.billingCity = '';
        this.sortField = 'Name';
        this.sortDirection = 'asc';
        this.fetchEmployers('FIRST');
    }

    handleSort(event) {
        this.sortField = event.detail.fieldName;
        this.sortDirection = event.detail.sortDirection;
        this.fetchEmployers('FIRST');
    }

    get totalPages() {
        return Math.ceil(this.totalRecords / this.pageSize);
    }

    get hasEmployers() {
        return this.employers.length > 0;
    }

    get recordInformation() {
        if (!this.totalRecords) return 'Total Records: 0';

        const start = (this.currentPage - 1) * this.pageSize + 1;
        const end = Math.min(this.currentPage * this.pageSize, this.totalRecords);

        return `Showing ${start}-${end} of ${this.totalRecords}`;
    }

    get pageInformation() {
        return `Page ${this.currentPage} of ${this.totalPages || 1}`;
    }

    get isFirstPage() {
        return this.currentPage <= 1 || this.isLoading;
    }

    get isLastPage() {
        return this.currentPage >= this.totalPages || this.isLoading || !this.totalRecords;
    }

    get firstCursor() {
        if (!this.employers.length) return null;
        const record = this.employers[0];
        return { value: record[this.sortField], id: record.Id };
    }

    get lastCursor() {
        if (!this.employers.length) return null;
        const record = this.employers[this.employers.length - 1];
        return { value: record[this.sortField], id: record.Id };
    }

    handleFirst() {
        if (this.currentPage > 1) this.fetchEmployers('FIRST');
    }

    handlePrevious() {
        if (this.currentPage > 1) {
            const cursor = this.firstCursor;
            this.fetchEmployers('PREVIOUS', cursor);
        }
    }

    handleNext() {
        if (this.currentPage < this.totalPages) {
            const cursor = this.lastCursor;
            this.fetchEmployers('NEXT', cursor);
        }
    }

    handleLast() {
        if (this.currentPage < this.totalPages) {
            this.fetchEmployers('LAST');
        }
    }
}
