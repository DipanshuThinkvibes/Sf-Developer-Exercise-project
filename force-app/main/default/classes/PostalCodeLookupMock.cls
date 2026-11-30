@IsTest
global class PostalCodeLookupMock implements HttpCalloutMock {
    global Integer statusCode;
    global Boolean simulateTimeout;

    global PostalCodeLookupMock(Integer statusCode, Boolean simulateTimeout) {
        this.statusCode = statusCode;
        this.simulateTimeout = simulateTimeout;
    }

    global HttpResponse respond(HttpRequest request) {
        if (simulateTimeout)
         throw new CalloutException('Read timed out');

        HttpResponse response = new HttpResponse();
        response.setStatusCode(statusCode);
        response.setHeader('Content-Type', 'application/json');
        response.setBody(statusCode == 200 ? '[{"Status":"Success","PostOffice":[{"District":"Jaipur","State":"Rajasthan"}]}]' : '{"message":"Server error"}');
        return response;
    }
}