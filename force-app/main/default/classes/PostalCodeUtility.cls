public class PostalCodeUtility {
    // Helper method to validate postal code format
    public static Boolean isPostalCodeValid(String enteredCode, String correctCode) {
        if(enteredCode == null || correctCode == null) return false;
        
        // Remove spaces and make case insensitive for comparison
        String cleanedEntered = enteredCode.replaceAll('\\s+', '').toLowerCase();
        String cleanedCorrect = correctCode.replaceAll('\\s+', '').toLowerCase();
        
        return cleanedEntered == cleanedCorrect;
    }
}