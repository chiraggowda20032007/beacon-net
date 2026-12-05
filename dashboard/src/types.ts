import { Timestamp, type DocumentData, type QueryDocumentSnapshot } from 'firebase/firestore'

export type Status = 'new' | 'acknowledged' | 'resolved'

export interface SosRequest {
  id: string
  name: string
  emergencyType: string
  bloodGroup: string
  lat: number
  lng: number
  locationAgeSeconds: number
  createdAt: Date
  status: Status
}

const fields = {
  patientName: 'patientName',
  emergencyType: 'emergencyType',
  message: 'message',
  bloodGroup: 'bloodGroup',
  latitude: 'latitude',
  longitude: 'longitude',
  locationAgeSeconds: 'locationAgeSeconds',
  createdAt: 'createdAt',
  status: 'status',
} as const

function stringOr(value: unknown, fallback: string): string {
  return typeof value === 'string' && value.trim() ? value.trim() : fallback
}

function numberOrZero(value: unknown): number {
  return typeof value === 'number' && Number.isFinite(value) ? value : 0
}

function dateOrEpoch(value: unknown): Date {
  if (value instanceof Timestamp) return value.toDate()
  if (value instanceof Date && Number.isFinite(value.getTime())) return value
  return new Date(0)
}

function statusOrNew(value: unknown): Status {
  if (value === 'pending' || value === 'new') return 'new'
  if (value === 'acknowledged' || value === 'resolved') return value
  return 'new'
}

export function fromDoc(
  snapshot: QueryDocumentSnapshot<DocumentData>,
): SosRequest {
  const data = snapshot.data()

  return {
    id: snapshot.id,
    name: stringOr(data[fields.patientName], 'Unknown patient'),
    emergencyType: stringOr(
      data[fields.emergencyType],
      stringOr(data[fields.message], 'Emergency not specified'),
    ),
    bloodGroup: stringOr(data[fields.bloodGroup], '—'),
    lat: numberOrZero(data[fields.latitude]),
    lng: numberOrZero(data[fields.longitude]),
    locationAgeSeconds: numberOrZero(data[fields.locationAgeSeconds]),
    createdAt: dateOrEpoch(data[fields.createdAt]),
    status: statusOrNew(data[fields.status]),
  }
}
