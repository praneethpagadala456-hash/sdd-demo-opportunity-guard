trigger OpportunityStageGuard on Opportunity (before update) {
    OpportunityTriggerHandler.beforeUpdate(Trigger.newMap, Trigger.oldMap);
}
