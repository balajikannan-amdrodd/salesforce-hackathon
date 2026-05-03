public with sharing class OncoAvailableSlots {

    public class SlotRequest {
        @InvocableVariable(
            label='Service Resource Id'
            description='The Id of the Service Resource to check availability for'
            required=true
        )
        public String serviceResourceId;

        @InvocableVariable(
            label='Work Type Group Id'
            description='The Id of the Work Type Group for the appointment'
            required=true
        )
        public String workTypeGroupId;

        @InvocableVariable(
            label='Service Territory Id'
            description='The Id of the Service Territory'
            required=true
        )
        public String serviceTerritoryId;


        @InvocableVariable(
            label='Appointment Date'
            description='The date to check available slots for (e.g. 2025-06-10)'
            required=true
        )
        public Date appointmentDate;
    }

    public class SlotResult {
        @InvocableVariable(
            label='Available Slots'
            description='Formatted list of available appointment slots for the given date and resource'
        )
        public List<String> availableSlots;

        @InvocableVariable(
            label='Slot Count'
            description='Number of available slots found'
        )
        public Integer slotCount;
        
        @InvocableVariable(
            label='Appointment Date'
            description='The date to Store in variable (e.g. 2025-06-10)'
            required=true
        )
        public Date appointmentDate;
    }

    @InvocableMethod(
        label='Get Onco Appointment Slots'
        description='Retrieve all available slots'
        category='Appointment Scheduling'
    )
    public static List<SlotResult> getSlots(List<SlotRequest> requests) {
        List<SlotResult> results = new List<SlotResult>();
        AppointmentSchedulingPolicy spId = [SELECT Id, MasterLabel, IsOrgDefault FROM AppointmentSchedulingPolicy WHERE IsOrgDefault =: true];
        
        for (SlotRequest req : requests) {
            SlotResult res = new SlotResult();
            System.debug('*ServiceResourceId*  '+req.serviceResourceId);
            System.debug('*ServiceTerritoryId*  '+req.serviceTerritoryId);
            System.debug('*WorkTypeGroupId*  '+req.workTypeGroupId);
            System.debug('*Date*  '+req.appointmentDate);
            try {
                String orgTimezone = UserInfo.getTimeZone().getID();
                System.debug('*Timezone*  '+orgTimezone);
                // Build start and end time covering the full requested date
                DateTime startDT = DateTime.newInstance(req.appointmentDate, Time.newInstance(0, 0, 0, 0));
				DateTime endDT   = DateTime.newInstance(req.appointmentDate, Time.newInstance(23, 59, 59, 0));
                System.debug('*startDT*  '+startDT);
                System.debug('*endDT*  '+endDT);

                String startStr = startDT.format('yyyy-MM-dd\'T\'HH:mm:ssZ');
				String endStr   = endDT.format('yyyy-MM-dd\'T\'HH:mm:ssZ');
                System.debug('*startStr*  '+startStr);
                System.debug('*endStr*  '+endStr);

                lxscheduler.GetAppointmentSlotsInput input =
                    new lxscheduler.GetAppointmentSlotsInputBuilder()
                        .setWorkTypeGroupId(req.workTypeGroupId)
                        .setTerritoryIds(new List<String>{ req.serviceTerritoryId })
                        .setStartTime(startStr)
                        .setEndTime(endStr)
                        .setSchedulingPolicyId(spId.Id)
                    	.setRequiredResourceIds(new List<String>{req.serviceResourceId})
                        .setApiVersion(Double.valueOf('60.0'))
                        .build();

                String response = lxscheduler.SchedulerResources.getAppointmentSlots(input);
                System.debug('*response*  '+response);

                List<TimeSlot> slots = (List<TimeSlot>) JSON.deserialize(response, List<TimeSlot>.class);
                res.slotCount = slots.size();
				System.debug('*SlotCount*  '+slots.size());
                res.appointmentDate = req.appointmentDate;
                List<String> lines = new List<String>();
                if (slots.isEmpty()) {
                   lines.add('No available slots found');
                } else {
                    
                    for (Integer i = 0; i < slots.size(); i++) {
                        String startFormatted = slots[i].startTime.format('HH:mm', orgTimezone);
                        String endFormatted   = slots[i].endTime.format('HH:mm', orgTimezone);
                        lines.add(startFormatted + ' – ' + endFormatted);
                    }
                    System.debug('*Lines*  '+lines);
                    res.availableSlots = lines;
                    System.debug('*AvailableSlots*  '+res.availableSlots);
                }

            } catch (Exception e) {
                System.debug('*Exception*  '+e.getMessage());
            }
			
            System.debug('*Result*  '+res);
            results.add(res);
        }
		System.debug('*Results*  '+results);
        return results;
    }

    public class TimeSlot {
        public DateTime startTime;
        public DateTime endTime;
        public List<String> resources;
        public String territoryId;
    }
}