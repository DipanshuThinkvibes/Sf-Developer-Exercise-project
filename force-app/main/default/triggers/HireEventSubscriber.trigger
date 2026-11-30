trigger HireEventSubscriber on Hire_Event__e (after insert) {
    HireEventSubscriberHandler.saveHires(Trigger.new);
}