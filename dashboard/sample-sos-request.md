# Firestore console sample

In the `sos_requests` collection, create a document with ID `SOS-DEMO-001` and these fields:

```text
requestId: "SOS-DEMO-001"                 (string)
patientId: "TEST-ONLY"                    (string)
patientName: "TEST PATIENT - NOT REAL"    (string)
bloodGroup: "O+"                           (string)
allergies: []                              (array)
conditions: []                             (array)
emergencyContact: { note: "TEST DATA ONLY" } (map)
latitude: 19.076                           (number)
longitude: 72.8777                         (number)
message: "Cardiac emergency - TEST ONLY"   (string)
status: "pending"                          (string)
createdAt: current time                    (timestamp)
acknowledgedAt: null                       (null)
acknowledgedBy: null                       (null)
```

Use only this dummy record for dashboard testing. The dashboard displays `message` as the emergency type and uses safe defaults for optional location-age and hop-count fields that this sample does not include.
