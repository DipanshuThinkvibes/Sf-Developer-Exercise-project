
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
    countLoaded = false;

    currentPage = 1;
    pageSize = 10;

    sortField = 'Name';
    sortDirection = 'asc';

    pageCache = {};
    cacheOrder = [];
    maxCachedPages = 5;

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

    clearCache() {
        this.pageCache = {};
        this.cacheOrder = [];
        this.countLoaded = false;
    }

    storePage(pageNumber, records) {
        this.pageCache[pageNumber] = records;

        this.cacheOrder = this.cacheOrder.filter(page => page !== pageNumber);
        this.cacheOrder.push(pageNumber);

        if (this.cacheOrder.length > this.maxCachedPages) {
            const oldestPage = this.cacheOrder.shift();
            delete this.pageCache[oldestPage];
        }
    }

    fetchEmployers(navigation = 'FIRST', cursor = null) {
        const targetPage = navigation === 'NEXT' ? this.currentPage + 1
            : navigation === 'PREVIOUS' ? this.currentPage - 1
                : navigation === 'LAST' ? this.totalPages
                    : 1;

        // Use cached page without making an Apex call.
        if (this.pageCache[targetPage]) {
            this.employers = this.pageCache[targetPage];
            this.currentPage = targetPage;

            this.cacheOrder = this.cacheOrder.filter(page => page !== targetPage);
            this.cacheOrder.push(targetPage);
            return;
        }

        this.isLoading = true;

        searchEmployers({
            employerName: this.employerName,
            domain: this.domain,
            industry: this.industry,
            billingCity: this.billingCity,
            pageSize: this.pageSize,
            sortField: this.sortField,
            sortDirection: this.sortDirection,
            cursorValue: cursor ? cursor.value : null,
            cursorId: cursor ? cursor.id : null,
            navigation,
            includeCount: !this.countLoaded
        })
            .then(result => {
                this.employers = result.records || [];
                this.currentPage = targetPage;

                if (result.totalRecords !== null && result.totalRecords !== undefined) {
                    this.totalRecords = result.totalRecords;
                    this.countLoaded = true;
                }

                this.storePage(this.currentPage, this.employers);
            })
            .catch(error => {
                console.error('Employer Search Error:', error);
                this.employers = [];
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
        this.clearCache();
        this.fetchEmployers('FIRST');
    }

    handleReset() {
        this.employerName = '';
        this.domain = '';
        this.industry = '';
        this.billingCity = '';
        this.sortField = 'Name';
        this.sortDirection = 'asc';

        this.totalRecords = 0;
        this.currentPage = 1;
        this.clearCache();
        this.fetchEmployers('FIRST');
    }

    handleSort(event) {
        this.sortField = event.detail.fieldName;
        this.sortDirection = event.detail.sortDirection;

        this.currentPage = 1;
        this.clearCache();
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
        if (this.currentPage > 1) this.fetchEmployers('PREVIOUS', this.firstCursor);
    }

    handleNext() {
        if (this.currentPage < this.totalPages) this.fetchEmployers('NEXT', this.lastCursor);
    }

    handleLast() {
        if (this.currentPage < this.totalPages) this.fetchEmployers('LAST');
    }
}
