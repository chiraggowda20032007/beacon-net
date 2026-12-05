# Beacon-NET SOS data contract

This document defines the current handoff between the mesh, gateway, and
Firestore layers. Keep `sosId` unchanged across the mesh and Firestore so
retries update the same SOS request.

## Mesh packet

The JSON sent by `MeshService` follows `SosPacket.toJson()`:

```json
{
  "type": "sos",
  "sosId": "unique-request-id",
  "patient": {
    "name": "Patient name",
    "bloodGroup": "O+",
    "allergies": "None",
    "conditions": "None",
    "contact": "Emergency contact"
  },
  "emergencyType": "other",
  "location": { "lat": 12.9716, "lng": 77.5946, "accuracy": 100.0 },
  "timestamp": 1796479000000,
  "hopCount": 0,
  "maxHops": 5,
  "status": "sent"
}
```

`type` is `sos` or `ack`. Emergency types are `cardiac`, `accident`,
`pregnancy`, and `other`. Mesh status values are `sent`, `relayed`,
`received`, `acknowledged`, and `resolved`. Timestamps are milliseconds since
the Unix epoch.

## Firestore document

Incoming SOS requests are stored in `sos_requests/{sosId}`. The document uses
the existing Firestore schema:

| Firestore field | Mesh source |
| --- | --- |
| `requestId` | `sosId` and document ID |
| `patientId` | Currently a per-request placeholder equal to `sosId` |
| `patientName` | `patient.name` |
| `bloodGroup` | `patient.bloodGroup` |
| `allergies` | `patient.allergies`, split into a list |
| `conditions` | `patient.conditions`, split into a list |
| `emergencyContact` | `{ "contact": patient.contact }` |
| `latitude`, `longitude` | `location.lat`, `location.lng` |
| `message` | `Emergency: {emergencyType}` |
| `status` | Starts as `pending`; Firestore uses `pending`, `acknowledged`, `resolved` |
| `createdAt` | Firestore server timestamp |
| `acknowledgedAt`, `acknowledgedBy` | Null until a responder acknowledges |

The `patientId` placeholder distinguishes requests, not people. Replace it
with a stable patient identifier when the product has one.

## Gateway behavior

- `SosController.onSosReceived` emits each new remote SOS to the gateway.
- `SyncService.enqueue` persists the complete packet in SharedPreferences
  before upload. Failed uploads remain queued and are retried at startup or
  when connectivity changes.
- `FirebaseService.uploadSos` writes to the document whose ID is `sosId`.
- `FirebaseService.watchStatus(sosId)` streams the corresponding Firestore
  request. An `acknowledged` or `resolved` update becomes an ACK packet with
  the same `sosId`, broadcast through `SosController.acknowledge`.

## Current demo constraints

The sample SOS button uses test-only patient details and fixed demo
coordinates. The current Firestore rules are unauthenticated temporary demo
rules; do not use real patient data with them.
