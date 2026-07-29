/**
 * Handler for OpportunityStageGuard trigger.
 * Implements FR-001/FR-001a (spec 001-opportunity-stage-guard): reject backward
 * StageName moves, and Closed Won <-> Closed Lost flips, unless the running
 * user holds Bypass_Stage_Guard.
 *
 * FR-001a is checked via IsClosed independently of SortOrder -- this org's
 * OpportunityStage data has Closed Lost at SortOrder 10, higher than Closed
 * Won's 9, so a SortOrder-only comparison misses the Closed Won -> Closed
 * Lost direction. Caught by testClosedWonToClosedLost_Rejected against the
 * real org; see CLAUDE.md for the durable rule this produced.
 */
public with sharing class OpportunityTriggerHandler {

    private static Map<String, OpportunityStage> stageByName;

    public static void beforeUpdate(Map<Id, Opportunity> newMap, Map<Id, Opportunity> oldMap) {
        loadStageMetadata();

        if (FeatureManagement.checkPermission('Bypass_Stage_Guard')) {
            return;
        }

        for (Opportunity newOpp : newMap.values()) {
            Opportunity oldOpp = oldMap.get(newOpp.Id);

            if (newOpp.StageName == oldOpp.StageName) {
                continue;
            }

            OpportunityStage newStage = stageByName.get(newOpp.StageName);
            OpportunityStage oldStage = stageByName.get(oldOpp.StageName);

            Boolean isBackwardBySortOrder = newStage.SortOrder < oldStage.SortOrder;
            Boolean isClosedToClosedFlip = oldStage.IsClosed && newStage.IsClosed;

            if (isBackwardBySortOrder || isClosedToClosedFlip) {
                newOpp.StageName.addError(
                    'Cannot move Opportunity stage from "' + oldOpp.StageName +
                    '" to "' + newOpp.StageName + '" without the Bypass Stage Guard permission.'
                );
            }
        }
    }

    private static void loadStageMetadata() {
        if (stageByName != null) {
            return;
        }
        stageByName = new Map<String, OpportunityStage>();
        for (OpportunityStage stage : [
            SELECT MasterLabel, SortOrder, IsClosed, IsWon
            FROM OpportunityStage
        ]) {
            stageByName.put(stage.MasterLabel, stage);
        }
    }
}
