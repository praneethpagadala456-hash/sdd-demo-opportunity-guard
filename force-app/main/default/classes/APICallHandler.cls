public class APICallHandler {
    @future(callout=true)
    public static void fetchPostalCodeByCity(Set<Id> sIds) {
        List<Account> accup = new List<Account>();

        // Query all accounts in bulk
        List<Account> listacc = [SELECT Id, BillingCity, BillingPostalCode FROM Account WHERE Id IN :sIds];

        // Get Metadata once
        ApiCallout__mdt callout = [
            SELECT PostalCodeEndPoint__c 
            FROM ApiCallout__mdt 
            WHERE DeveloperName = 'IndianPostalApi' 
            LIMIT 1
        ];

        if (callout == null || String.isBlank(callout.PostalCodeEndPoint__c)) {
            System.debug('API endpoint not configured');
            return;
        }

        for (Account acc : listacc) {
            if (String.isBlank(acc.BillingCity)) continue;

            try {
                Http h = new Http();
                HttpRequest req = new HttpRequest();
                String postalEndpoint = callout.PostalCodeEndPoint__c + acc.BillingCity;
                req.setEndpoint(postalEndpoint);
                req.setMethod('GET');

                HttpResponse res = h.send(req);
                System.debug(res.getBody());

                if (res.getStatusCode() == 200) {
                    List<Object> responseList = (List<Object>) JSON.deserializeUntyped(res.getBody());

                    if (!responseList.isEmpty()) {
                        Map<String, Object> result = (Map<String, Object>) responseList[0];
                        List<Object> postOffices = (List<Object>) result.get('PostOffice');

                        if (postOffices != null && !postOffices.isEmpty()) {
                            Map<String, Object> firstPostOffice = (Map<String, Object>) postOffices[0];
                            String pincode = (String) firstPostOffice.get('Pincode');

                            if (String.isBlank(acc.BillingPostalCode) || acc.BillingPostalCode != pincode) {
                                acc.BillingPostalCode = pincode;
                                accup.add(acc);
                            }
                        }
                    }
                }
            } catch (Exception e) {
                System.debug('Error during callout: ' + e.getMessage());
            }
        }

        if (!accup.isEmpty()) {
            update accup;
        }
    }
}
/*public class APICallHandler {
    @future(callout=true)
    public static void fetchPostalCodeByCity(Set<Id> sIds) {
        List<Account> accup = new List<Account>();

        // Query all accounts in bulk
        List<Account> listacc = [SELECT Id, BillingCity FROM Account WHERE Id IN :sIds];

        // Get Metadata once
        ApiCallout__mdt callout = [
            SELECT PostalCodeEndPoint__c 
            FROM ApiCallout__mdt 
            WHERE DeveloperName = 'IndianPostalApi' 
            LIMIT 1
        ];

        if (callout == null || String.isBlank(callout.PostalCodeEndPoint__c)) {
            System.debug('API endpoint not configured');
            return;
        }

        for (Account acc : listacc) {
            if (String.isBlank(acc.BillingCity)) continue;

            try {
                Http h = new Http();
                HttpRequest req = new HttpRequest();
                String postalEndpoint = callout.PostalCodeEndPoint__c + acc.BillingCity;
                req.setEndpoint(postalEndpoint);
                req.setMethod('GET');

                HttpResponse res = h.send(req);
                System.debug(res.getBody());

                if (res.getStatusCode() == 200) {
                    List<Object> responseList = (List<Object>) JSON.deserializeUntyped(res.getBody());

                    if (!responseList.isEmpty()) {
                        Map<String, Object> result = (Map<String, Object>) responseList[0];
                        List<Object> postOffices = (List<Object>) result.get('PostOffice');

                        if (postOffices != null && !postOffices.isEmpty()) {
                            Map<String, Object> firstPostOffice = (Map<String, Object>) postOffices[0];
                            String pincode = (String) firstPostOffice.get('Pincode');
                            System.debug('Pincode: ' + pincode);
                            acc.BillingPostalCode = pincode;
                            accup.add(acc);
                        }
                    }
                }
            } catch (Exception e) {
                System.debug('Error during callout: ' + e.getMessage());
            }
        }

        if (!accup.isEmpty()) {
            update accup;
        }
    }
}*/