public with sharing class CreateOncoServiceAppointment {

    public class AppointmentRequest {

        @InvocableVariable(
            label='Account Id'
            description='The Id of the Account (Patient) to create the appointment for'
            required=true
        )
        public String accountId;

        @InvocableVariable(
            label='Service Territory Id'
            description='The Id of the Service Territory'
            required=true
        )
        public String serviceTerritoryId;

        @InvocableVariable(
            label='Service Resource Id'
            description='The Id of the selected Doctor (Service Resource)'
            required=true
        )
        public String serviceResourceId;

        @InvocableVariable(
            label='Work Type Id'
            description='The Id of the Work Type for the appointment'
            required=false
        )
        public String workTypeId;

        @InvocableVariable(
            label='Work Type Group Id'
            description='The Id of the Work Type Group'
            required=false
        )
        public String workTypeGroupId;

        @InvocableVariable(
            label='Appointment Date'
            description='The date selected by the user. Format: yyyy-MM-dd'
            required=true
        )
        public Date appointmentDate; // e.g. '2026-05-01'

        @InvocableVariable(
            label='Time Slot'
            description='The time slot selected by the user. Format: HH:mm - HH:mm (e.g. 10:00 - 10:30)'
            required=true
        )
        public String timeSlot; // e.g. '10:00 – 10:30'

        @InvocableVariable(
            label='Service'
            description='Service of the appointment'
            required=false
        )
        public String service;
    }

    public class AppointmentResult {

        @InvocableVariable(
            label='Success'
            description='True if appointment was created successfully'
        )
        public Boolean success;

        @InvocableVariable(
            label='Service Appointment Id'
            description='The Id of the created Service Appointment'
        )
        public String serviceAppointmentId;
        
        @InvocableVariable(
            label='Service Appointment Number'
            description='The Number of the created Service Appointment'
        )
        public String serviceAppointmentNumber;

        @InvocableVariable(
            label='Message'
            description='Success or error message to show the user'
        )
        public String message;
    }

    @InvocableMethod(
        label='Create Onco Service Appointment'
        description='Creates a Service Appointment for the selected doctor, date and time slot. Call this after the user confirms their selected time slot.'
        category='Appointment Scheduling'
    )
    public static List<AppointmentResult> createAppointment(List<AppointmentRequest> requests) {
        List<AppointmentResult> results = new List<AppointmentResult>();

        for (AppointmentRequest req : requests) {
            AppointmentResult res = new AppointmentResult();
            try {
                System.debug('*AccountId* '         + req.accountId);
                System.debug('*ServiceTerritoryId* ' + req.serviceTerritoryId);
                System.debug('*ServiceResourceId* '  + req.serviceResourceId);
                System.debug('*AppointmentDate* '    + req.appointmentDate);
                System.debug('*TimeSlot* '           + req.timeSlot);

                String normalizedSlot = req.timeSlot.replace('–', '-').replace('—', '-');
                List<String> times    = normalizedSlot.split('-');
                String startTimeStr   = times[0].trim(); // '10:00'
                String endTimeStr     = times[1].trim(); // '10:30'

                List<String> startParts = startTimeStr.split(':');
                List<String> endParts   = endTimeStr.split(':');

                Integer startHour   = Integer.valueOf(startParts[0]);
                Integer startMinute = Integer.valueOf(startParts[1]);
                Integer endHour     = Integer.valueOf(endParts[0]);
                Integer endMinute   = Integer.valueOf(endParts[1]);

                Date apptDate = req.appointmentDate; // '2026-05-01'

                DateTime startDT = DateTime.newInstance(apptDate, Time.newInstance(startHour, startMinute, 0, 0));
                DateTime endDT   = DateTime.newInstance(apptDate, Time.newInstance(endHour, endMinute, 0, 0));

                System.debug('*StartDT* ' + startDT);
                System.debug('*EndDT* '   + endDT);
                
                ServiceTerritory st = [SELECT Id, Name, Street, City, State, PostalCode, Country FROM ServiceTerritory WHERE Id =: req.serviceTerritoryId LIMIT 1];

                ServiceAppointment sa  = new ServiceAppointment();
                sa.ParentRecordId = req.accountId;
                sa.ServiceTerritoryId = req.serviceTerritoryId;
                sa.SchedStartTime = startDT;
                sa.SchedEndTime = endDT;
                sa.ArrivalWindowEndTime = endDT;
                sa.ArrivalWindowStartTime = startDT;
                sa.EarliestStartTime = startDT;
                sa.DueDate = endDT;
                sa.Status = 'Scheduled';
                sa.Street = st.Street;
                sa.City = st.City;
                sa.State = st.State;
                sa.PostalCode = st.PostalCode;
                sa.Country = st.Country;
                sa.AdditionalInformation = req.service;

                if (String.isNotBlank(req.workTypeId)) {
                    sa.WorkTypeId = req.workTypeId;
                }

                insert sa;
                System.debug('*ServiceAppointmentId* ' + sa.Id);

                if (String.isNotBlank(req.serviceResourceId)) {
                    AssignedResource ar      = new AssignedResource();
                    ar.ServiceAppointmentId  = sa.Id;
                    ar.ServiceResourceId     = req.serviceResourceId;
                    ar.IsRequiredResource    = true;
                    insert ar;
                    System.debug('*AssignedResourceId* ' + ar.Id);
                }
                
                ServiceAppointment saNumber = [SELECT AppointmentNumber FROM ServiceAppointment WHERE Id = :sa.Id LIMIT 1];

                res.success              = true;
                res.serviceAppointmentId = sa.Id;
                res.serviceAppointmentNumber = saNumber.AppointmentNumber;
                res.message              = 'Your appointment has been successfully scheduled on '
                                         + req.appointmentDate + ' from ' + startTimeStr 
                                         + ' to ' + endTimeStr + '.';

            } catch (Exception e) {
                System.debug('*Exception* '  + e.getMessage());
                System.debug('*StackTrace* ' + e.getStackTraceString());
                res.success = false;
                res.message = 'Failed to create appointment: ' + e.getMessage();
            }

            results.add(res);
        }

        return results;
    }
}