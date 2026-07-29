/**
 * Handler for OpportunityStageGuard trigger.
 * Implements FR-001 (spec 001-opportunity-stage-guard): reject backward
 * StageName moves unless the running user holds Bypass_Stage_Guard.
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

            if (newStage.SortOrder < oldStage.SortOrder) {
                newOpp.StageName.addError(
                    'Cannot move Opportunity stage backward from "' + oldOpp.StageName +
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
