public class RescheduleOncoServiceAppointment {
    public class AppointmentRequest {

        @InvocableVariable(
            label='Service Appointment Id'
            description='The Id of the Service Appointment'
            required=true
        )
        public String serviceAppointmentId;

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

    }
    
    public class AppointmentResult {

        @InvocableVariable(
            label='Success'
            description='True if appointment was rescheduled successfully'
        )
        public Boolean success;

        @InvocableVariable(
            label='Message'
            description='Success or error message to show the user'
        )
        public String message;
    }
    
    @InvocableMethod(
        label='Reschedule Onco Service Appointment'
        description='Reschedule a Service Appointment for the selected date and time slot. Call this after the user confirms their selected time slot.'
        category='Appointment Rescheduling'
    )
    public static List<AppointmentResult> createAppointment(List<AppointmentRequest> requests) {
        List<AppointmentResult> results = new List<AppointmentResult>();
        
        for (AppointmentRequest req : requests) {
            AppointmentResult res = new AppointmentResult();
            try {
                System.debug('*ServiceAppointmentId* '  + req.serviceAppointmentId);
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
                
                ServiceAppointment sa = [SELECT Id, SchedStartTime, SchedEndTime, ArrivalWindowEndTime, ArrivalWindowStartTime, EarliestStartTime, DueDate FROM ServiceAppointment WHERE Id =: req.serviceAppointmentId LIMIT 1];
                sa.SchedStartTime = startDT;
                sa.SchedEndTime = endDT;
                sa.ArrivalWindowEndTime = endDT;
                sa.ArrivalWindowStartTime = startDT;
                sa.EarliestStartTime = startDT;
                sa.DueDate = endDT;
                update sa;
                
                res.success              = true;
                res.message              = 'Your appointment has been successfully rescheduled on '
                                         + req.appointmentDate + ' from ' + startTimeStr 
                                         + ' to ' + endTimeStr + '.';
                
            }catch (Exception e) {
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