/**
 * Coverage matrix per plan.md Test Approach for spec 001-opportunity-stage-guard.
 * No dependency on existing org data — all records created here.
 */
@isTest
private class OpportunityTriggerHandlerTest {

    @testSetup
    static void setup() {
        // Total_Amount__c is a required custom field on Account in this org (confirmed via
        // sf sobject describe -s Account) -- not part of the standard Account schema.
        Account acc = new Account(Name = 'Stage Guard Test Account', Total_Amount__c = 0);
        insert acc;

        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        String uniqueSuffix = String.valueOf(Crypto.getRandomInteger()).right(6);
        User bypassUser = new User(
            FirstName = 'Bypass',
            LastName = 'Tester',
            Alias = 'byptst',
            Email = 'bypass.tester' + uniqueSuffix + '@example.invalid',
            Username = 'bypass.tester' + uniqueSuffix + '@example.invalid.sdddemo',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        // User + PermissionSetAssignment are "setup objects" -- inserting them in the same
        // transaction as the non-setup Account insert above throws MIXED_DML_OPERATION.
        // System.runAs() gives setup-object DML its own DML context, avoiding the conflict.
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert bypassUser;

            PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = 'Stage_Guard_Bypass' LIMIT 1];
            insert new PermissionSetAssignment(AssigneeId = bypassUser.Id, PermissionSetId = ps.Id);
        }
    }

    private static Opportunity newOpp(String name, String stage, Id accountId) {
        return new Opportunity(
            Name = name,
            AccountId = accountId,
            StageName = stage,
            CloseDate = Date.today().addDays(30)
        );
    }

    @isTest
    static void testBackwardMove_OpenToOpen_Rejected() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Opportunity opp = newOpp('Open-to-Open', 'Negotiation/Review', acc.Id);
        insert opp;

        opp.StageName = 'Qualification';
        Test.startTest();
        Database.SaveResult result = Database.update(opp, false);
        Test.stopTest();

        System.assert(!result.isSuccess(), 'Backward open-to-open move should be rejected');
    }

    @isTest
    static void testBackwardMove_ClosedToOpen_Rejected() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Opportunity opp = newOpp('Closed-to-Open', 'Closed Won', acc.Id);
        insert opp;

        opp.StageName = 'Qualification';
        Test.startTest();
        Database.SaveResult result = Database.update(opp, false);
        Test.stopTest();

        System.assert(!result.isSuccess(), 'Backward closed-to-open move should be rejected');
    }

    @isTest
    static void testClosedWonToClosedLost_Rejected() {
        // FR-001a — added during spec gate review (Closed Won SortOrder 9 < Closed Lost SortOrder 10
        // in this org, so a naive SortOrder-only comparison does NOT catch this transition).
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Opportunity opp = newOpp('Won-to-Lost', 'Closed Won', acc.Id);
        insert opp;

        opp.StageName = 'Closed Lost';
        Test.startTest();
        Database.SaveResult result = Database.update(opp, false);
        Test.stopTest();

        System.assert(!result.isSuccess(), 'Closed Won -> Closed Lost flip should be rejected (FR-001a)');
    }

    @isTest
    static void testClosedLostToClosedWon_Rejected() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Opportunity opp = newOpp('Lost-to-Won', 'Closed Lost', acc.Id);
        insert opp;

        opp.StageName = 'Closed Won';
        Test.startTest();
        Database.SaveResult result = Database.update(opp, false);
        Test.stopTest();

        System.assert(!result.isSuccess(), 'Closed Lost -> Closed Won flip should be rejected');
    }

    @isTest
    static void testForwardMove_Allowed() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Opportunity opp = newOpp('Forward Move', 'Qualification', acc.Id);
        insert opp;

        opp.StageName = 'Negotiation/Review';
        Test.startTest();
        Database.SaveResult result = Database.update(opp, false);
        Test.stopTest();

        System.assert(result.isSuccess(), 'Forward move should be allowed');
    }

    @isTest
    static void testSameStage_Allowed() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Opportunity opp = newOpp('Same Stage', 'Negotiation/Review', acc.Id);
        insert opp;

        opp.Amount = 5000;
        Test.startTest();
        Database.SaveResult result = Database.update(opp, false);
        Test.stopTest();

        System.assert(result.isSuccess(), 'Non-stage field update with unchanged StageName should be allowed');
    }

    @isTest
    static void testInsert_NoGuardApplied() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Test.startTest();
        Database.SaveResult result = Database.insert(newOpp('Fresh Insert', 'Closed Won', acc.Id), false);
        Test.stopTest();

        System.assert(result.isSuccess(), 'Insert at any stage should not be guarded');
    }

    @isTest
    static void testBypassPermission_BackwardMoveAllowed() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Opportunity opp = newOpp('Bypass Backward', 'Closed Won', acc.Id);
        insert opp;
        opp.StageName = 'Closed Lost';

        User bypassUser = [SELECT Id FROM User WHERE Alias = 'byptst' LIMIT 1];
        Test.startTest();
        Database.SaveResult result;
        System.runAs(bypassUser) {
            result = Database.update(opp, false);
        }
        Test.stopTest();

        System.assert(result.isSuccess(), 'Bypass permission holder should be allowed to move stage backward, including closed-to-closed flips');
    }

    @isTest
    static void testBulk200_MixedTransitions() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        List<Opportunity> opps = new List<Opportunity>();
        for (Integer i = 0; i < 200; i++) {
            String startStage = (Math.mod(i, 2) == 0) ? 'Negotiation/Review' : 'Qualification';
            opps.add(newOpp('Bulk ' + i, startStage, acc.Id));
        }
        insert opps;

        for (Integer i = 0; i < opps.size(); i++) {
            // Records at Negotiation/Review (even index) move backward -> expect rejection.
            // Records at Qualification (odd index) move forward -> expect success.
            opps[i].StageName = (Math.mod(i, 2) == 0) ? 'Prospecting' : 'Negotiation/Review';
        }

        Integer queriesBefore = Limits.getQueries();
        Test.startTest();
        List<Database.SaveResult> results = Database.update(opps, false);
        Test.stopTest();
        Integer queriesAfterBulk = Limits.getQueries();

        Integer rejected = 0;
        Integer succeeded = 0;
        for (Integer i = 0; i < results.size(); i++) {
            if (results[i].isSuccess()) {
                succeeded++;
            } else {
                rejected++;
            }
        }

        System.assertEquals(100, rejected, 'Exactly the 100 backward-moving records should be rejected');
        System.assertEquals(100, succeeded, 'Exactly the 100 forward-moving records should succeed');
        System.assert(
            (queriesAfterBulk - queriesBefore) <= 1,
            'Bulk 200-record update should issue at most 1 additional query (cached OpportunityStage lookup), not one per record'
        );
    }
}
