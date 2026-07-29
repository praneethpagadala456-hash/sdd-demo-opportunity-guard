public class PostalCodeService {
    // Geonames username - replace with your actual username
    private static final String GEONAMES_USERNAME = 'your_geonames_username';
    
    // Cache to store city to pincode mappings
    private static Map<String, String> cityPincodeCache = new Map<String, String>();
    
    @future(callout=true)
    public static void updateAccountsPostalCode(Set<Id> accountIds) {
        List<Account> accountsToUpdate = new List<Account>();
        
        for (Account acc : [SELECT Id, BillingCity, BillingCountry, BillingPostalCode 
                          FROM Account WHERE Id IN :accountIds]) {
            if (shouldProcessAccount(acc)) {
                String pincode = getPincodeForCity(acc.BillingCity, acc.BillingCountry);
                if (pincode != null) {
                    accountsToUpdate.add(new Account(
                        Id = acc.Id,
                        BillingPostalCode = pincode
                    ));
                }
            }
        }
        
        if (!accountsToUpdate.isEmpty()) {
            update accountsToUpdate;
        }
    }
    
    private static Boolean shouldProcessAccount(Account acc) {
        return String.isNotBlank(acc.BillingCity) && 
               String.isBlank(acc.BillingPostalCode);
    }
    
    public static String getPincodeForCity(String city, String country) {
        if (String.isBlank(city)) return null;
        
        // Check cache first
        String cacheKey = city.toLowerCase() + ':' + (String.isNotBlank(country) ? country.toLowerCase() : 'in');
        if (cityPincodeCache.containsKey(cacheKey)) {
            return cityPincodeCache.get(cacheKey);
        }
        
        HttpRequest req = new HttpRequest();
        String countryCode = getCountryCode(country);
        req.setEndpoint('http://api.geonames.org/postalCodeSearchJSON?placename=' + 
                       EncodingUtil.urlEncode(city, 'UTF-8') + 
                       '&country=' + countryCode + 
                       '&maxRows=1&username=' + GEONAMES_USERNAME);
        req.setMethod('GET');
        req.setTimeout(10000);
        
        try {
            HttpResponse res = new Http().send(req);
            System.debug('Geonames API Response: ' + res.getBody());
            
            if (res.getStatusCode() == 200) {
                Map<String, Object> response = (Map<String, Object>)JSON.deserializeUntyped(res.getBody());
                List<Object> postalCodes = (List<Object>)response.get('postalCodes');
                
                if (postalCodes != null && !postalCodes.isEmpty()) {
                    Map<String, Object> firstCode = (Map<String, Object>)postalCodes[0];
                    String pincode = (String)firstCode.get('postalCode');
                    cityPincodeCache.put(cacheKey, pincode);
                    return pincode;
                }
            }
        } catch (Exception e) {
            System.debug('Geonames API Error: ' + e.getMessage());
        }
        return null;
    }
    
    private static String getCountryCode(String country) {
        if (String.isBlank(country)) return 'IN';
        
        // Simple country code mapping - expand as needed
        Map<String, String> countryCodes = new Map<String, String>{
            'india' => 'IN',
            'united states' => 'US',
            'usa' => 'US',
            'germany' => 'DE',
            'france' => 'FR',
            'uk' => 'GB',
            'united kingdom' => 'GB'
        };
        
        String lowerCountry = country.toLowerCase();
        return countryCodes.containsKey(lowerCountry) ? countryCodes.get(lowerCountry) : 'IN';
    }
}